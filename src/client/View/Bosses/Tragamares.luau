--!strict
-- El Tragamares en la batalla del mar: cómo nada, salta, muerde y embiste, y todo lo que levanta al hacerlo. Su dibujo está
-- en View/Beast, porque también sale en las escenas (View/BossView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Parent.Controllers.CameraController)
local Beast = require(script.Parent.Parent.Beast)
local BossFx = require(script.Parent.Parent.BossFx)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Sculpt = require(script.Parent.Parent.Sculpt)
local Weather = require(script.Parent.Parent.Weather)

type View = Sculpt.View
type Kit = Sculpt.Kit

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local TAU, HALF = math.pi * 2, math.pi / 2
local M = Enum.Material
local Block, Wedge, Cylinder = Enum.PartType.Block, Enum.PartType.Wedge, Enum.PartType.Cylinder

local RULES = BossConfig.tragamares
local SEA, FOAM, ABYSS = rgb(30, 92, 106), rgb(216, 234, 238), rgb(8, 16, 26)
local DEEP, CURL = rgb(16, 58, 72), rgb(70, 158, 166)
local LIGHT, AMBER = rgb(232, 196, 118), rgb(186, 116, 38)
local FLASH = rgb(190, 206, 255)
local LEVEL = 5.4 -- por encima de la cubierta, para que la borda no tape los avisos

local function build(k: Kit)
	Beast.build(k)
	-- Se le puede dar de la cabeza a la punta de la cola
	k.Puppet.Body = {
		{ Bone = "Body", Offset = v3(0, 6, -32), Radius = 19 },
		{ Bone = "Body", Offset = v3(0, 2, -6), Radius = 22 },
		{ Bone = "Body", Offset = v3(0, 2, 20), Radius = 20 },
		{ Bone = "Tail", Offset = v3(0, 0, 14), Radius = 14 },
		{ Bone = "Tip", Offset = v3(0, 0, 18), Radius = 12 },
	}
	-- La garganta cuando abre la boca, y la panza en pleno salto
	k.Puppet.Weak = {
		{
			Bone = "Body",
			Offset = v3(0, -3, -36),
			Radius = 12,
			Poses = { Pose.Gape, Pose.Rest, Pose.Spin, Pose.Cast, Pose.Stun, Pose.Throw },
		},
		{ Bone = "Body", Offset = v3(0, -15, 2), Radius = 18, Poses = { Pose.Air } },
	}
	Beast.glow(k.Puppet, true)
	for _, piece in k.Puppet.Pieces do
		if piece.Part.Name == "Panza" then
			Make.light(piece.Part, Beast.Glow, 60, 1.6)
			break
		end
	end
end

-- Animación -------------------------------------------------------------------------------------------------

type Memory = { Pitch: number, Clock: number, Foam: number, Pulse: number }
local memories: { [View]: Memory } = setmetatable({}, { __mode = "k" }) :: any

local function recall(view: View): Memory
	local memory = memories[view]
	if not memory then
		memory = { Pitch = 0, Clock = 0, Foam = 0, Pulse = 0 }
		memories[view] = memory
	end
	return memory
end

local function out(t: number): number
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
end

-- En el aire, el morro sigue la curva del salto.
local function climb(view: View, t: number, now: number): number
	local memory = recall(view)
	local dt = math.clamp(now - memory.Clock, 0, 0.1)
	memory.Clock = now
	local step = view.To - view.From
	local wanted = math.atan2(step.Y, math.max(v3(step.X, 0, step.Z).Magnitude, 0.5))
	memory.Pitch = if t < 0.15 then 0.95 else memory.Pitch + (wanted - memory.Pitch) * (1 - math.exp(-8 * dt))
	return memory.Pitch
end

