--!strict
-- El Farolero: un pez abisal que es casi todo boca, con un farol de barco colgando de una caña que le sale de la frente. El
-- farol da luz de verdad y cambia de color: verde, rojo, naranja o apagado. Dormido no se ve más que un cofre como los
-- demás... del que sale una caña.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Parent.Controllers.CameraController)
local BossFx = require(script.Parent.Parent.BossFx)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Sculpt = require(script.Parent.Parent.Sculpt)

type View = Sculpt.View
type Kit = Sculpt.Kit

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local TAU = math.pi * 2
local dark, octagon, eyes = Sculpt.dark, Sculpt.octagon, Sculpt.eyes
local pose, follow, place, park = Sculpt.pose, Sculpt.follow, Sculpt.place, Sculpt.park
local ROCK, STONE, SKIN, METAL, NEON = Sculpt.ROCK, Sculpt.STONE, Sculpt.SKIN, Sculpt.METAL, Sculpt.NEON
local IVORY = Sculpt.IVORY

-- Qué luz lleva encendida (atributo Look).
local CHEST, GREEN, RED, ORANGE, DARK = 0, 1, 2, 3, 4
type Lamp = { Glass: Color3, Light: Color3, Wash: Color3, Brightness: number }
local LAMPS: { [number]: Lamp } = {
	[GREEN] = { Glass = rgb(64, 150, 62), Light = rgb(150, 236, 140), Wash = rgb(226, 255, 224), Brightness = 0 },
	[RED] = { Glass = rgb(176, 24, 18), Light = rgb(255, 92, 74), Wash = rgb(255, 176, 166), Brightness = 0.02 },
	[ORANGE] = { Glass = rgb(196, 106, 24), Light = rgb(255, 176, 84), Wash = rgb(255, 228, 188), Brightness = 0 },
	[DARK] = { Glass = rgb(34, 38, 44), Light = rgb(80, 110, 130), Wash = rgb(176, 188, 224), Brightness = -0.06 },
}
local GLOW, GUM = rgb(36, 104, 112), rgb(120, 52, 58)
-- Los colores del cofre de verdad (server/World/Build.luau)
local WOOD, PLANK, IRON, RUST, BRASS =
	rgb(116, 84, 62), rgb(72, 54, 46), rgb(40, 44, 52), rgb(142, 84, 56), rgb(214, 172, 74)
local FISH = { "Body", "Jaw", "FinL", "FinR", "Tail", "Rod1", "Rod2", "Lamp" }

type Bulb = { Piece: Sculpt.Piece, Light: PointLight, Look: number }
local bulbs: { [any]: Bulb } = setmetatable({}, { __mode = "k" }) :: any

