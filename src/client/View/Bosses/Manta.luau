--!strict
-- La Manta Eléctrica: una colcha de cuadros que vuela como una mantarraya. Lleva gorro de dormir, flecos, el mando de la
-- temperatura en el lomo y, de cola, un cable con su enchufe. Las bolas de los cuatro mástiles también son suyas: se apagan
-- cuando el mástil se quema.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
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
local dark, eyes = Sculpt.dark, Sculpt.eyes
local pose, follow, pin, park = Sculpt.pose, Sculpt.follow, Sculpt.pin, Sculpt.park
local CLOTH, FUR, METAL, NEON = Sculpt.CLOTH, Sculpt.FUR, Sculpt.METAL, Sculpt.NEON
local INK = Sculpt.INK

local MASTS = BossConfig.manta.Masts
local CREAM, CORD, CAP = rgb(196, 186, 164), rgb(46, 46, 52), rgb(142, 60, 62)
local VOLT, PALE = rgb(70, 132, 196), rgb(196, 226, 244)
local BALL: Make.Look = { Material = Enum.Material.Neon, Shape = Enum.PartType.Ball }
local KNOB: Make.Look = { Material = Enum.Material.SmoothPlastic, Shape = Enum.PartType.Cylinder }

local function build(k: Kit, variant: MonsterConfig.Variant)
	local navy, ochre = variant.Body, variant.Accent
	local function check(index: number): Color3
		return if index % 2 == 0 then navy else ochre
	end

	-- La colcha, acolchada
	local body = k.Bone("Body", at(0, 2, 0))
	for row = -1, 1 do
		for column = -1, 1 do
			k.Add(body, v3(2.2, 1, 2.2), at(column * 2.12, 0, row * 2.12), check(row + column), FUR)
		end
	end
	k.Add(body, v3(5.4, 0.5, 5.4), at(0, -0.55, 0), CREAM, CLOTH)
	-- El mando de la temperatura, al máximo
	k.Add(body, v3(1.7, 0.5, 2.3), at(0, 0.7, 0.6), rgb(196, 192, 180))
	k.Add(body, v3(0.4, 1.1, 1.1), at(0, 1.05, 0.95) * turn(0, 0, math.pi / 2), rgb(120, 116, 110), KNOB)
	k.Add(body, v3(0.5, 0.3, 0.5), at(0, 1, -0.15), rgb(120, 40, 34), NEON)
	table.insert(k.Puppet.Lamps, Sculpt.last(k))

	-- La cara: párpados a medio caer y las dos esquinas enrolladas
	local head = k.Bone("Head", at(0, 2, -3.2))
	k.Add(head, v3(4, 1.3, 1.7), at(0, 0, -0.4), navy, FUR)
	k.Add(head, v3(1.8, 0.26, 0.3), at(0, -0.4, -1.25), INK)
	eyes(k, head, v3(0, 0.3, -1.1), 0.98, 0.95, dark(navy, 0.25))
	for _, side in { -1, 1 } do
		k.Add(head, v3(0.7, 0.7, 1.9), at(side * 1.75, -0.05, -1.8) * turn(0, side * 0.25, 0), ochre, FUR)
		k.Add(head, v3(1.05, 1.05, 0.5), at(side * 1.55, -0.05, -2.8) * turn(0, side * 0.25, 0), CREAM, CLOTH)
	end

	local cap = k.Bone("Cap", at(0, 2.7, -3.2))
	k.Add(cap, v3(2.9, 0.6, 2), at(0, 0.1, 0), CREAM, FUR)
	k.Add(cap, v3(2.3, 1, 1.6), at(0, 0.75, 0.15) * turn(0.15, 0, 0), CAP, CLOTH)
	local tip = k.Bone("CapTip", at(0, 3.9, -2.9))
	k.Add(tip, v3(1.5, 1, 1.3), at(0.25, 0.1, 0.5) * turn(0.6, 0, -0.3), CAP, CLOTH)
	k.Add(tip, v3(0.8, 0.8, 1.2), at(0.7, 0.05, 1.5) * turn(-0.2, 0, -0.4), CAP, CLOTH)
	k.Add(tip, v3(0.95, 0.95, 0.95), at(1, -0.35, 2.3), CREAM, FUR)

	-- Las alas, en dos tramos por lado, con flecos en la punta
	for _, side in { -1, 1 } do
		local name = if side < 0 then "L" else "R"
		local wing = k.Bone("Wing" .. name, at(side * 3.1, 2, 0))
		for row = -1, 1 do
			local depth = if row == 0 then 2.2 else 1.9
			k.Add(wing, v3(2.3, 0.8, depth), at(side * 1.1, 0, row * 1.95 + 0.1), check(row), FUR)
		end
		k.Add(wing, v3(2.3, 0.5, 5.6), at(side * 1.1, -0.42, 0.1), CREAM, CLOTH)
		local outer = k.Bone("Tip" .. name, at(side * 5.3, 2, 0.1))
		k.Add(outer, v3(2, 0.65, 2.2), at(side * 0.95, 0, -0.9), check(0), FUR)
		k.Add(outer, v3(1.8, 0.6, 1.8), at(side * 0.85, 0, 1), check(1), FUR)
		k.Add(outer, v3(1.5, 0.55, 1.5), at(side * 2.4, 0, -1.1) * turn(0, side * 0.5, 0), check(1), CLOTH)
		for index = 0, 3 do
			local spot = at(side * (2.9 - index * 0.35), -0.05, -0.3 + index * 0.72) * turn(0, side * -0.35, 0)
			k.Add(outer, v3(0.9, 0.2, 0.26), spot, CREAM, CLOTH)
		end
	end

	-- La cola es el cable
	for index = 1, 3 do
		local tail = k.Bone("Cord" .. index, at(0, 2, 0.6 + index * 2.5))
		k.Add(tail, v3(0.5, 0.5, 2.7), at(0, 0, 1.2), if index == 2 then dark(CORD, 0.4) else CORD)
		if index == 3 then
			k.Add(tail, v3(1.2, 1.2, 1.3), at(0, 0, 2.9), CORD, FUR)
			for _, side in { -1, 1 } do
				k.Add(tail, v3(0.22, 0.22, 1), at(side * 0.32, 0, 3.9), rgb(176, 172, 160), METAL)
			end
		end
	end

	for index = 1, MASTS.Count do
		local mast = k.Bone("Mast" .. index, at())
		k.Add(mast, v3(1.9, 1.9, 1.9), at(), VOLT, BALL)
		local burnt = k.Bone("Soot" .. index, at())
		k.Add(
			burnt,
			v3(1.8, 1.8, 1.8),
			at(),
			rgb(40, 38, 40),
			{ Material = Enum.Material.Slate, Shape = Enum.PartType.Ball }
		)
	end

	table.insert(k.Puppet.Weak, {
		Offset = v3(0, 0.6, -0.6) * k.Scale,
		Radius = 3.4 * k.Scale,
		Poses = { Pose.Rest, Pose.Under },
	})
	k.Puppet.Height = 5.5 * k.Scale
