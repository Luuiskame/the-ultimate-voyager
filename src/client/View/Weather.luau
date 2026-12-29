--!strict
-- La tormenta: lluvia que sigue a la cámara y, de vez en cuando, un relámpago a lo lejos con su trueno.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Parent.Controllers.Audio)
local BossFx = require(script.Parent.BossFx)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local v3 = Vector3.new
local UP = Vector3.yAxis
local FLASH = rgb(224, 230, 255)

local Weather = {}

type Rain = { Holder: Part, Drops: ParticleEmitter, Sound: AudioPlayer }
local rain: Rain? = nil
local raining = false
local storms = 0 -- cada una con su nombre: que el final de la anterior no pare la siguiente
local nextFlash = 0

local function create(): Rain
	local holder = Make.part(Make.Folder, v3(150, 1, 150), CFrame.identity, FLASH, { Transparency = 1 })
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = "rbxasset://textures/particles/smoke_main.dds"
	drops.Color = ColorSequence.new(rgb(178, 196, 216))
	drops.Transparency = NumberSequence.new(0.35, 0.6)
	drops.Size = NumberSequence.new(0.34)
	drops.Squash = NumberSequence.new(-3) -- alargadas en el sentido en que caen
	drops.Orientation = Enum.ParticleOrientation.VelocityParallel
	drops.EmissionDirection = Enum.NormalId.Bottom
	drops.Shape = Enum.ParticleEmitterShape.Box
	drops.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	drops.Speed = NumberRange.new(112, 138)
	drops.Lifetime = NumberRange.new(0.42, 0.56)
	drops.Rate = 420
	drops.LightInfluence = 0.4
	drops.Parent = holder
	return { Holder = holder, Drops = drops, Sound = Audio.loop("Lluvia", holder) }
end

-- Un rayo quebrado y con un par de ramas, de las nubes al mar.
function Weather.strike(top: Vector3, foot: Vector3, thickness: number?)
	local thick = thickness or 4
	local pieces: { Part } = {}
	local function branch(from: Vector3, to: Vector3, count: number, width: number, wild: number)
		local before = from
		for index = 1, count do
			local point = from:Lerp(to, index / count)
			if index < count then
				point += v3((math.random() - 0.5) * wild, 0, (math.random() - 0.5) * wild)
			end
			local part = Fx.take(Enum.PartType.Block, FLASH, Enum.Material.Neon, 0)
			part.Size = v3(width, width, (point - before).Magnitude + width)
			part.CFrame = CFrame.lookAt(before:Lerp(point, 0.5), point)
			table.insert(pieces, part)
			if width == thick and (index == 3 or index == 5) then
				local tip = point + v3((math.random() - 0.5) * 190, -110, (math.random() - 0.5) * 190)
				branch(point, tip, 3, thick * 0.45, 34)
			end
			before = point
		end
	end
	branch(top, foot, 8, thick, 62)
	local age = 0
	Fx.run(function(dt)
		age += dt
		if age > 0.34 then
			for _, part in pieces do
				Fx.give(part)
			end
			return true
		end
		-- Parpadea una vez antes de apagarse
		local fade = if age < 0.07 then 0 elseif age < 0.12 then 0.8 else math.clamp((age - 0.12) / 0.22, 0, 1)
		for _, part in pieces do
			part.Transparency = fade
		end
		return nil
	end)
end

local function lightning(camera: CFrame)
	local eye = camera.Position
	-- Casi siempre por donde se está mirando
	local look = v3(camera.LookVector.X, 0, camera.LookVector.Z)
	look = if look.Magnitude > 0.05 then look.Unit else -Vector3.zAxis
	local way = CFrame.fromAxisAngle(UP, (math.random() - 0.5) * 1.9):VectorToWorldSpace(look)
	local far = 460 + math.random() * 240
	local foot = v3(eye.X, 0, eye.Z) + way * far
	Weather.strike(foot + v3((math.random() - 0.5) * 130, 330, (math.random() - 0.5) * 130), foot)
	BossFx.wash(FLASH, 0.1, 0.09)
	task.delay(far / 700, function()
		Audio.play("Trueno", nil, 0.35 + math.random() * 0.35, 0.85 + math.random() * 0.3)
	end)
end

function Weather.storm(on: boolean)
	if on == raining then
		return
	end
	raining = on
	nextFlash = os.clock() + 2.5
	if not on then
		-- Escampa poco a poco
		local found, name = rain, "Lluvia" .. storms
		rain = nil
		if found then
			found.Drops.Enabled = false
			Fx.run(function(dt)
				local volume = found.Sound.Volume - dt * 0.4
				found.Sound.Volume = math.max(volume, 0)
				if volume <= 0 then
					RunService:UnbindFromRenderStep(name)
					found.Holder:Destroy()
					return true
				end
				return nil
			end)
		end
		return
	end
	local shower = create()
	rain = shower
	storms += 1
	RunService:BindToRenderStep("Lluvia" .. storms, Enum.RenderPriority.Camera.Value + 9, function(dt)
		local camera = Workspace.CurrentCamera.CFrame
		-- Un poco por delante y torcida por el viento
		shower.Holder.CFrame = CFrame.new(camera.Position + camera.LookVector * 26 + UP * 36)
			* CFrame.Angles(0.16, 0, 0.2)
		if rain == shower then
			shower.Sound.Volume = math.min(shower.Sound.Volume + dt * 0.5, 1)
			local now = os.clock()
			if now > nextFlash then
				nextFlash = now + 5 + math.random() * 8
				lightning(camera)
			end
		end
	end)
end

return Weather