local function build(k: Kit, variant: MonsterConfig.Variant)
	local main, light = variant.Body, variant.Accent
	local shade = dark(main, 0.3)

	local body = k.Bone("Body", at(0, 4.4, 0.4))
	octagon(k, body, v3(6.4, 5, 6), at(0, 0.7, 0.8), main, ROCK)
	k.Add(body, v3(6.2, 1.7, 3), at(0, 2.5, -2.1) * turn(-0.22, 0, 0), dark(main, 0.12), ROCK)
	k.Add(body, v3(4.4, 4, 2.8), at(0, 0.3, 4.6), dark(main, 0.08), ROCK)
	k.Add(body, v3(5, 1, 5), at(0, -2.2, 1), light, SKIN)
	for _, side in { -1, 1 } do
		k.Add(body, v3(1.2, 3.4, 3.6), at(side * 3.1, 0.4, -1.3), shade, STONE)
		for index = 0, 1 do
			-- Puntitos que brillan en la oscuridad
			k.Add(body, v3(0.24, 0.6, 0.6), at(side * 3.62, 1.4 - index * 1.5, -0.4 + index * 2), GLOW, NEON)
		end
	end
	for index = 0, 2 do
		k.Add(
			body,
			v3(0.5, 1.9 - index * 0.3, 1.5),
			at(0, 3.6 - index * 0.7, 1.2 + index * 1.8) * turn(0.4, 0, 0),
			shade,
			Sculpt.ROCK_WEDGE
		)
	end
	eyes(k, body, v3(0, 2.1, -3.65), 1.95, 1.15, shade)
	-- El paladar, los dientes de arriba y la garganta
	k.Add(body, v3(5, 0.5, 4), at(0, -0.5, -1.6), GUM, SKIN)
	k.Add(body, v3(3, 2, 0.5), at(0, -1.4, 0.2), rgb(150, 40, 34), NEON)
	for index = -2, 2 do
		local long = if index % 2 == 0 then 1.7 else 1.2
		k.Add(body, v3(0.6, long, 0.45), at(index * 1.05, 0.1 - long / 2, -3.45) * turn(-0.12, 0, index * 0.05), IVORY)
	end

	-- La mandíbula, más ancha que él
	local jaw = k.Bone("Jaw", at(0, 2.9, 1.4))
	k.Add(jaw, v3(6.6, 1.4, 6.2), at(0, -1.3, -2.5), dark(main, 0.1), ROCK)
	k.Add(jaw, v3(5.2, 1.5, 1.5), at(0, -0.9, -5.7), shade, STONE)
	k.Add(jaw, v3(5.4, 0.4, 5), at(0, -0.55, -2.5), GUM, SKIN)
	k.Add(jaw, v3(2.4, 0.5, 3.8), at(0, -0.2, -2.8) * turn(0.08, 0, 0), rgb(158, 92, 98), SKIN)
	for index = -3, 3 do
		local long = if index % 2 == 0 then 1.5 else 2.3
		k.Add(
			jaw,
			v3(0.55, long, 0.45),
			at(index * 0.86, -0.6 + long / 2, -5.5 + math.abs(index) * 0.12) * turn(0.14, 0, index * -0.07),
			IVORY
		)
	end
	for _, side in { -1, 1 } do
		k.Add(jaw, v3(0.45, 1.5, 0.55), at(side * 2.9, 0.1, -3.7) * turn(0, 0, side * -0.12), IVORY)
	end

	for _, side in { -1, 1 } do
		local fin = k.Bone(if side < 0 then "FinL" else "FinR", at(side * 3.3, 2.4, 1.2))
		k.Add(fin, v3(2.4, 0.8, 2), at(side * 1, -0.6, 0) * turn(0, 0, side * -0.5), shade, STONE)
		k.Add(fin, v3(2.2, 0.5, 2.8), at(side * 2.3, -1.8, -0.4) * turn(0, side * 0.2, side * -0.16), main, STONE)
		k.Add(fin, v3(1.2, 0.4, 0.6), at(side * 3.4, -2, -1.3) * turn(0, side * 0.5, 0), light, SKIN)
	end

	local tail = k.Bone("Tail", at(0, 4.5, 5.8))
	k.Add(tail, v3(2.5, 2.6, 2.2), at(0, 0, 1), main, ROCK)
	k.Add(tail, v3(1.5, 1.7, 1.7), at(0, 0.1, 2.7), shade, STONE)
	for _, way in { -1, 1 } do
		k.Add(tail, v3(0.5, 2.8, 1.7), at(0, way * 1.4, 4) * turn(way * -0.5, 0, 0), light, SKIN)
	end

	-- La caña y el farol
	local rod = k.Bone("Rod1", at(0, 7.4, -0.6) * turn(1.02, 0, 0))
	k.Add(rod, v3(0.6, 0.6, 3.9), at(0, 0, -1.8), shade, STONE)
	local rod2 = k.Bone("Rod2", at(0, 10.5, -2.5) * turn(-0.2, 0, 0))
	k.Add(rod2, v3(0.45, 0.45, 3.6), at(0, 0, -1.6), shade, STONE)
	local lamp = k.Bone("Lamp", at(0, 9.9, -5.7))
	k.Add(lamp, v3(0.2, 0.8, 0.2), at(0, -0.3, 0), IRON, METAL)
	k.Add(lamp, v3(1.9, 0.5, 1.9), at(0, -0.9, 0), IRON, METAL)
	k.Add(lamp, v3(1.2, 1.7, 1.2), at(0, -1.95, 0), LAMPS[GREEN].Glass, NEON)
	local glass = Sculpt.last(k)
	k.Add(lamp, v3(1.9, 0.4, 1.9), at(0, -2.95, 0), IRON, METAL)
	for index = 0, 1 do
		k.Add(lamp, v3(1.7, 1.8, 0.16), at(0, -1.95, 0) * turn(0, (index + 0.5) * math.pi / 2, 0), IRON, {
			Material = Enum.Material.Metal,
			Transparency = 0.35,
		})
	end
	bulbs[k.Puppet] = {
		Piece = glass,
		Light = Make.light(glass.Part, LAMPS[GREEN].Light, 46, 2.4),
		Look = -1,
	}

	-- El cofre: el mismo que hay en las islas, para que cuele (por eso se deshace el tamaño del pez)
	local chest, lid = k.Bone("Chest", at()), k.Bone("Lid", at(0, 2.85 / k.Scale, 2 / k.Scale))
	local function piece(bone: Sculpt.Bone, size: Vector3, spot: Vector3, color: Color3, look: any)
		k.Add(bone, size / k.Scale, at(spot / k.Scale), color, look)
	end
	piece(chest, v3(6, 2.8, 4), v3(0, 1.4, 0), WOOD, Sculpt.PLANKS)
	piece(chest, v3(6.3, 0.5, 4.3), v3(0, 0.25, 0), RUST, METAL)
	piece(lid, v3(6.2, 0.9, 4.2), v3(0, 0.45, -2), PLANK, Sculpt.PLANKS)
	piece(lid, v3(6, 0.8, 2.8), v3(0, 1.25, -2), WOOD, Sculpt.PLANKS)
	for _, x in { -2.75, 2.75 } do
		piece(chest, v3(0.7, 3, 4.3), v3(x, 1.45, 0), IRON, METAL)
		piece(lid, v3(0.74, 1.6, 4.4), v3(x, 0.8, -2), IRON, METAL)
	end
	piece(lid, v3(1.3, 1.5, 0.5), v3(0, 0, -4.15), BRASS, METAL)

	table.insert(k.Puppet.Weak, {
		Offset = v3(0, 3, -2.4) * k.Scale,
		Radius = 2.9 * k.Scale,
		Poses = { Pose.Gape, Pose.Rest },
	})
	k.Puppet.Height = 11 * k.Scale
