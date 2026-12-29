--!strict
-- Sonido con la Audio API: efectos 2D/3D (con voces reutilizables) y música con fundidos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local AudioConfig = require(ReplicatedStorage.Shared.Config.AudioConfig)

local Audio = {}
Audio.MusicEnabled = true

local MAX_VOICES = 6 -- por sonido; si hacen falta más, se recicla la más antigua

type Voice = {
	Player: AudioPlayer,
	Spot: Attachment?,
	Token: number,
}

local function wire(from: Instance, to: Instance)
	local cable = Instance.new("Wire")
	cable.SourceInstance = from
	cable.TargetInstance = to
	cable.Parent = to
end

local rack = Instance.new("Folder")
rack.Name = "Audio"
rack.Parent = SoundService

-- Todo pasa por un limitador: en plena batalla se juntan tantos golpes que, sin él, el altavoz de un móvil distorsiona.
local output = Instance.new("AudioDeviceOutput")
output.Parent = rack
local master = Instance.new("AudioLimiter")
master.MaxLevel = -1
master.Release = 0.12
master.Parent = rack
wire(master, output)
-- Lo que se oye en el mundo pasa además por aquí: con la cabeza bajo el agua, llega apagado (la música y la interfaz, no).
local muffler = Instance.new("AudioEqualizer")
muffler.MidRange = NumberRange.new(300, 2200)
muffler.Parent = rack
wire(muffler, master)
local flatBus = Instance.new("AudioFader") -- efectos sin posición
flatBus.Parent = rack
wire(flatBus, master)
local musicBus = Instance.new("AudioFader")
musicBus.Parent = rack
wire(musicBus, master)

local pools: { [string]: { Voice } } = {}
local cursors: { [string]: number } = {}

local function newVoice(sound: AudioConfig.Sound, spatial: boolean): Voice
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxassetid://" .. sound.Id
	if not spatial then
		player.Parent = rack
		wire(player, flatBus)
		return { Player = player, Spot = nil, Token = 0 }
	end
	local spot = Instance.new("Attachment")
	spot.Name = "Voz"
	local emitter = Instance.new("AudioEmitter")
	local range = sound.Range or 200
	emitter:SetDistanceAttenuation({
		[0] = 1,
		[range * 0.12] = 0.85,
		[range * 0.35] = 0.4,
		[range * 0.65] = 0.14,
		[range] = 0,
	})
	emitter.Parent = spot
	player.Parent = spot
	wire(player, emitter)
	spot.Parent = Workspace.Terrain
	return { Player = player, Spot = spot, Token = 0 }
end

-- `at` = posición en el mundo (nil: suena "en la cabeza"). volume y pitch multiplican lo configurado.
function Audio.play(name: string, at: Vector3?, volume: number?, pitch: number?)
	local sound = AudioConfig.Sfx[name]
	if not sound then
		warn("[Audio] sonido desconocido: " .. name)
		return
	end
	if at then
		local camera = Workspace.CurrentCamera
		if camera and (camera.CFrame.Position - at).Magnitude > (sound.Range or 200) then
			return
		end
	end
	local key = if at then name else name .. "_2D"
	local pool = pools[key]
	if not pool then
		pool = {}
		pools[key] = pool
		cursors[key] = 0
	end
	local voice: Voice? = nil
	for _, candidate in pool do
		if not candidate.Player.IsPlaying then
			voice = candidate
			break
		end
	end
	if not voice then
		if #pool < MAX_VOICES then
			voice = newVoice(sound, at ~= nil)
			table.insert(pool, voice :: Voice)
		else
			cursors[key] = cursors[key] % #pool + 1
			voice = pool[cursors[key]]
		end
	end
	local chosen = voice :: Voice
	local player = chosen.Player
	chosen.Token += 1
	local token = chosen.Token
	if at and chosen.Spot then
		chosen.Spot.WorldPosition = at
	end
	local vary = sound.Vary or 0
	local speed = (sound.Speed or 1) * (pitch or 1) * (1 + (math.random() * 2 - 1) * vary)
	player.PlaybackSpeed = speed
	player.Volume = math.clamp(sound.Volume * (volume or 1), 0, 10)
	player.TimePosition = sound.Start or 0
	player:Play()
	if sound.Stop then
		task.delay((sound.Stop - (sound.Start or 0)) / speed, function()
			if chosen.Token == token then
				player:Stop()
			end
		end)
	end