end

-- Hasta cuándo está quemado cada mástil.
local burnt: { [number]: { [number]: number } } = {}

local function mastTop(view: View, index: number): Vector3?
	local home = view.Holder:GetAttribute("Home")
	if typeof(home) ~= "Vector3" then
		return nil
	end
	local angle = (index - 0.5) / MASTS.Count * TAU
	return home + v3(math.cos(angle) * MASTS.Reach, MASTS.Height, math.sin(angle) * MASTS.Reach)
end

local function flap(view: View, inner: number, outer: number, sweep: number)
	for _, side in { -1, 1 } do
		local name = if side < 0 then "L" else "R"
		pose(view, "Wing" .. name, turn(0, side * -sweep, side * inner))
		follow(view, "Tip" .. name, "Wing" .. name, turn(0, side * -sweep, side * outer))
	end
end

-- El cable, en cadena: cada tramo se dobla `bend` más que el anterior.
local function cord(view: View, bend: number, sway: number)
	pose(view, "Cord1", turn(bend, sway, 0))
	follow(view, "Cord2", "Cord1", turn(bend, sway * 1.3, 0))
	follow(view, "Cord3", "Cord2", turn(bend, sway * 1.6, 0))
end

local function animate(view: View, t: number, _walk: number, now: number): CFrame
	local state = view.Pose
	local gone = burnt[view.Id]
	for index = 1, MASTS.Count do
		local top = mastTop(view, index)
		local dead = gone ~= nil and now < (gone[index] or 0)
		if top then
			pin(view, "Mast" .. index, if dead then Sculpt.PARKED else at(top + UP * math.sin(now * 3 + index) * 0.15))
			pin(view, "Soot" .. index, if dead then at(top) else Sculpt.PARKED)
		else
			park(view, "Mast" .. index)
			park(view, "Soot" .. index)
		end
	end

	local slow = now * 3.4
	local head: CFrame = turn(math.sin(now * 1.7) * 0.06, math.sin(now * 0.9) * 0.15, 0)
	local cap: CFrame = turn(0, 0, math.sin(now * 2.1) * 0.05)
	local tip: CFrame = turn(math.sin(slow - 1) * 0.16, 0, math.sin(now * 2.3) * 0.14)
	local whole: CFrame = at(0, math.sin(slow) * -0.35, 0) * turn(math.sin(slow) * 0.03, 0, 0)
	pose(view, "Body", CFrame.identity)

	local function lying(k: number)
		return at(0, -1.45 * k, 0)
	end

	if state == Pose.Hidden or state == Pose.Under then
		-- Extendida en el suelo, como si alguien se la hubiera dejado olvidada
		local breath = math.sin(now * 1.5) * 0.02
		flap(view, -0.02 + breath, 0.02 - breath, 0)
		cord(view, 0, 0.35)
		head = turn(-0.06, 0, 0)
		whole = lying(1)
	elseif state == Pose.Cower then
		-- Se despereza: levanta una punta, luego la otra
		local k = math.min(t / 0.9, 1)
		flap(view, 0.5 * k + math.sin(now * 14) * 0.08 * k, 0.4 * k, 0)
		cord(view, 0.12 * k, math.sin(now * 6) * 0.3)
		head = at(0, 0.8 * k, 0) * turn(0.4 * k, 0, 0)
		whole = lying(1 - k * 0.8)
	elseif state == Pose.Rest or state == Pose.Stun then
		-- Achicharrada: tiritones, flecos de punta y el gorro torcido
		local fall = state == Pose.Stun
		local twitch = math.sin(now * 38) * (if math.sin(now * 2.4) > 0.3 then 0.12 else 0.03)
		flap(view, (if fall then 0.9 else 0.12) + twitch, (if fall then 0.7 else -0.1) - twitch, 0)
		cord(view, if fall then 0.5 else 0.02, math.sin(now * 5) * 0.4)
		head = at(0, if fall then 0 else -0.2, 0) * turn(-0.12, twitch, 0.1)
		cap = at(0.5, 0.1, 0) * turn(0, 0, -0.35)
		whole = if fall then turn(t * 3, 0, t * 5) else lying(1) * turn(twitch * 0.15, 0, 0)
	elseif state == Pose.Roar then
		local k = math.min(t / 0.2, 1)
		flap(view, 0.8 * k + math.sin(now * 30) * 0.12, 0.6 * k, 0)
		cord(view, 0.35 * k, math.sin(now * 18) * 0.25)
		head = turn(0.45 * k, 0, math.sin(now * 28) * 0.1)
		whole = at(0, 1.2 * k, 0) * turn(0.3 * k, 0, 0)
	elseif state == Pose.Charge then
		-- Se carga: las alas arriba y temblando
		local k = math.min(t / 0.3, 1)
		flap(view, 0.45 * k + math.sin(now * 46) * 0.06, 0.4 * k, 0)
		cord(view, 0.18 * k + math.sin(now * 20) * 0.05, 0)
		whole = at(0, 0.3 * k, 0) * turn(-0.1 * k, 0, 0)
	elseif state == Pose.Cast then
		local k = 1 - math.min(t / 0.5, 1)
		flap(view, -0.55 * k + math.sin(slow) * 0.3 * (1 - k), -0.5 * k + math.sin(slow - 0.9) * 0.3, 0)
		cord(view, -0.1, math.sin(now * 3) * 0.15)
	elseif state == Pose.Windup then
		-- Coge impulso hacia atrás
		local k = math.min(t / 0.3, 1)
		flap(view, 0.7 * k, 0.6 * k, 0)
		cord(view, 0.25 * k, 0)
		whole = at(0, 0.5 * k, 1.6 * k) * turn(0.35 * k + math.sin(now * 50) * 0.015, 0, 0)
	elseif state == Pose.Attack then
		-- En picado: alas hacia atrás, como un avión de papel
		local k = math.min(t / 0.12, 1)
		flap(view, 0.12 * k, 0.1 * k, 0.45 * k)
		cord(view, 0, math.sin(now * 30) * 0.08)
		whole = turn(0, 0, math.sin(now * 9) * 0.12)
	elseif state == Pose.Spin then
		-- Enchufada en el centro, dando vueltas con el cable
		flap(view, 0.3 + math.sin(now * 20) * 0.1, 0.25, 0.2)
		cord(view, -0.5, 0)
		whole = at(0, 1, 0) * turn(-0.15, now * 5, 0)
	else
		local quick = state == Pose.Move or state == Pose.Air
		local beat = if quick then now * 9 else slow
		flap(view, math.sin(beat) * (if quick then 0.5 else 0.34), math.sin(beat - 0.9) * 0.42, 0)
		cord(view, math.sin(slow - 1.4) * 0.1, math.sin(now * 1.6) * 0.16)
	end
	pose(view, "Head", head)
	follow(view, "Cap", "Head", cap)
	follow(view, "CapTip", "Cap", tip)
	return whole
