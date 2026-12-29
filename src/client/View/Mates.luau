--!strict
-- Compañeros a bordo: los coloca sobre TU barco usando su posición respecto a la cubierta
-- (ver server/Services/CrewPoses). Fuera del barco se ven donde diga la red, como siempre.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)

type Sample = { At: number, Position: Vector3, Yaw: number }
type Track = { Samples: { Sample }, Weight: number }

local Mates = {}

local TAU = math.pi * 2
local HEADER, STRIDE = 8, 22
-- Se dibuja un pelín en el pasado para tener siempre dos datos entre los que interpolar.
local DELAY = 1.5 / GameConfig.CrewPoseRate
local FRESH = 0.25 -- segundos sin noticias antes de soltarlo

local tracks: { [number]: Track } = {}
local clock: number? = nil -- reloj de aquí menos reloj del servidor (incluye la latencia), suavizado

local function onPoses(packet: buffer)
	local stamp = buffer.readf64(packet, 0)
	local lag = os.clock() - stamp
	local known = clock
	clock = if known and math.abs(known - lag) < 1 then known + (lag - known) * 0.1 else lag
	for index = 0, (buffer.len(packet) - HEADER) // STRIDE - 1 do
		local at = HEADER + index * STRIDE
		local id = buffer.readf64(packet, at)
		local track = tracks[id]
		if not track then
			track = { Samples = {}, Weight = 0 }
			tracks[id] = track
		end
		local samples = track.Samples
		local newest = samples[#samples]
		if newest and stamp <= newest.At then
			continue -- llegó desordenado
		end
		if newest and stamp - newest.At > 0.5 then
			table.clear(samples) -- acaba de volver a bordo
		end
		table.insert(samples, {
			At = stamp,
			Position = Vector3.new(
				buffer.readf32(packet, at + 8),
				buffer.readf32(packet, at + 12),
				buffer.readf32(packet, at + 16)
			),
			Yaw = buffer.readu16(packet, at + 20) / 65535 * TAU,
		})
		if #samples > 8 then
			table.remove(samples, 1)
		end
	end
end

-- Posición y rumbo respecto a la cubierta en el instante pedido.
local function sampleAt(samples: { Sample }, moment: number): (Vector3, number)
	for index = #samples, 1, -1 do
		local a = samples[index]
		if a.At <= moment then
			local b = samples[index + 1]
			if not b then
				return a.Position, a.Yaw
			end
			local alpha = (moment - a.At) / (b.At - a.At)
			local turn = (b.Yaw - a.Yaw + math.pi) % TAU - math.pi
			return a.Position:Lerp(b.Position, alpha), a.Yaw + turn * alpha
		end
	end
	return samples[1].Position, samples[1].Yaw
end

-- En esta pantalla, el cuerpo de los demás no choca con nada. Hace falta: al corregirse, el barco vuelve un instante
-- atrás, pero ellos se quedan donde están, así que chocaba con ellos y salía empujado (hasta 5 studs de golpe, 20 veces
-- por segundo). Los choques de verdad los lleva el servidor.
function Mates.ghost(character: Model)
	local function soften(item: Instance)
		if not item:IsA("BasePart") then
			return
		end
		item.CollisionGroup = "Mates"
		-- El servidor pone el suyo al crear el personaje (Spawner), y puede llegar después
		item:GetPropertyChangedSignal("CollisionGroup"):Connect(function()
			if item.CollisionGroup ~= "Mates" then
				item.CollisionGroup = "Mates"
			end
		end)
	end
	character.DescendantAdded:Connect(soften)
	for _, item in character:GetDescendants() do
		soften(item)
	end
end

-- Se llama en cada cuadro, antes de dibujar cuerpo y armas. Mover la raíz de otro jugador aquí es solo
-- apariencia: no está predicha y la red la vuelve a escribir en el siguiente cuadro.
function Mates.place(player: Player, root: BasePart, dt: number)
	local track = tracks[player.UserId]
	local _, boat = SimWorld.getBoat()
	local offset = clock
	if not track or not boat or not offset then
		return
	end
	local samples = track.Samples
	local moment = os.clock() - offset - DELAY
	local fresh = moment - samples[#samples].At < FRESH
	track.Weight = math.clamp(track.Weight + dt * (if fresh then 6 else -4), 0, 1)
	if track.Weight <= 0 then
		return
	end
	local position, yaw = sampleAt(samples, moment)
	local _, course = boat.CFrame:ToOrientation()
	local world: Vector3 = boat.CFrame:PointToWorldSpace(position)
	local target = CFrame.new(world) * CFrame.Angles(0, course + yaw, 0)
	root.CFrame = root.CFrame:Lerp(target, track.Weight)
end

function Mates.start()
	Net.unreliable("CrewPoses").OnClientEvent:Connect(onPoses)
	Players.PlayerRemoving:Connect(function(player)
		tracks[player.UserId] = nil
	end)
end

return Mates