end

local function paint(view: View)
	local bulb = bulbs[view.Puppet]
	if not bulb or bulb.Look == view.Look then
		return
	end
	bulb.Look = view.Look
	local lamp = LAMPS[view.Look]
	bulb.Light.Enabled = lamp ~= nil
	if lamp then
		bulb.Piece.Color = lamp.Glass
		bulb.Piece.Part.Color = lamp.Glass
		bulb.Piece.Part.Material = if view.Look == DARK then Enum.Material.Glass else Enum.Material.Neon
		bulb.Light.Color = lamp.Light
		bulb.Light.Brightness = if view.Look == DARK then 0.4 elseif view.Look == RED then 4 else 2.6
	end
end

local function animate(view: View, t: number, walk: number, now: number): CFrame
	paint(view)
	local state = view.Pose
	if view.Look == CHEST then
		-- Solo el cofre... y una caña que sale del suelo por detrás.
		for _, name in FISH do
			park(view, name)
		end
		pose(view, "Chest", CFrame.identity)
		local peek = if now % 5 > 4.6 then 0.12 * math.abs(math.sin(now * 30)) else 0
		pose(view, "Lid", turn(peek, 0, 0))
		place(view, "Rod1", at(0, -1, 3.4) * turn(1.25, 0, 0))
		place(view, "Rod2", at(0, 2.7, 2.1) * turn(-0.32, 0, 0))
		return CFrame.identity
	end
	park(view, "Chest")
	park(view, "Lid")

	local pace = math.clamp(view.Speed / 26, 0, 1.3)
	local step = math.sin(walk)
	local jaw: CFrame = turn(-0.08 + math.sin(now * 1.8) * 0.04, 0, 0)
	local tail: CFrame = turn(0, math.sin(now * 2.4) * 0.22, 0)
	local finL: CFrame = turn(math.max(step, 0) * 0.4 * pace, step * 0.45 * pace, math.sin(now * 2.1) * 0.06)
	local finR: CFrame = turn(math.max(-step, 0) * 0.4 * pace, step * 0.45 * pace, math.sin(now * 2.1) * -0.06)
	local rod: CFrame = turn(math.sin(now * 1.6) * 0.06, math.sin(now * 1.1) * 0.1, 0)
	local swing: CFrame = turn(math.sin(now * 2.3) * 0.16, 0, math.sin(now * 1.9) * 0.16)
	local whole: CFrame = at(0, math.abs(step) * 0.4 * pace, 0) * turn(0, 0, step * 0.06 * pace)
	pose(view, "Body", CFrame.identity)

	if state == Pose.Gape then
		-- Quieto como una estatua y con la boca abierta de par en par
		local k = 1 - (1 - math.min(t / 0.14, 1)) ^ 3
		jaw = turn(-0.62 * k + math.sin(now * 34) * 0.008, 0, 0)
		tail = CFrame.identity
		finL = turn(0, 0, 0.12)
		finR = turn(0, 0, -0.12)
		rod = turn(-0.1 * k, 0, 0)
		swing = CFrame.identity
		whole = turn(0.12 * k, 0, 0)
	elseif state == Pose.Cast then
		-- Con la luz verde baila: el farol va y viene como un péndulo
		local beat = math.sin(now * 6)
		rod = turn(0, beat * 0.5, beat * 0.14)
		swing = turn(0, 0, beat * 0.6)
		jaw = turn(-0.1 - math.abs(math.cos(now * 6)) * 0.12, 0, 0)
		whole = at(0, math.abs(beat) * 0.4, 0) * turn(0, 0, beat * 0.07)
	elseif state == Pose.Windup then
		local k = math.min(t / 0.3, 1)
		jaw = turn(-0.75 * k, 0, 0)
		whole = at(math.sin(now * 60) * 0.06, 0.1 * k, 1.6 * k) * turn(0.24 * k, 0, 0)
	elseif state == Pose.Attack then
		local k = 1 - math.min(t / 0.35, 1)
		jaw = turn(0.06 * k, 0, 0)
		rod = turn(-0.5 * k, 0, 0)
		whole = at(0, 0.5 * k, -3 * k) * turn(-0.2 * k, 0, 0)
	elseif state == Pose.Charge then
		-- Coge aire (o fuerza para soltar los farolillos)
		local k = math.min(t / 0.6, 1)
		jaw = turn(-0.3 * k + math.sin(now * 40) * 0.02, 0, 0)
		rod = turn(0.3 * k, 0, 0)
		whole = at(0, -0.3 * k, 0.8 * k) * turn(0.16 * k, 0, math.sin(now * 44) * 0.012)
	elseif state == Pose.Dive then
		-- Se entierra dando vueltas
		local k = math.min(t / 0.5, 1)
		whole = at(0, -13 * k * k, 0) * turn(0.5 * k, t * 7, 0)
		rod = turn(0.5 * k, 0, 0)
	elseif state == Pose.Air then
		-- Sale de un salto, con la boca hacia arriba
		local k = math.min(t / 0.55, 1)
		jaw = turn(-0.95 * (1 - k), 0, 0)
		rod = turn(-0.7 * (1 - k), 0, 0)
		whole = turn(1.15 - 1.5 * k, 0, 0)
	elseif state == Pose.Roar then
		local k = math.min(t / 0.25, 1)
		jaw = turn(-0.8 * k + math.sin(now * 30) * 0.04, 0, 0)
		rod = turn(0.2, math.sin(now * 18) * 0.3, 0)
		swing = turn(0, 0, math.sin(now * 18) * 0.6)
		whole = at(0, 0.8 * k, 0.6 * k) * turn(0.34 * k, 0, math.sin(now * 26) * 0.03)
	elseif state == Pose.Rest or state == Pose.Stun then
		-- Empachado: lengua fuera y el farol por los suelos
		local k = 1 - (1 - math.min(t / 0.5, 1)) ^ 3
		local breath = math.sin(now * 4)
		jaw = turn(-0.42 * k + breath * 0.05, 0, 0)
		rod = turn(-0.95 * k + breath * 0.04, 0.2 * k, 0)
		swing = turn(0.9 * k, 0, breath * 0.1)
		finL = turn(0, 0, 0.45 * k)
		finR = turn(0, 0, -0.45 * k)
		whole = at(0, -0.8 * k + breath * 0.08, 0) * turn(-0.06 * k, 0, 0.12 * k)
	end
	pose(view, "Jaw", jaw)
	pose(view, "Tail", tail)
	pose(view, "FinL", finL)
	pose(view, "FinR", finR)
	pose(view, "Rod1", rod)
	follow(view, "Rod2", "Rod1", rod)
	follow(view, "Lamp", "Rod2", swing)
	return whole