end

local crackle = 0
local function frame(view: View, dt: number, now: number)
	crackle += dt
	if crackle < 0.06 then
		return
	end
	crackle = 0
	local hot = view.Pose == Pose.Charge or view.Pose == Pose.Rest or view.Pose == Pose.Spin
	if hot or math.random() < 0.12 then
		local spot = v3((math.random() - 0.5) * 12, 2.4, (math.random() - 0.5) * 5)
		Fx.emit("Spark", Sculpt.point(view, spot), if hot then 3 else 1, VOLT)
	end
	if view.Pose == Pose.Rest then
		Fx.emit("Smoke", Sculpt.point(view, v3((math.random() - 0.5) * 6, 1.5, 0)), 1, rgb(120, 116, 112), 1.2)
	elseif view.Pose == Pose.Attack then
		Fx.emit("Dust", view.Base.Position, 3, nil, 2)
	end
	for index, ends in burnt[view.Id] or {} do
		local top = if now < ends then mastTop(view, index) else nil
		if top and math.random() < 0.3 then
			Fx.emit("Smoke", top + UP, 1, rgb(90, 88, 88), 1.4)
		end
	end
end

local own: { [string]: (View, ...any) -> () } = {}

-- Una piedra de granizo: aparece en lo alto y llega al suelo justo cuando se cumple su aviso.
local FALL = 0.45
function own.Stone(_view, spot: Vector3, seconds: number)
	local stone = Fx.take(Enum.PartType.Block, rgb(176, 214, 230), Enum.Material.Ice, 1)
	stone.Size = Vector3.one * (2.4 + math.random() * 1.4)
	local spinX, spinY = 6 + math.random() * 8, 6 + math.random() * 8
	local age = 0
	Fx.run(function(dt)
		age += dt
		local left = seconds - age
		if left <= 0 then
			Fx.give(stone)
			return true
		elseif left < FALL then
			stone.Transparency = 0.1
			stone.CFrame = at(spot + UP * (left * 170 + 1)) * turn(spinX * age, spinY * age, 0)
		end
		return nil
	end)