end

-- Cómo de apagado llega el mundo, de 0 a 1 (1 = bajo el agua).
function Audio.muffle(amount: number)
	muffler.HighGain = -42 * amount
	muffler.MidGain = -13 * amount
end

-- Sonido continuo pegado a algo (motor del barco...). Devuelve el reproductor para modularlo.
function Audio.loop(name: string, parent: Instance): AudioPlayer
	local voice = newVoice(AudioConfig.Sfx[name], true)
	local spot = voice.Spot :: Attachment
	spot.Parent = parent
	voice.Player.Looping = true
	voice.Player.Volume = 0
	voice.Player:Play()
	return voice.Player
end

type Track = { Name: string, Player: AudioPlayer, Target: number, Loud: number }
local tracks: { Track } = {}
local current = ""

function Audio.music(name: string)
	if name == current then
		return
	end
	current = name
	for _, track in tracks do
		track.Target = 0
	end
	local config = AudioConfig.Music[name]
	if not config then
		return
	end
	-- Si esa pista todavía se estaba apagando, vuelve a subir en vez de empezar de cero.
	for _, track in tracks do
		if track.Name == name then
			track.Target = config.Volume
			return
		end
	end
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxassetid://" .. config.Id
	player.Looping = true
	player.Volume = 0
	player.Parent = rack
	wire(player, musicBus)
	player:Play()
	table.insert(tracks, { Name = name, Player = player, Target = config.Volume, Loud = config.Volume })
end

function Audio.toggleMusic(): boolean
	Audio.MusicEnabled = not Audio.MusicEnabled
	musicBus.Volume = if Audio.MusicEnabled then 1 else 0
	return Audio.MusicEnabled
end

-- Corta la música de golpe ese rato; con 0, que vuelva ya (la luz roja del Farolero, como en el juego de las estatuas).
local hushedUntil = 0
function Audio.hush(seconds: number)
	hushedUntil = os.clock() + seconds
	if seconds > 0 then
		musicBus.Volume = 0
	end
end

function Audio.start()
	local sea = Instance.new("AudioPlayer")
	sea.Asset = "rbxassetid://" .. AudioConfig.MarineAmbience.Id
	sea.Looping = true
	sea.Volume = 0
	sea.Parent = rack
	wire(sea, flatBus)
	sea:Play()

	RunService.Heartbeat:Connect(function(dt)
		for index = #tracks, 1, -1 do
			local track = tracks[index]
			local volume = track.Player.Volume
			local step = track.Loud * dt / 1.1 -- todos tardan lo mismo en entrar y en irse, suenen fuerte o flojo
			volume += math.clamp(track.Target - volume, -step, step)
			track.Player.Volume = volume
			if track.Target == 0 and volume <= 0.001 then
				track.Player:Destroy()
				table.remove(tracks, index)
			end
		end
		if Audio.MusicEnabled and musicBus.Volume < 1 and os.clock() >= hushedUntil then
			musicBus.Volume = math.min(musicBus.Volume + dt * 6, 1)
		end
		local camera = Workspace.CurrentCamera
		if camera then
			local height = math.max(camera.CFrame.Position.Y, 0)
			sea.Volume = AudioConfig.MarineAmbience.Volume * math.clamp(1 - height / 160, 0.15, 1)
			-- El oído lo pone Roblox en la cámara, enchufado a la salida: se le cambia el cable para que pase por lo nuestro.
			local ear = camera:FindFirstChildOfClass("AudioListener")
			local cable = ear and ear:FindFirstChildOfClass("Wire")
			if cable and cable.TargetInstance ~= muffler then
				cable.TargetInstance = muffler
			end
		end
	end)
end

return Audio