end

local beat = 0
local function frame(view: View, dt: number, _now: number)
	beat += dt
	if beat < 0.1 then
		return
	end
	beat = 0
	if view.Pose == Pose.Rest then
		Fx.emit("Foam", Sculpt.point(view, v3((math.random() - 0.5) * 4, 3, -5)), 1, nil, 0.8)
	elseif view.Pose == Pose.Dive or view.Pose == Pose.Air then
		Fx.emit("Dust", view.Base.Position + UP, 4, nil, 3)
	elseif view.Look == CHEST and math.random() < 0.08 then
		Fx.emit("Star", view.Base.Position + v3((math.random() - 0.5) * 6, 5, 0), 1)
	end
end

-- Efectos ---------------------------------------------------------------------------------------------------

local own: { [string]: (View, ...any) -> () } = {}

local function lampSpot(view: View): Vector3
	local bulb = bulbs[view.Puppet]
	return if bulb and view.Shown then bulb.Piece.Part.Position else Sculpt.point(view, v3(0, 8, -6))
end

local function close(view: View, reach: number): boolean
	return (Workspace.CurrentCamera.CFrame.Position - view.Center).Magnitude < reach
end

-- Cambia la luz: se tiñe todo, para que se note también de espaldas. En rojo, además, se calla la música.
function own.Light(view, color: number, seconds: number)
	local lamp = LAMPS[color]
	if not lamp or not close(view, 170) then
		return
	end
	BossFx.wash(lamp.Wash, seconds, lamp.Brightness)
	Audio.hush(if color == RED then seconds else 0)
	local spot = lampSpot(view)
	Fx.sphere(spot, 1, if color == RED then 14 else 8, lamp.Glass, 0.35, 0.4)
	if color ~= DARK then
		Fx.ring(view.Base.Position + UP, 6, 60, lamp.Glass, 0.45, 2.4)
	end
	if color == RED then
		Audio.play("Campana", nil, 0.8, 2.6)
	elseif color == ORANGE then
		Audio.play("Interruptor", nil, 1.1, 1.2)
	else
		Audio.play("Interruptor", nil, 1, 0.8)
	end