end

-- El rayo cae de verdad: de la manta al suelo y, si hay un mástil al lado, sube por él y vuelve.
function own.Bolt(view, spot: Vector3, mast: number)
	local from = Sculpt.point(view, v3(0, 1.4, 0))
	Fx.bolt(from, spot, PALE, 0.3, 1.5)
	Fx.bolt(from, spot, VOLT, 0.4, 0.8)
	Fx.explosion(spot + UP, 7, "Shock")
	Fx.emit("Spark", spot + UP * 2, 14, PALE, 1.6)
	Audio.play("Rayo", spot, 1.2)
	CameraController.shakeFrom(spot, 0.5, 130)
	local top = if mast > 0 then mastTop(view, mast) else nil
	if top then
		task.delay(0.1, function()
			Fx.bolt(spot, top, PALE, 0.35, 1.1)
			Fx.bolt(top, from, PALE, 0.45, 1.8)
			Fx.sphere(top, 2, 12, VOLT, 0.4, 0.4)
			Audio.play("Trueno", top, 1)
		end)
	end
end

function own.Short(view, mast: number, seconds: number)
	local gone = burnt[view.Id] or {}
	burnt[view.Id] = gone
	gone[mast] = os.clock() + seconds
	local spot = view.Center
	Fx.sphere(spot, 4, 20, PALE, 0.45, 0.35)
	Fx.emit("Spark", spot, 40, PALE, 2)
	BossFx.write(spot + UP * 8, "SHORT CIRCUIT!", "Good", 52, 1.6)
	CameraController.shakeFrom(spot, 0.9, 200)
	Audio.play("Zumbido", spot, 1.4, 1.2)