local function animate(view: View, t: number, _walk: number, now: number): CFrame
	local state, aboard = view.Pose, view.OnBoat
	local pace = math.clamp(view.Speed / 60, 0.25, 1)
	local beat = now * (2.4 + pace * 2.2)
	-- Boca abierta, morro arriba, de lado, y cuánto se aparta de su sitio
	local open, nose, roll = 0.05 + math.max(math.sin(now * 0.7), 0) * 0.06, math.sin(beat * 0.5) * 0.03, 0
	local shift = v3(0, math.sin(now * 1.4) * 0.9, 0)
	local tail: CFrame = turn(math.sin(beat) * 0.18, math.sin(beat * 0.5) * 0.12, 0)
	local tip: CFrame = turn(math.sin(beat - 0.9) * 0.32, math.sin(beat * 0.5 - 0.7) * 0.16, 0)
	local flap = math.sin(now * 2.6) * 0.3
	roll = math.sin(now * 0.9) * 0.05

	if state == Pose.Dive then
		local k = out(t / 0.7)
		nose, open = -0.85 * k, 0
		shift = v3(0, -3 * k, 0)
		tail = turn(-0.55 * k, 0, 0)
		tip = turn(-0.4 * k + math.sin(now * 8) * 0.12, 0, 0)
	elseif state == Pose.Air then
		nose = climb(view, t, now)
		roll = math.sin(t * 1.5) * 0.34
		open = 0.55 * math.clamp(1 - math.abs(t - 0.7) / 0.7, 0, 1) + 0.05
		tail = turn(math.sin(now * 4.6) * 0.26, 0, 0)
		tip = turn(math.sin(now * 4.6 - 0.9) * 0.42, 0, 0)
		flap = -0.35 + math.sin(now * 5) * 0.4
		shift = Vector3.zero
	elseif state == Pose.Gape then
		local k = out(t / 0.45)
		open = 0.98 * k + math.sin(now * 28) * 0.02
		nose = (if aboard then 0.3 else 0.2) * k
		shift = if aboard then v3(0, 0, 3 * k) else v3(0, 9 * k, 0)
		flap = -0.5 * k
	elseif state == Pose.Attack and aboard then
		local k = math.min(t / 0.1, 1)
		open = 0.98 * (1 - k)
		nose = 0.3 - 0.44 * k
		shift = v3(0, -1.5 * k, 0)
	elseif state == Pose.Attack then
		-- Embiste como un tren, con la boca a medio abrir
		open = 0.5 + math.sin(now * 20) * 0.06
		nose, roll = 0.06, math.sin(now * 9) * 0.04
		shift = v3(0, 4, 0)
		tail = turn(math.sin(now * 13) * 0.24, 0, 0)
		tip = turn(math.sin(now * 13 - 0.9) * 0.44, 0, 0)
		flap = 0.5
	elseif state == Pose.Rest then
		-- Con la barbilla en la cubierta, sin aliento
		local k = out(t / 0.35)
		local breath = math.sin(now * 2.4)
		open = 0.58 * k + 0.09 * breath
		nose = 0.2 * k
		roll = math.sin(now * 1.1) * 0.05
		shift = v3(0, 2 + breath * 0.7, 0)
		flap = 0.2 + breath * 0.1
	elseif state == Pose.Slash then
		local k = out(t / 0.5)
		nose, open = -0.2 * k, 0
		tail = turn(-1.1 * k + math.sin(now * 40) * 0.015, 0, 0)
		tip = turn(-0.55 * k, 0, 0)
	elseif state == Pose.Beat then
		-- El coletazo: primero baja la cola y la punta llega detrás, como un látigo
		local k, whip = math.min(t / 0.11, 1), math.min(math.max(t - 0.03, 0) / 0.12, 1)
		local low, flat = if aboard then -0.5 else 0.12, if aboard then 0.46 else 0.1
		nose = -0.2 * (1 - k)
		tail = turn(-1.1 + (low + 1.1) * k * k, 0, 0)
		tip = turn(-0.55 + (flat + 0.55) * whip * whip, 0, 0)
	elseif state == Pose.Throw then
		local k, back = math.min(t / 0.12, 1), math.clamp((t - 0.28) / 0.4, 0, 1)
		open = 1 - 0.5 * back
		nose = 0.2 - 0.36 * k * (1 - back)
		shift = v3(0, 9 - 5 * back, -8 * k * (1 - back))
	elseif state == Pose.Charge then
		local k = math.min(t / 0.6, 1)
		nose, open = -0.09 * k, 0.12
		shift = v3(math.sin(now * 52) * 0.3 * k, 1.5 * k, 5 * k)
		tail = turn(0, math.sin(now * 9) * 0.4 * k, 0)
		tip = turn(0, math.sin(now * 9 - 0.8) * 0.55 * k, 0)
		flap = 0.7 * k
	elseif state == Pose.Stun then
		local k = out(t / 0.4)
		roll = 0.48 * k + math.sin(now * 2.2) * 0.09
		nose, open = 0.12 * k, 0.62 * k + math.sin(now * 3) * 0.05
		shift = v3(0, 4 * k + math.sin(now * 1.8), 0)
		tail = turn(0.16, 0, 0)
		tip = turn(0.2 + math.sin(now * 2) * 0.1, 0, 0)
		flap = 0.5
	elseif state == Pose.Spin then
		-- Panza abajo del remolino: solo asoma la boca
		local k = out(t / 0.7)
		nose = HALF * k
		open = 0.82 + math.sin(now * 6) * 0.2
		shift = Vector3.zero
		tail = turn(math.sin(now * 5) * 0.2, 0, 0)
		flap = math.sin(now * 5) * 0.5
	elseif state == Pose.Cast then
		local k = out(t / 1.1)
		open = 1.02 * k + math.sin(now * 40) * 0.015
		nose = 0.03
		shift = v3(math.sin(now * 46) * 0.12, 13 * k, 0)
		flap = -0.4 * k
	elseif state == Pose.Roar then
		local k = out(t / 0.35)
		nose = 0.42 * k
		open = 1 * k + math.sin(now * 34) * 0.04
		shift = v3(math.sin(now * 44) * 0.3 * k, 9 * k, 0)
		flap = -0.9 * k
		tail = turn(-0.35 * k, math.sin(now * 5) * 0.2, 0)
	end
	Beast.limbs(view, turn(-open, 0, 0), tail, tip, flap)
	local body: CFrame = at(shift) * turn(nose, 0, roll)
	return body
end

local function churn(view: View, dt: number, now: number)
	local memory = recall(view)
	memory.Pulse -= dt
	if memory.Pulse <= 0 then
		memory.Pulse = 0.1
		if not view.Tinted then
			-- Cuando va a escupir la luz se le enciende hasta la garganta
			local hot = view.Pose == Pose.Cast
			Beast.pulse(view.Puppet, if hot then 1.6 else 0.6 + math.sin(now * 3) * 0.4)
		end
	end
	memory.Foam -= dt
	if memory.Foam > 0 then
		return
	end
	memory.Foam = 0.05
	local whole, state = view.Whole, view.Pose
	if state == Pose.Air then
		for _ = 1, 2 do
			local spot = whole:PointToWorldSpace(v3(math.random(-18, 18), -15, math.random(-40, 80)))
			Fx.emit("Foam", spot, 2, rgb(255, 240, 200), 4)
		end
	elseif state == Pose.Spin then
		local angle = now * 6
		local center = view.Base.Position
		for index = 0, 1 do
			local way = v3(math.cos(angle + index * math.pi), 0, math.sin(angle + index * math.pi))
			Fx.emit("Foam", v3(center.X, 1, center.Z) + way * 32, 2, nil, 5)
		end
	elseif state == Pose.Stun then
		local angle = now * 5
		Fx.emit("Star", whole:PointToWorldSpace(v3(math.cos(angle) * 20, 34, -28 + math.sin(angle) * 20)), 1, nil, 3)
	elseif state == Pose.Rest then
		Fx.emit("Foam", whole:PointToWorldSpace(v3(math.random(-14, 14), -9, -44)), 1, nil, 2)
	elseif not view.OnBoat and state ~= Pose.Slash then
		-- Bigotes de espuma a los lados del morro, y la estela
		local fast = view.Speed > 40
		local base = view.Base
		for _, side in { -1, 1 } do
			local spot = base:PointToWorldSpace(v3(side * 23, 0, -36 + math.random() * 10))
			Fx.emit("Foam", v3(spot.X, 0.6, spot.Z), if fast then 2 else 1, nil, if state == Pose.Attack then 6 else 4)
		end
		local behind = base:PointToWorldSpace(v3(math.random(-10, 10), 0, 66))
		Fx.emit("Foam", v3(behind.X, 0.5, behind.Z), 1, nil, 4)
	end