end

-- El latigazo a quien se ha movido.
function own.Lash(view, spot: Vector3)
	local from = lampSpot(view)
	Fx.bolt(from, spot, LAMPS[RED].Light, 0.3, 1.1)
	Fx.bolt(from, spot, IVORY, 0.16, 0.5)
	Fx.sphere(spot, 1, 6, LAMPS[RED].Glass, 0.3, 0.3)
	Fx.emit("Spark", spot, 12, LAMPS[RED].Light, 1.4)
	Audio.play("Latigazo", spot, 1.2)
	CameraController.shakeFrom(spot, 0.4, 60)
end

-- Todo vuela hacia su boca: se ve de dónde tira y con qué fuerza.
function own.Inhale(view, seconds: number)
	Audio.play("Aspirar", view.Center, 1.4)
	type Streak = { Part: Part, From: Vector3, Along: number }
	local streaks: { Streak } = {}
	for index = 1, 22 do
		table.insert(streaks, {
			Part = Fx.take(Enum.PartType.Block, rgb(188, 206, 212), Enum.Material.Neon, 0.55),
			From = Vector3.zero,
			Along = -index / 22,
		})
	end
	local age, shake = 0, 0
	Fx.run(function(dt)
		age += dt
		-- La postura llega un poco después que el aviso
		local stopped = age > 0.4 and view.Pose ~= Pose.Gape and view.Pose ~= Pose.Attack
		if age >= seconds or stopped or not view.Holder.Parent then
			for _, streak in streaks do
				Fx.give(streak.Part)
			end
			return true
		end
		local mouth = Sculpt.point(view, v3(0, 3.4, -3))
		for _, streak in streaks do
			local before = streak.Along
			streak.Along += dt * 1.7
			if before < 0 and streak.Along >= 0 or streak.Along >= 1 then
				streak.Along = math.max(streak.Along % 1, 0)
				local angle, reach = math.random() * TAU, 30 + math.random() * 26
				streak.From = view.Base.Position
					+ v3(math.cos(angle) * reach, 1 + math.random() * 12, math.sin(angle) * reach)
			end
			if streak.Along >= 0 then
				local eased = streak.Along * streak.Along
				local spot = streak.From:Lerp(mouth, eased)
				streak.Part.Size = v3(0.3, 0.3, 2 + 7 * eased)
				streak.Part.CFrame = CFrame.lookAt(spot, mouth)
			end
		end
		shake += dt
		if shake > 0.2 then
			shake = 0
			CameraController.shakeFrom(view.Center, 0.14, 90)
			Fx.emit("Dust", view.Base.Position + view.Base.LookVector * 14 + UP * 2, 3, nil, 2)
		end
		return nil
	end)