end

-- El botón de encendido.
function own.Light(view)
	Audio.play("Interruptor", view.Center, 1.6)
	Audio.play("Zumbido", view.Center, 1)
	Fx.emit("Spark", view.Center, 24, VOLT, 1.6)
end

-- Cae como lo que es: una manta mojada.
function own.Flop(view)
	local spot = view.Base.Position + UP
	Fx.explosion(spot, 22, "Slam")
	Fx.ring(spot, 6, 32, CREAM, 0.5, 3)
	Audio.play("Desplome", spot, 1.2)
end

-- La comba: un cable de lado a lado que da vueltas. Antes de empezar enseña por dónde va a salir.
function own.Rope(view, center: Vector3, start: number, speed: number, reach: number, warn: number, seconds: number)
	local cables: { Part } = {}
	for _ = 1, 10 do
		table.insert(cables, Fx.take(Enum.PartType.Block, rgb(255, 70, 70), Enum.Material.Neon, 0.5))
	end
	local age, lit, spark = 0, false, 0
	Audio.play("Zumbido", center, 1.2, 0.8)
	Fx.run(function(dt)
		age += dt
		if age > warn + seconds or not view.Holder.Parent or (age > 0.4 and view.Pose == Pose.Roar) then
			for _, part in cables do
				Fx.give(part)
			end
			return true
		end
		local passed = math.max(age - warn, 0)
		if not lit and age >= warn then
			lit = true
			for _, part in cables do
				part.Color, part.Transparency = VOLT, 0
			end
			Audio.play("Chispazo", center, 1.6, 0.7)
		end
		local angle = start + speed * passed
		if not lit then
			angle += math.sin(age * 5) * 0.12 * math.sign(speed) -- amaga hacia el lado por el que va a girar
		end
		local way = v3(math.cos(angle), 0, math.sin(angle))
		local side = v3(-way.Z, 0, way.X)
		local half = #cables / 2
		for index, part in cables do
			local arm = if index <= half then 1 else -1
			local place = (index - 1) % half
			local near, far = place / half * reach, (place + 1) / half * reach
			local shake = if lit then (math.random() - 0.5) * 0.7 else 0
			local a = center + way * near * arm + UP * 1.5 + side * shake
			local b = center + way * far * arm + UP * 1.5 - side * shake
			part.Size = v3(if lit then 0.8 else 0.4, if lit then 0.8 else 0.4, (b - a).Magnitude + 0.4)
			part.CFrame = CFrame.lookAt((a + b) / 2, b)
		end
		spark += dt
		if lit and spark > 0.05 then
			spark = 0
			Fx.emit("Spark", center + way * (math.random() * 2 - 1) * reach + UP * 1.5, 2, VOLT)
		end
		return nil
	end)
end

return {
	{
		Species = "manta",
		Face = { At = Vector3.new(0, 2.3, -3), Size = 5 },
		Behavior = "Blanket",
		Voice = "TragamaresRugido",
		Pitch = 1.8,
		Exposed = "She's on the ground!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