end

-- Efectos ---------------------------------------------------------------------------------------------------

local own: { [string]: (View, ...any) -> () } = {}

local function level(position: Vector3, height: number?): Vector3
	return v3(position.X, height or 0.5, position.Z)
end

local function hull(): CFrame?
	local _, root = SimWorld.getBoat()
	return if root then root.CFrame else nil
end

-- Un punto de la cubierta, en el mundo.
local function aboard(spot: Vector3): Vector3
	local frame = hull()
	return if frame then frame:PointToWorldSpace(spot) else spot
end

local function mouth(view: View): Vector3
	return Sculpt.joint(view, "Body", Beast.Mouth)
end

-- Piezas prestadas que se devuelven solas. Con `view`, acaban antes si cae o cambia de tramo (el servidor ya ha parado ese
-- ataque): `each` recibe también a qué edad acaba, para que le dé tiempo a fundirse.
local FADE = 1.2
local era = 0
local function show(parts: { Part }, seconds: number, each: (number, number, number) -> (), view: View?)
	local age, ends, mine = 0, seconds, era
	Fx.run(function(dt)
		age += dt
		if view and (era ~= mine or not view.Holder.Parent) then
			ends = math.min(ends, age + FADE)
			view = nil
		end
		if age >= ends then
			for _, part in parts do
				Fx.give(part)
			end
			return true
		end
		each(age, dt, ends)
		return nil
	end)
end

function own.Plunge(view)
	Beast.splash(view.Base.Position, 5)
	Audio.play("Abismo", view.Center, 0.6, 1.1)
end

-- Rompe la superficie. Espera un suspiro: este aviso llega antes que su sitio nuevo.
function own.Breach(view, size: number)
	task.delay(0.12, function()
		if view.Holder.Parent then
			local spot = view.Base.Position
			Beast.splash(spot, if size > 1 then 7 else 4)
			if size > 1 then
				Beast.geyser(spot, 28, 50)
				Audio.play("OlaGrande", spot)
				Audio.play("RugidoLargo", spot)
			end
		end
	end)
end

-- Su sombra bajo el agua, creciendo: ahí va a caer.
function own.Shadow(_view, spot: Vector3, radius: number, seconds: number)
	local parts = { Fx.take(Cylinder, ABYSS, M.SmoothPlastic, 1), Fx.take(Cylinder, ABYSS, M.SmoothPlastic, 1) }
	local frame = at(level(spot, 0.55)) * turn(0, 0, HALF)
	show(parts, seconds, function(age)
		local t = age / seconds
		for index, part in parts do
			local wide = radius * (if index == 1 then 2 else 1.3) * (0.35 + 0.65 * t)
			part.Size = v3(0.1, wide, wide)
			part.CFrame = frame * at(index * 0.06, 0, 0)
			part.Transparency = 0.85 - 0.5 * t
		end
	end)
	Audio.play("Fondo", spot)
end

-- Un rayo a punto de caer: chispas que suben hacia un hilo de luz y, al cumplirse el aviso, el latigazo.
function own.Bolt(_view, spot: Vector3, radius: number, seconds: number, onBoat: boolean)
	local thread = Fx.take(Block, FLASH, M.Neon, 1)
	local beat = 0
	show({ thread }, seconds, function(age, dt)
		local t = age / seconds
		local foot = if onBoat then aboard(spot) else spot
		thread.Size = v3(0.2 + t * 0.7, 190, 0.2 + t * 0.7)
		thread.CFrame = at(foot + UP * 95)
		thread.Transparency = 0.95 - 0.55 * t * (0.6 + 0.4 * math.sin(age * 60))
		beat -= dt
		if beat <= 0 then
			beat = 0.1 - 0.06 * t
			local angle = math.random() * TAU
			Fx.emit("Spark", foot + v3(math.cos(angle), 0, math.sin(angle)) * radius * 0.8, 1, FLASH, 2)
		end
	end)
	Audio.play("Zumbido", if onBoat then aboard(spot) else spot, 0.7, 1.4)
	task.delay(seconds, function()
		local foot = if onBoat then aboard(spot) else spot
		Weather.strike(foot + v3(math.random(-70, 70), 300, math.random(-70, 70)), foot, 2)
		Fx.explosion(foot, radius, "Shock")
		Fx.emit("Smoke", foot, 8, rgb(70, 70, 82), 2.6)
		Audio.play("Rayo", foot)
		Audio.play("Trueno", foot, 0.7, 1.1)
		CameraController.shakeFrom(foot, 0.8, 190)
	end)
end

function own.Crash(_view, spot: Vector3, radius: number)
	Beast.splash(spot, 8)
	Beast.geyser(spot, radius, 58)
	Audio.play("Desplome", spot)
	Audio.play("OlaGrande", spot)
	CameraController.shakeFrom(spot, 1.2, 420)
	for index = 1, 4 do
		local angle = index / 4 * TAU + math.random()
		task.delay(0.08 * index, Fx.splash, spot + v3(math.cos(angle), 0, math.sin(angle)) * radius * 0.8, 3, true)
	end
end

-- El agua hierve junto a la borda por la que va a asomar.
function own.Boil(_view, side: number, z: number, seconds: number)
	local shade = Fx.take(Cylinder, ABYSS, M.SmoothPlastic, 1)
	local beat = 0
	Audio.play("Geiser", aboard(v3(side * 40, 0, z)), 0.6, 0.5)
	show({ shade }, seconds, function(age, dt)
		local t = age / seconds
		local center = aboard(v3(side * 48, 0, z))
		shade.Size = v3(0.1, 30 + 34 * t, 30 + 34 * t)
		shade.CFrame = at(level(center, 0.55)) * turn(0, 0, HALF)
		shade.Transparency = 0.8 - 0.4 * t
		beat -= dt
		if beat <= 0 then
			beat = 0.04
			local spot = center + v3((math.random() - 0.5) * 36, 0, (math.random() - 0.5) * 44)
			Fx.emit("Foam", level(spot, 1), 3, nil, 2 + 4 * t)
		end
	end)