end

-- Por dónde va a salir: se ve la luz a través del suelo.
function own.Glow(_view, spot: Vector3, seconds: number)
	local core = Fx.take(Enum.PartType.Cylinder, LAMPS[GREEN].Glass, Enum.Material.Neon, 0.4)
	local age, crumb = 0, 0
	Audio.play("Derrumbe", spot, 0.9, 1.3)
	Fx.run(function(dt)
		age += dt
		if age >= seconds then
			Fx.give(core)
			return true
		end
		local t = age / seconds
		core.Size = v3(0.3, 5 + 15 * t, 5 + 15 * t)
		core.CFrame = at(spot + UP * 0.2) * turn(0, 0, math.pi / 2)
		core.Transparency = 0.7 - 0.45 * t
		crumb += dt
		if crumb > 0.07 then
			crumb = 0
			local angle, reach = math.random() * TAU, math.random() * 10
			Fx.emit("Dust", spot + v3(math.cos(angle) * reach, 0.6, math.sin(angle) * reach), 2, nil, 1.8)
		end
		return nil
	end)
end

-- Se acabó el disfraz.
function own.Reveal(view)
	local spot = view.Base.Position + UP * 2
	Fx.bits(spot, 22, {
		Colors = { WOOD, PLANK, IRON, BRASS },
		Speed = 34,
		Up = 48,
		Size = 1.5,
		Life = 1.2,
		Floor = view.Base.Position.Y,
	})
	Fx.emit("Smoke", spot, 14, nil, 2.6)
	Audio.play("Astillas", spot, 1.3)
	Audio.play("Mordisco", spot, 1.4)
	CameraController.shakeFrom(spot, 0.9, 120)
end

return {
	{
		Species = "farolero",
		Face = { At = Vector3.new(0, 5, -2.4), Size = 9, Look = GREEN },
		Behavior = "Lantern",
		Voice = "Abismo",
		Exposed = "He's stuffed!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