end

function own.Chomp(view)
	local spot = mouth(view)
	Audio.play("Mordisco", spot)
	Audio.play("Astillas", spot)
	Fx.bits(
		spot,
		18,
		{ Colors = { Sculpt.TIMBER, rgb(150, 112, 78), rgb(92, 64, 44) }, Speed = 34, Up = 40, Size = 1.3, Life = 1.1 }
	)
	Fx.emit("Foam", spot, 14, nil, 5)
	CameraController.shakeFrom(spot, 1, 260)
end

-- Coletazo: en la franja de cubierta de `z`, o en el agua (side = 0).
function own.Slap(view, side: number, z: number)
	if side == 0 then
		task.delay(0.1, function()
			local spot = Sculpt.joint(view, "Tip", v3(0, 0, 28))
			Beast.splash(spot, 7)
			Beast.geyser(spot, 34, 44)
			Audio.play("OlaGrande", spot)
		end)
		return
	end
	task.delay(0.08, function()
		local middle = aboard(v3(0, 4, z))
		for step = -2, 2 do
			local spot = aboard(v3(step * 8.4, 3.4, z))
			Fx.emit("Dust", spot, 5, nil, 2.4)
			Fx.emit("Foam", spot + UP, 5, nil, 3)
		end
		Fx.bits(
			middle,
			14,
			{ Colors = { Sculpt.TIMBER, rgb(150, 112, 78) }, Speed = 40, Up = 36, Size = 1.1, Life = 0.9 }
		)
		Beast.splash(aboard(v3(side * 34, 0, z)), 4)
		Audio.play("Latigazo", middle, 1.2, 0.55)
		Audio.play("Anclazo", middle, 1.2, 0.6)
		CameraController.shakeFrom(middle, 0.9, 260)
	end)
end

function own.Spit(view)
	local spot = mouth(view)
	Fx.emit("Foam", spot, 26, nil, 6)
	Fx.ring(spot, 4, 26, FOAM, 0.4, 4)
	Audio.play("Geiser", spot, 1, 0.6)
	Audio.play("Pop", spot, 1.6, 0.4)
	CameraController.shakeFrom(spot, 0.35, 320)
end

-- Un muro de agua que se riza, con un hueco. `gap` = dónde queda el centro del hueco, a un lado o a otro.
local PANEL = 27
function own.Swell(
	view,
	from: Vector3,
	way: Vector3,
	length: number,
	width: number,
	gap: number,
	hole: number,
	speed: number
)
	type Crest = { X: number, Wide: number, Rise: number, Rough: number, Parts: { Part } }
	local crests: { Crest } = {}
	local parts: { Part } = {}
	local function bank(left: number, right: number)
		if right - left < 6 then
			return
		end
		local count = math.ceil((right - left) / PANEL)
		local wide = (right - left) / count
		for index = 1, count do
			local dark = if index % 2 == 0 then 0 else 0.12
			local crest: Crest = {
				X = left + (index - 0.5) * wide,
				Wide = wide + 0.6,
				-- Más baja en las orillas: que se vea por dónde se pasa
				Rise = if index == 1 or index == count then 0.72 else 0.92 + math.random() * 0.12,
				Rough = math.random(),
				Parts = {
					Fx.take(Wedge, DEEP:Lerp(ABYSS, dark), M.SmoothPlastic, 0), -- la cuesta de detrás
					Fx.take(Block, DEEP:Lerp(ABYSS, dark), M.SmoothPlastic, 0), -- el pie
					Fx.take(Block, SEA:Lerp(ABYSS, dark), M.SmoothPlastic, 0), -- la pared
					Fx.take(Block, CURL, M.SmoothPlastic, 0.12), -- el rizo, a contraluz
					Fx.take(Block, FOAM, M.SmoothPlastic, 0.3), -- un hilo de espuma que baja por la pared
					Fx.take(Block, FOAM, M.SmoothPlastic, 0), -- la cresta, partida en dos
					Fx.take(Block, FOAM, M.SmoothPlastic, 0),
				},
			}
			table.move(crest.Parts, 1, #crest.Parts, #parts + 1, parts)
			table.insert(crests, crest)
		end
	end
	bank(-width / 2, gap - hole / 2)
	bank(gap + hole / 2, width / 2)
	local seconds = length / speed
	local base = CFrame.lookAlong(level(from, 0), way)
	local tall = RULES.Swell.Blow.Tall
	local list: { BasePart }, frames: { CFrame } = {}, {}
	for _, part in parts do
		table.insert(list, part)
	end
	local beat, shaped = 0, -1
	Audio.play("OlaGrande", from, 1.3, 0.8)
	Audio.play("Fondo", from, 1.2, 0.9)
	show(parts, seconds, function(age, dt, ends)
		local front = base * at(0, 0, -speed * age)
		local grow = out(age / 1.1) * math.clamp((ends - age) / FADE, 0.04, 1)
		local reshape = math.abs(grow - shaped) > 0.012
		if reshape then
			shaped = grow
		end
		table.clear(frames)
		for index, crest in crests do
			local high = tall * shaped * crest.Rise
			-- Sube y baja, y unas partes van por delante de otras
			local frame = front
				* at(crest.X, math.sin(age * 2.6 + index * 1.7) * 1.1 - 0.6, math.sin(age * 1.3 + index * 0.9) * 2.4)
			-- Perfil de la pared, de abajo arriba: { z, y }
			local lean, half = high / 24, crest.Wide / 2
			local steps = { { -9 * lean, -1 }, { 1.4, high * 0.36 }, { 0.6, high * 0.74 }, { -8.5 * lean, high } }
			if reshape then
				crest.Parts[1].Size = v3(crest.Wide, high * 0.88, 30 * lean)
				crest.Parts[5].Size = v3(2 + crest.Rough * 2.6, high * 0.5, 0.5)
				crest.Parts[6].Size = v3(half + 1.5, 2.2 + 2.2 * lean, 3 + 3 * lean)
				crest.Parts[7].Size = v3(half + 1.5, 1.8 + 1.8 * lean, 3.6 + 3 * lean)
			end
			table.insert(frames, frame * at(0, high * 0.44, 1 + 15 * lean) * turn(0, math.pi, 0))
			for step = 1, 3 do
				local a, b = steps[step], steps[step + 1]
				local dz, dy = b[1] - a[1], b[2] - a[2]
				if reshape then
					crest.Parts[step + 1].Size = v3(crest.Wide, math.sqrt(dz * dz + dy * dy) + 1.6, 4 - step * 0.6)
				end
				table.insert(
					frames,
					frame * at(0, (a[2] + b[2]) / 2, (a[1] + b[1]) / 2) * turn(math.atan2(dz, dy), 0, 0)
				)
			end
			-- La espuma resbala pared abajo y vuelve a empezar
			local slip = (age * 0.5 + crest.Rough) % 1
			table.insert(frames, frame * at((crest.Rough - 0.5) * half * 1.5, high * (0.66 - 0.36 * slip), -1.4 * lean))
			local curl = frame * at(0, high, -8.8 * lean)
			local roll = 0.45 + math.sin(age * 4 + index) * 0.14
			table.insert(
				frames,
				curl * at(-half * 0.48, crest.Rough * 1.4, 0) * turn(roll, 0, 0.05 - crest.Rough * 0.1)
			)
			table.insert(
				frames,
				curl
					* at(half * 0.48, 1 - crest.Rough * 1.6, crest.Rough * -2)
					* turn(roll + 0.3, 0, crest.Rough * 0.12)
			)
		end
		Workspace:BulkMoveTo(list, frames, Enum.BulkMoveMode.FireCFrameChanged)
		beat -= dt
		if beat <= 0 and #crests > 0 then
			beat = 0.05
			for _ = 1, 2 do
				local crest = crests[math.random(#crests)]
				local aside = crest.X + (math.random() - 0.5) * crest.Wide
				Fx.emit("Foam", (front * at(aside, tall * grow, -15)).Position, 1, nil, 6)
				Fx.emit("Foam", (front * at(aside, 1, -18)).Position, 1, nil, 6)
			end
			-- Las dos orillas del hueco, bien marcadas: por ahí se pasa
			for _, side in { -1, 1 } do
				Fx.emit(
					"Foam",
					(front * at(gap + side * (hole / 2 + 2), 2 + math.random() * tall * 0.7, -4)).Position,
					1,
					nil,
					6
				)
			end
		end
	end, view)
	-- Y la van oyendo venir
	local mine = era
	for index = 1, 2 do
		task.delay(seconds * index / 3, function()
			if era == mine and view.Holder.Parent then
				Audio.play("Ola", (base * at(0, 4, -length * index / 3)).Position, 1.2, 0.7)
			end
		end)
	end
end

function own.Charge(view, seconds: number)
	Audio.play("TragamaresRugido", view.Center, 1, 1.1)
	Audio.play("OlaGrande", view.Center, 1.2, 1.2)
	local age, beat = 0, 0
	Fx.run(function(dt)
		age += dt
		if age > seconds or not view.Holder.Parent or view.Pose ~= Pose.Attack and age > 0.3 then
			return true
		end
		beat -= dt
		if beat <= 0 then
			beat = 0.03
			local base = view.Base
			for _, side in { -1, 1 } do
				local spot = base:PointToWorldSpace(v3(side * (18 + math.random() * 14), 0, -46 + math.random() * 24))
				Fx.emit("Foam", level(spot, 1 + math.random() * 9), 3, nil, 6)
			end
			CameraController.shakeFrom(view.Center, 0.09, 260)
		end
		return nil
	end)
end

-- Un colmillo de roca hecho pedazos.
function own.Shatter(_view, spot: Vector3, radius: number, tall: number)
	local tones = { rgb(74, 78, 90), rgb(96, 100, 110), rgb(140, 138, 132) }
	for story = 0, 3 do
		local center = level(spot, tall * (0.12 + story * 0.22))
		Fx.bits(center, 9, { Colors = tones, Speed = 44, Up = 30 + story * 8, Size = 6 - story * 0.8, Life = 1.9 })
		Fx.emit("Dust", center, 10, nil, 6)
	end
	Beast.splash(spot, 7)
	Beast.geyser(spot, radius * 1.6, 40)
	Fx.ring(level(spot, 6), 6, 110, rgb(255, 224, 160), 0.8, 5)
	Audio.play("RocaRota", spot)
	Audio.play("Desplome", spot, 1.2, 0.8)
	CameraController.shakeFrom(spot, 1.2, 420)
	BossFx.write(level(spot, 40), "CRAAACK!", "Good", 70, 1.6)
end

-- El remolino: brazos de espuma que giran como lo hace el agua (Simulation/BoatSim) y parecen caer hacia el centro,
-- un embudo cada vez más negro y restos de naufragios que acaban en su boca.
local ARMS, STEPS, WIND = 5, 11, 3.5
local LIPS, WRECKS = 10, 8
function own.Whirl(view, center: Vector3, reach: number, warn: number, seconds: number)
	local total = warn + seconds
	local parts: { Part } = {}
	local rests: { CFrame } = {}
	local clearness: { number } = {}
	local function add(part: Part, size: Vector3, rest: CFrame, transparency: number)
		part.Size = size
		table.insert(parts, part)
		table.insert(rests, rest)
		table.insert(clearness, transparency)
	end
	-- El fondo
	for index = 1, 5 do
		local wide = 250 - index * 40
		local tone = DEEP:Lerp(ABYSS, index / 5)
		add(
			Fx.take(Cylinder, tone, M.SmoothPlastic, 1),
			v3(0.1, wide, wide),
			at(0, -0.15 + index * 0.05, 0) * turn(0, 0, HALF),
			0.62 - index * 0.11
		)
	end
	-- Los brazos: cada trozo va de un punto de la espiral al siguiente, con su surco oscuro al lado
	local function point(arm: number, step: number): Vector3
		local s = step / STEPS
		local radius = 44 + (reach - 44) * (1 - s) ^ 1.35
		local angle = arm / ARMS * TAU + s * WIND
		return v3(math.cos(angle) * radius, 0, math.sin(angle) * radius)
	end
	for arm = 0, ARMS - 1 do
		for step = 0, STEPS - 1 do
			local a, b = point(arm, step), point(arm, step + 1)
			local far = 1 - step / STEPS
			local frame = CFrame.lookAt(a:Lerp(b, 0.5), b)
			local long = (b - a).Magnitude + 4
			local lift = step % 2 * 0.03
			local outer = math.max(far - 0.8, 0) * 2.4 -- por fuera se deshace
			add(
				Fx.take(Block, DEEP:Lerp(ABYSS, 0.35), M.SmoothPlastic, 1),
				v3(10 + 20 * far, 0.1, long),
				frame * at(5 + 11 * far, 0.12 + lift, 0),
				0.35 + outer
			)
			add(
				Fx.take(Block, FOAM, M.SmoothPlastic, 1),
				v3(3 + 6 * far, 0.12, long),
				frame * at(0, 0.24 + lift, 0),
				0.12 + step % 3 * 0.12 + outer
			)
		end
	end
	local still = #parts
	-- El borde del embudo, pegado a la boca, y lo que se traga
	for index = 1, LIPS do
		add(
			Fx.take(Block, if index % 2 == 0 then CURL else SEA, M.SmoothPlastic, 1),
			v3(37, 9, 2.4),
			turn(0, index / LIPS * TAU, 0) * at(0, 2.4, -54) * turn(-0.7, 0, 0),
			0.15
		)
	end
	local lips = #parts
	for index = 1, WRECKS do
		local plank = index % 2 == 0
		add(
			Fx.take(Block, if plank then Sculpt.TIMBER else rgb(150, 112, 78), M.WoodPlanks, 1),
			if plank then v3(3, 1, 15) else v3(5.4, 5.4, 5.4),
			CFrame.identity,
			0
		)
	end
	local list: { BasePart }, frames: { CFrame } = {}, {}
	for _, part in parts do
		table.insert(list, part)
	end
	local spin, beat, roar, shown = 0, 0, 0, -1
	local base = at(level(center, 0.5))
	Audio.play("Fondo", center, 1.4, 0.7)
	show(parts, total, function(age, dt, ends)
		local grow = out(age / warn) * math.clamp((ends - age) / FADE, 0, 1)
		spin += dt * (0.4 + 0.75 * grow)
		if math.abs(grow - shown) > 0.02 then
			shown = grow
			for index, part in parts do
				part.Transparency = 1 - (1 - clearness[index]) * math.clamp(grow * 1.2, 0, 1)
			end
		end
		table.clear(frames)
		local turned, wide = base * turn(0, spin, 0), 0.45 + 0.55 * grow
		for index, rest in rests do
			local frame
			if index <= still then
				frame = turned * at(rest.Position * wide) * rest.Rotation
			elseif index <= lips then
				local bob = math.sin(age * 5 + index * 1.9) * 1.4 + (grow - 1) * 12
				frame = base * turn(0, spin * 1.7, 0) * at(0, bob, 0) * rest
			else
				-- Cada resto da vueltas cada vez más cerrado y más deprisa hasta que se lo traga
				local s = (age * 0.16 + index / WRECKS) % 1
				local radius = (reach * 0.82) * (1 - s) ^ 1.2 + 26
				local angle = index * 2.4 + s * s * 9 + spin * 0.7
				frame = base
					* turn(0, angle, 0)
					* at(radius, 0.6 + math.sin(age * 4 + index) * 0.8 - 14 * math.max(s - 0.88, 0) * 8, 0)
					* turn(math.sin(age * 3 + index) * 0.3, age * (1 + index % 3), math.sin(age * 2.3 + index) * 0.35)
			end
			table.insert(frames, frame)
		end
		Workspace:BulkMoveTo(list, frames, Enum.BulkMoveMode.FireCFrameChanged)
		beat -= dt
		if beat <= 0 then
			beat = 0.05
			local angle = math.random() * TAU
			local ring = 50 + math.random() * 24
			Fx.emit("Foam", level(center, 4) + v3(math.cos(angle), 0, math.sin(angle)) * ring, 2, nil, 5)
			local far = 90 + math.random() * (reach - 100)
			Fx.emit("Foam", level(center, 1) + v3(math.sin(angle), 0, math.cos(angle)) * far, 1, nil, 4)
		end
		roar -= dt
		if roar <= 0 and ends - age > 1.5 then
			roar = 2.6
			Audio.play("Aspirar", center, 1.4, 0.55)
			Audio.play("OlaGrande", center, 0.8, 0.7)
			CameraController.shakeFrom(center, 0.3, 340)
		end
	end, view)
end

-- La luz robada, barriendo como un faro ---------------------------------------------------------------------

-- La misma cuenta que lleva el servidor (server/Services/Monsters/Bosses/Tragamares).
local function swept(passed: number, flip: number): number
	if passed < flip then
		return passed
	end
	return flip - math.max(passed - flip - RULES.Beam.Hold, 0)
end

-- Hasta dónde llega: se para en el primer colmillo que siga en pie.
local function clear(eye: Vector3, way: Vector3): number
	local map = Workspace:FindFirstChild(GameConfig.Folders.Map)
	local reef = map and map:FindFirstChild("LaDentadura")
	local length = RULES.Beam.Length
	for _, fang in if reef then reef:GetChildren() else {} do
		if fang.Name == "Colmillo" and fang:IsA("Model") then
			local offset = level(fang:GetPivot().Position - eye, 0)
			local along = offset:Dot(way)
			if along > 0 and (offset - way * along).Magnitude < RULES.Fangs.Radius then
				length = math.min(length, along - 6)
			end
		end
	end
	return length
end

function own.Beam(view, eye: Vector3, start: number, spin: number, flip: number)
	local rules = RULES.Beam
	local guide = Fx.take(Block, rgb(255, 70, 70), M.Neon, 1)
	local charge = Fx.take(Enum.PartType.Ball, LIGHT, M.Neon, 0.2)
	local core, glow, haze =
		Fx.take(Block, rgb(240, 220, 170), M.Neon, 1),
		Fx.take(Block, AMBER, M.Neon, 1),
		Fx.take(Block, Beast.Glow, M.Neon, 1)
	local total = rules.Warn + rules.Seconds
	local beat, hum, scan, length = 0, 0, 0, rules.Length
	local fired = false
	Audio.play("Aspirar", eye, 1.4, 0.8)
	show({ guide, charge, core, glow, haze }, total, function(age, dt)
		if not view.Holder.Parent then
			-- Lo han vencido con la boca abierta
			for _, part in { guide, charge, core, glow, haze } do
				part.Transparency = 1
			end
			return
		end
		local passed = age - rules.Warn
		local spot = mouth(view)
		if passed < 0 then
			-- Antes de soltarla enseña por dónde va a pasar
			local t = age / rules.Warn
			local peek = age / 0.95 % 1
			local angle = start + spin * peek * 3.2
			local way = v3(math.cos(angle), 0, math.sin(angle))
			guide.Size = v3(4, 0.4, rules.Length)
			guide.CFrame = CFrame.lookAlong(level(eye, LEVEL) + way * rules.Length / 2, way)
			guide.Transparency = 0.35 + 0.6 * peek
			charge.Size = Vector3.one * (4 + 18 * t + math.sin(age * 40) * 1.2)
			charge.CFrame = at(spot)
			beat -= dt
			if beat <= 0 then
				beat = 0.04
				local angle2, far = math.random() * TAU, 26 + math.random() * 20
				local from = spot + v3(math.cos(angle2) * far, math.random(-8, 22), math.sin(angle2) * far)
				Fx.beam(from, spot, LIGHT, 0.7, 0.14)
			end
			return
		end
		local angle = start + spin * swept(passed, flip)
		local way = v3(math.cos(angle), 0, math.sin(angle))
		if not fired then
			fired = true
			guide.Transparency = 1
			Fx.sphere(spot, 8, 40, LIGHT, 0.5, 0.2)
			Audio.play("LlamaGrande", spot, 1.6, 0.6)
			Audio.play("ExplosionGrande", spot)
			CameraController.shakeFrom(spot, 1, 460)
		end
		scan -= dt
		if scan <= 0 then
			scan = 0.05
			length = clear(eye, way)
		end
		local first = eye + way * 40
		local reach = math.max(length - 40, 4) * math.min(passed / 0.18, 1)
		local fade = math.clamp((rules.Seconds - passed) / 0.4, 0, 1)
		local flick = 1 + math.sin(age * 47) * 0.12
		local frame = CFrame.lookAlong(level(first, LEVEL + 2.4) + way * reach / 2, way)
		for index, part in { core, glow, haze } do
			local thick = ({ 3.6, 9, 22 })[index] * flick * (0.2 + 0.8 * fade)
			part.Size = v3(thick, if index == 3 then 11 else thick, reach)
			part.CFrame = frame
			part.Transparency = ({ 0, 0.5, 0.86 })[index]
		end
		charge.Size = Vector3.one * (15 + math.sin(age * 31) * 2)
		charge.CFrame = at(spot)
		beat -= dt
		if beat <= 0 then
			beat = 0.04
			local tip = first + way * reach
			-- El agua hierve por donde pasa, y donde da en la roca saltan chispas
			Fx.emit("Foam", level(first + way * reach * math.random(), 1), 3, rgb(255, 236, 200), 5)
			Fx.emit("Spark", level(tip, LEVEL + 3), if length < rules.Length then 10 else 2, LIGHT, 4)
			local camera = Workspace.CurrentCamera.CFrame.Position
			local offset = level(camera - eye, 0)
			local along = offset:Dot(way)
			if along > 0 and along < length and (offset - way * along).Magnitude < 34 then
				BossFx.wash(rgb(255, 222, 160), 0.1, 0.08)
				CameraController.shake(0.06)
			end
		end
		hum -= dt
		if hum <= 0 then
			hum = 0.7
			Audio.play("Zumbido", level(first + way * 60, 4), 1, 0.6)
			Audio.play("Llamarada", level(first + way * 60, 4), 0.9, 0.5)
		end
	end)
end

-- Cambia de tramo: los hilos tiran de él y se pone como una fiera.
function own.Fury(view, chapter: number)
	era += 1
	local from = Sculpt.joint(view, "Jaw", v3(0, 4, -17))
	local spots = {
		view.Whole:PointToWorldSpace(v3(-18, 12, -40)),
		view.Whole:PointToWorldSpace(v3(18, 12, -40)),
		view.Whole:PointToWorldSpace(v3(-40, 0, 6)),
		view.Whole:PointToWorldSpace(v3(40, 0, 6)),
		Sculpt.joint(view, "Tip", v3(0, 0, 24)),
	}
	Beast.threads(from, spots, 4)
	Audio.play("Golpazo")
	Audio.play("RugidoLargo", view.Center, 1.3, if chapter > 2 then 0.85 else 1)
	Audio.play("Trueno", nil, 1)
	BossFx.wash(rgb(236, 240, 255), 0.16, 0.3)
	Fx.ring(level(view.Center, 2), 20, 240, rgb(230, 190, 110), 1.3, 9)
	Beast.geyser(view.Center, 40, 46)
	CameraController.shakeFrom(view.Center, 1.2, 500)
end

-- Antes de cada ataque, unos tirones: los hilos le salen de la boca y le pasan por los cuernos y el lomo, por encima del agua. Él
-- sigue nadando, así que cada uno se le pone donde esté en ese momento.
function own.Tug(view)
	for beat = 0, 2 do
		task.delay(beat * 0.17, function()
			local whole = view.Whole
			Beast.threads(whole:PointToWorldSpace(v3(0, 13, -52)), {
				whole:PointToWorldSpace(v3(-16, 31, -20)),
				whole:PointToWorldSpace(v3(16, 31, -20)),
				whole:PointToWorldSpace(v3(0, 27, 12)),
			}, 1, 1.6)
		end)
	end
end

-- La presentación: algo enorme pasa por debajo del casco, de popa a proa.
function own.Glide(_view, seconds: number)
	local shapes = {
		-- tamaño, dónde y giro (en el sentido del barco)
		{ v3(62, 0.1, 100), v3(0, 0, 0), 0 },
		{ v3(50, 0.1, 40), v3(0, 0, -58), 0 },
		{ v3(24, 0.1, 80), v3(0, 0, 78), 0 },
		{ v3(54, 0.1, 20), v3(-46, 0, 2), 0.5 },
		{ v3(54, 0.1, 20), v3(46, 0, 2), -0.5 },
		{ v3(44, 0.1, 18), v3(-18, 0, 126), -0.5 },
		{ v3(44, 0.1, 18), v3(18, 0, 126), 0.5 },
	}
	local parts: { Part } = {}
	for _ = 1, #shapes do
		table.insert(parts, Fx.take(Block, ABYSS, M.SmoothPlastic, 1))
	end
	-- La panza y los ojos se le ven brillar desde arriba
	local lamps =
		{ Fx.take(Block, Beast.Glow, M.Neon, 1), Fx.take(Block, AMBER, M.Neon, 1), Fx.take(Block, AMBER, M.Neon, 1) }
	for _, lamp in lamps do
		table.insert(parts, lamp)
	end
	local beat = 0
	local start = hull() or CFrame.identity
	Audio.play("Fondo", start.Position, 1.4, 0.8)
	show(parts, seconds, function(age, dt)
		local t = age / seconds
		local boat = hull() or start
		local base = CFrame.lookAlong(level(boat.Position, 0.5), level(boat.LookVector, 0).Unit)
			* at(math.sin(age * 1.4) * 10, 0, 250 - 520 * t)
			* turn(0, math.cos(age * 1.4) * 0.08, 0)
		local dim = 1 - 0.62 * math.sin(math.min(t * 1.1, 1) * math.pi)
		for index, shape in shapes do
			local part = parts[index]
			part.Size = shape[1] :: Vector3
			part.CFrame = base * at(shape[2] :: Vector3) * turn(0, shape[3] :: number, 0) * at(0, index * 0.012, 0)
			part.Transparency = dim
		end
		lamps[1].Size = v3(20, 0.1, 62)
		lamps[1].CFrame = base * at(0, 0.12, 6)
		for index = 2, 3 do
			lamps[index].Size = v3(9, 0.1, 7)
			lamps[index].CFrame = base * at(if index == 2 then -17 else 17, 0.12, -66)
		end
		for _, lamp in lamps do
			lamp.Transparency = 0.55 + 0.45 * dim
		end
		beat -= dt
		if beat <= 0 then
			beat = 0.08
			Fx.emit("Foam", (base * at(math.random(-60, 60), 0.4, math.random(-70, 130))).Position, 1, nil, 3)
			CameraController.shake(0.05)
		end
	end)
end

-- Vencido no estalla: suelta un último rugido, se da la vuelta y se hunde. Lo que pasa luego está en View/BossView.
local FAREWELL = 1.7
local function farewell(view: View)
	local puppet, base = view.Puppet, view.Base
	Audio.play("TragamaresRugido", view.Center, 1.3, 0.75)
	Audio.play("Golpazo")
	Beast.threads(mouth(view), { base:PointToWorldSpace(v3(-20, 20, -30)), base:PointToWorldSpace(v3(20, 20, -30)) }, 3)
	BossFx.wash(rgb(255, 246, 226), 0.2, 0.3)
	CameraController.shake(1)
	local list: { BasePart }, frames: { CFrame } = {}, {}
	local age, beat = 0, 0
	Fx.run(function(dt)
		age += dt
		local t = age / FAREWELL
		if t >= 1 then
			Beast.splash(base.Position, 7)
			puppet.Model:Destroy()
			return true
		end
		local sink = math.max(t - 0.35, 0) / 0.65
		local whole = base
			* at(math.sin(age * 50) * 0.4 * (1 - t), 8 * math.sin(math.min(t * 2.4, 1) * math.pi) - 62 * sink ^ 1.7, 0)
			* turn(0.4 * math.sin(math.min(t * 2, 1) * math.pi) - 0.5 * sink, 0, math.pi * 0.8 * t * t)
		view.Whole = whole
		Beast.limbs(
			view,
			turn(-1 + 0.6 * t, 0, 0),
			turn(math.sin(age * 9) * 0.3, 0, 0),
			turn(math.sin(age * 9 - 0.9) * 0.4, 0, 0),
			0.5
		)
		table.clear(list)
		table.clear(frames)
		for _, piece in puppet.Pieces do
			local bone = piece.Bone
			table.insert(list, piece.Part)
			table.insert(frames, whole * bone.Pivot * bone.Pose * piece.Offset)
		end
		Workspace:BulkMoveTo(list, frames, Enum.BulkMoveMode.FireCFrameChanged)
		beat -= dt
		if beat <= 0 then
			beat = 0.12
			local spot = whole:PointToWorldSpace(v3(math.random(-20, 20), math.random(-10, 16), math.random(-40, 40)))
			Fx.sphere(spot, 2, 9, rgb(255, 230, 170), 0.3, 0.15)
			Fx.emit("Foam", level(spot, 1), 6, nil, 6)
			Audio.play("Pop", spot, 1, 0.5 + t * 0.5)
		end
		return nil
	end)
end

return {
	{
		Species = "tragamares",
		Behavior = "Leviathan",
		Voice = "TragamaresRugido",
		Exposed = "Aim for the throat!",
		Build = build,
		Animate = animate,
		Frame = churn,
		Farewell = farewell,
		Own = own,
	},
} :: { Sculpt.Skin }
