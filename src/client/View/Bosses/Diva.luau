--!strict
-- Dame Jellybell: una medusa cantante de ópera que trabaja de lámpara de araña. La campana es la pantalla; en las puntas del
-- aro lleva velas, y de ella cuelgan los tentáculos, que son sartas de lágrimas de cristal. La cadena la sujeta siempre a la
-- viga, esté donde esté.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Sculpt = require(script.Parent.Parent.Sculpt)

type View = Sculpt.View
type Kit = Sculpt.Kit

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local HALF, EIGHTH, TAU = math.pi / 2, math.pi / 4, math.pi * 2
local M = Enum.Material
local Block = Enum.PartType.Block
local dark, pose, follow, pin = Sculpt.dark, Sculpt.pose, Sculpt.follow, Sculpt.pin
local SKIN, METAL, NEON = Sculpt.SKIN, Sculpt.METAL, Sculpt.NEON
local IVORY, INK = Sculpt.IVORY, Sculpt.INK

local RULES = BossConfig.diva
local BRASS, WAX, WINE = rgb(217, 164, 65), rgb(236, 226, 204), rgb(142, 40, 58)
local PLUM, LIPS, IRON = rgb(96, 44, 74), rgb(176, 34, 50), rgb(62, 66, 74)
local FLAME, TEAL, WARNING = rgb(164, 109, 48), rgb(62, 126, 130), rgb(190, 40, 44)
local TEARS = { rgb(214, 226, 226), rgb(92, 152, 156), rgb(206, 132, 150) }
local SHEER = { Material = M.Glass, Transparency = 0.18, Shadow = true } :: Make.Look
local TEAR = { Material = M.Glass, Transparency = 0.1 } :: Make.Look
local HOOK, MOUTH, STRINGS, LINKS = 9.7, 5.14, 6, 8
local DOWN = CFrame.new(0, -HOOK, 0) -- la campana cuelga del gancho: sus medidas, desde el suelo

-- Lo que cambia de medida en cada cuadro: la cadena (la varilla y sus eslabones) y el hueco de la boca.
type Extra = { Chain: { Sculpt.Piece }, Mouth: Sculpt.Piece }
local extras = setmetatable({}, { __mode = "k" }) :: { [Sculpt.Puppet]: Extra }

local function build(k: Kit, variant: MonsterConfig.Variant)
	local main, light = variant.Body, variant.Accent

	local body = k.Bone("Body", at(0, HOOK, 0))
	-- La campana. El tramo de la cara es de ocho lados iguales; los demás hacen picos, y el de encima le cae en flequillo
	for index = 0, 3 do
		local side = DOWN * at(0, 5.75, 0) * turn(0, index * EIGHTH, 0)
		k.Add(body, v3(2.24, 2.5, 5.4 - index * 0.02), side, if index % 2 == 0 then main else dark(main, 0.06), SKIN)
	end
	Sculpt.octagon(k, body, v3(4.4, 1.3, 4.4), DOWN * at(0, 7.45, 0), light, SHEER)
	Sculpt.octagon(k, body, v3(3, 1, 3), DOWN * at(0, 8.5, 0), light, SHEER)
	Sculpt.octagon(k, body, v3(1.4, 0.5, 1.4), DOWN * at(0, 9.15, 0), BRASS, METAL)
	k.Add(body, v3(0.3, 1.1, 1.1), CFrame.identity, BRASS, Sculpt.DISC)
	-- El aro: delante lleva una muesca, para no taparle la boca, y en los demás picos, una vela
	Sculpt.octagon(k, body, v3(5.5, 0.5, 5.5), DOWN * at(0, 4.4, 0) * turn(0, EIGHTH / 2, 0), BRASS, METAL)
	Sculpt.octagon(k, body, v3(4.6, 0.5, 4.6), DOWN * at(0, 3.95, 0), light, SKIN)
	for index = 1, 6 do
		local tip = DOWN * turn(0, (index + 0.5) * EIGHTH, 0) * at(0, 5.2, -3.55)
		k.Add(body, v3(0.62, 1.3, 0.62), tip, WAX, SKIN)
		k.Add(body, v3(0.36, 0.7, 0.36), tip * at(0, 1.05, 0) * turn(0, 0.6, 0), FLAME, NEON)
	end

	-- La cara: ojazos, pestañas, un lunar y los labios pintados
	for _, side in { -1, 1 } do
		k.Add(body, v3(1.02, 0.98, 0.2), DOWN * at(side * 0.62, 6.15, -2.72), IVORY)
		k.Add(body, v3(0.4, 0.62, 0.1), DOWN * at(side * 0.5, 6.02, -2.84), INK)
	end
	k.Add(body, v3(0.17, 0.17, 0.16), DOWN * at(0.95, 5.3, -2.7), INK)
	k.Add(body, v3(0.96, 0.5, 0.14), DOWN * at(0, MOUTH, -2.72), INK)
	local mouth = Sculpt.last(k)
	k.Add(body, v3(1.24, 0.26, 0.34), DOWN * at(0, MOUTH + 0.1, -2.76), LIPS, SKIN)
	local lids = k.Bone("Lids", at(0, 6.15, -2.8))
	for _, side in { -1, 1 } do
		k.Add(lids, v3(1.14, 1.04, 0.22), at(side * 0.62, 0, -0.06), PLUM, SKIN)
		k.Add(lids, v3(1.36, 0.16, 0.56), at(side * 0.7, -0.5, -0.28) * turn(0, 0, side * 0.14), INK)
	end
	local lip = k.Bone("Lip", at(0, MOUTH - 0.14, -2.78))
	k.Add(lip, v3(0.9, 0.28, 0.36), at(), LIPS, SKIN)

	-- Una pluma, porque sin pluma no se canta
	local plume = k.Bone("Plume", at(1.5, 7.9, -0.8))
	k.Add(plume, v3(0.5, 1.7, 0.2), at(0.2, 0.8, 0.1) * turn(-0.15, 0, -0.24), TEAL, SKIN)
	k.Add(plume, v3(0.74, 1.6, 0.16), at(0.72, 2.1, 0.5) * turn(-0.6, 0, -0.5), dark(TEAL, 0.1), SKIN)

	-- La bombilla: solo se le ve tumbada (o desde debajo)
	local bulb = k.Bone("Bulb", at(0, 3.5, 0))
	k.Add(bulb, v3(1.3, 0.6, 1.3), at(0, 0.1, 0), BRASS, METAL)
	k.Add(bulb, v3(1.6, 1.6, 1.6), at(0, -0.85, 0), FLAME, { Material = M.Neon, Shape = Enum.PartType.Ball })

	-- Los tentáculos, y dos con guantes de gala
	for index = 1, STRINGS do
		local string = k.Bone("String" .. index, turn(0, (index - 0.5) / STRINGS * TAU, 0) * at(0, 3.8, -1.85))
		for bead = 1, 3 do
			local color = TEARS[(index + bead) % 3 + 1]
			if bead == 3 then
				k.Add(string, v3(0.76, 1.3, 0.76), at(0, -2.75, 0) * turn(0, 0.78, 0), color, TEAR)
			else
				local size = 0.5 + bead * 0.1
				k.Add(string, Vector3.one * size, at(0, 0.3 - bead * 0.92, 0) * turn(0.6, bead, 0.78), color, TEAR)
			end
		end
	end
	for _, side in { -1, 1 } do
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", at(side * 2.5, 4.5, -0.9))
		local elbow = at(side * 0.1, -1.5, 0) * turn(0.55, 0, side * -0.35)
		k.Add(arm, v3(0.58, 1.4, 0.58), at(side * 0.1, -0.6, 0), light, SKIN)
		k.Add(arm, v3(0.92, 0.28, 0.92), at(side * 0.1, -1.3, 0), BRASS, METAL)
		k.Add(arm, v3(0.7, 2, 0.7), elbow * at(0, -0.8, 0), WINE, SKIN)
		k.Add(arm, v3(0.44, 1, 0.95), elbow * at(0, -2.2, -0.14), WINE, SKIN)
	end

	local chain = k.Bone("Chain", at(0, HOOK, 0))
	local links: { Sculpt.Piece } = {}
	k.Add(chain, v3(0.2, 0.2, 4), at(), IRON, METAL)
	table.insert(links, Sculpt.last(k))
	for _ = 1, LINKS do
		k.Add(chain, v3(0.8, 0.26, 1.7), at(), dark(IRON, 0.25), METAL)
		table.insert(links, Sculpt.last(k))
	end
	extras[k.Puppet] = { Chain = links, Mouth = mouth }

	local scale = k.Scale
	table.insert(k.Puppet.Weak, {
		Offset = v3(0, -0.8, 0) * scale,
		Radius = 1.7 * scale,
		Bone = "Bulb",
		Poses = { Pose.Stuck },
	})
	table.insert(k.Puppet.Body, { Bone = "Body", Offset = v3(0, -3.2, 0) * scale, Radius = 3 * scale })
	table.insert(k.Puppet.Body, { Bone = "Bulb", Offset = v3(0, -1.4, 0) * scale, Radius = 1.9 * scale })
	k.Puppet.Height = 11 * scale
end

-- Movimiento -----------------------------------------------------------------------------------------------

-- De dónde cuelga: del centro de la viga (lo pone la isla).
local function beam(view: View): Vector3
	local home = view.Holder:GetAttribute("Home")
	return (if typeof(home) == "Vector3" then home else view.Base.Position) + UP * RULES.Beam
end

local LOOSE = { [Pose.Air] = true, [Pose.Dive] = true, [Pose.Stuck] = true, [Pose.Stun] = true }

local function animate(view: View, t: number, _walk: number, now: number): CFrame
	local state = view.Pose
	local pace = math.clamp(view.Speed / 40, 0, 1.3)
	local body: CFrame = turn(math.sin(now * 1.1) * 0.04, math.sin(now * 0.7) * 0.12, math.sin(now * 1.4) * 0.05)
	local left: CFrame = turn(0.5 + math.sin(now * 1.6) * 0.14, 0, -0.75)
	local right: CFrame = turn(0.5 + math.sin(now * 1.6 + 1.4) * 0.14, 0, 0.75)
	local lids, gape, flare, hang = 0.62, 0, 0.12, 0.6 -- 0 = ojos cerrados
	local whole: CFrame = CFrame.identity

	-- La cadena tira de ella: se inclina hacia donde cuelga
	if not LOOSE[state] then
		local pull = view.Base:VectorToObjectSpace(beam(view) - view.Base.Position).Unit
		local axis = UP:Cross(pull)
		if axis.Magnitude > 0.001 then
			whole = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(pull.Y, -1, 1)))
		end
	end

	if state == Pose.Hidden then
		-- Disimulando: una lámpara no parpadea
		lids = if math.sin(now * 0.9) > 0.94 then 0.3 else 0
		left = turn(0.1, 0, -0.12)
		right = turn(0.1, 0, 0.12)
		body = turn(math.sin(now * 0.8) * 0.03, 0, math.sin(now * 1.1) * 0.03)
	elseif state == Pose.Windup then
		-- Toma aire
		local k = 1 - (1 - math.min(t / 0.5, 1)) ^ 2
		body = turn(0.2 * k, 0, math.sin(now * 40) * 0.012 * k)
		left = turn(1.5 * k, 0, 0.5 * k)
		right = turn(1.5 * k, 0, -0.5 * k)
		lids, gape = 0.62 - 0.4 * k, 0.12 * k
		whole *= at(0, 0.4 * k, 0)
	elseif state == Pose.Gape then
		-- El gorgorito
		local k = math.min(t / 0.12, 1)
		body = turn(-0.16 * k, 0, math.sin(now * 44) * 0.03 * k)
		left = turn(1.1, 0, -1.7 * k + math.sin(now * 40) * 0.05)
		right = turn(1.1, 0, 1.7 * k - math.sin(now * 40) * 0.05)
		lids, gape, flare = 0.2, k * (1 + math.sin(now * 44) * 0.16), 0.35 * k
	elseif state == Pose.Charge then
		-- ¡Allá va! Con los brazos arriba
		left = turn(0.3, 0, -2.7 + math.sin(now * 15) * 0.16)
		right = turn(0.3, 0, 2.7 - math.sin(now * 15) * 0.16)
		lids, gape, flare, hang = 0.95, 0.7, 0.1, 0.2
	elseif state == Pose.Cast then
		-- Dirige la orquesta
		local bar = math.sin(now * 11)
		left = turn(1.7 + bar * 0.5, 0, -0.5 - bar * 0.35)
		right = turn(1.7 - bar * 0.5, 0, 0.5 - bar * 0.35)
		body = turn(-0.06, bar * 0.12, bar * 0.05)
		lids, gape = 0.35, 0.3 + math.abs(bar) * 0.4
	elseif state == Pose.Air then
		-- Agarrada a la cadena
		left = turn(0.2, 0, -2.85)
		right = turn(0.2, 0, 2.85)
		body = turn(0, math.sin(now * 5) * 0.3, math.sin(now * 7) * 0.05)
		lids, hang = 0.4, 1
	elseif state == Pose.Dive then
		local k = math.min(t / 0.3, 1)
		left = turn(0, 0, -2.4 + math.sin(now * 32) * 0.3)
		right = turn(0, 0, 2.4 - math.sin(now * 32) * 0.3)
		lids, gape, flare, hang = 1, 0.9 * k, 0.9 * k, 1
	elseif state == Pose.Stuck or state == Pose.Stun then
		-- Patas arriba: la pantalla de lado, la bombilla a la vista y los brazos buscando a qué agarrarse
		local k = math.min(t / 0.16, 1)
		local rock = math.sin(now * 3.2) * 0.08
		whole = at(0, 2.7 * k, -4.4 * k) * turn(1.36 * k + rock * 0.5, 0, rock)
		body = CFrame.identity
		left = turn(-1.1 + math.sin(now * 12) * 0.5, 0, -1.3)
		right = turn(-1.1 + math.sin(now * 12 + 2) * 0.5, 0, 1.3)
		lids, gape, flare, hang = 1, 0.35 + math.abs(math.sin(now * 8)) * 0.3, 0.2, 0.75
	elseif state == Pose.Spin then
		whole *= turn(0, now * 7, 0)
		left = turn(0, 0, -1.5)
		right = turn(0, 0, 1.5)
		lids, gape, flare, hang = 0.3, 0.6, 0.95, 0.3
	elseif state == Pose.Move then
		body = turn(-0.05 * pace, math.sin(now * 0.7) * 0.12, math.sin(now * 3) * 0.05)
	elseif state == Pose.Laugh then
		body = turn(0.14, 0, math.sin(now * 16) * 0.05)
		left = turn(2, 0, 0.55)
		lids, gape = 0.12, 0.5 + math.sin(now * 16) * 0.3
	end

	pose(view, "Body", body)
	follow(view, "Lids", "Body", at(0, lids, lids * 0.1))
	follow(view, "Lip", "Body", at(0, -0.86 * gape, 0))
	follow(view, "Plume", "Body", turn(math.sin(now * 2.6) * 0.06 - 0.3 * pace, 0, math.sin(now * 3.1) * 0.05))
	follow(view, "Bulb", "Body", turn(math.sin(now * 1.9) * 0.08, 0, math.sin(now * 2.3) * 0.08))
	follow(view, "ArmL", "Body", left)
	follow(view, "ArmR", "Body", right)
	-- Las sartas cuelgan a plomo por mucho que ella se incline (`hang`), y se abren al girar (`flare`)
	local back = (whole.Rotation * body.Rotation):Inverse()
	for index = 1, STRINGS do
		local out = turn(0, (index - 0.5) / STRINGS * TAU, 0)
		local plumb = at():Lerp(out:Inverse() * back * out, hang)
		local sway = turn(flare + math.sin(now * 2.2 + index * 1.7) * 0.09, 0, math.sin(now * 1.8 + index) * 0.09)
		follow(view, "String" .. index, "Body", plumb * sway)
	end

	-- La boca se abre hacia abajo, y la cadena va del gancho a la viga
	local extra = extras[view.Puppet]
	if extra then
		local open = 0.1 + gape * 0.86
		extra.Mouth.Part.Size = v3(0.96, open, 0.14) * view.Scale
		extra.Mouth.Offset = at(v3(0, MOUTH - open / 2 + 0.05 - HOOK, -2.72) * view.Scale)
		local hook = (view.Base * at((whole * at(0, HOOK, 0) * body * at(0, 0.4, 0)).Position * view.Scale)).Position
		local long = math.max((beam(view) - hook).Magnitude, 0.5)
		pin(view, "Chain", CFrame.lookAt(hook, beam(view)))
		for index, piece in extra.Chain do
			if index == 1 then
				piece.Part.Size = v3(piece.Part.Size.X, piece.Part.Size.Y, long)
				piece.Offset = at(0, 0, -long / 2)
			else
				piece.Offset = at(0, 0, -(index - 1.5) / LINKS * long) * turn(0, 0, if index % 2 == 0 then 0 else HALF)
			end
		end
	end
	return whole
end

local beat = 0
local function frame(view: View, dt: number, _now: number)
	beat += dt
	if beat < 0.12 then
		return
	end
	beat = 0
	if view.Pose == Pose.Charge then
		Fx.emit("Spark", view.Base.Position + UP * 4, 1, FLAME)
	elseif view.Pose == Pose.Stuck and math.random() < 0.5 then
		Fx.emit("Spark", view.Center, 2, FLAME)
	end
end

-- Efectos --------------------------------------------------------------------------------------------------

local own: { [string]: (View, ...any) -> () } = {}
local NOTES = { 1, 9 / 8, 5 / 4, 4 / 3, 3 / 2, 5 / 3, 15 / 8, 2 } -- do, re, mi...

local function glass(spot: Vector3, count: number, size: number)
	Fx.bits(spot, count, { Colors = TEARS, Speed = 22, Up = 26, Size = size, Life = 0.8 })
end

-- Canta. Con `length`, además, las ondas que salen hacia `way`.
function own.Sing(view, way: Vector3, length: number, note: number)
	Audio.play("Gorgorito", view.Center, 1.2, ({ 1, 1.12, 1.26, 1.4 })[note] or 1)
	CameraController.shakeFrom(view.Center, 0.4, 130)
	if length <= 0 then
		return
	end
	local from = CFrame.lookAlong(v3(view.Center.X, view.Base.Position.Y + 5, view.Center.Z), way)
	local parts: { Part } = {}
	for index = 1, 12 do
		table.insert(
			parts,
			Fx.take(Block, if index % 2 == 0 then rgb(150, 84, 104) else rgb(176, 128, 120), M.Neon, 0.3)
		)
	end
	local age = 0
	Fx.run(function(dt)
		age += dt
		if age > 0.75 then
			for _, part in parts do
				Fx.give(part)
			end
			return true
		end
		for index, part in parts do
			local wave, slice = (index - 1) // 3, (index - 1) % 3 - 1
			local t = math.clamp(age / 0.42 - wave * 0.16, 0, 1)
			local reach = 4 + (length - 4) * t
			part.Size = v3(reach * 0.62, 0.5, 0.7)
			part.CFrame = from * turn(0, slice * -0.6, 0) * at(0, math.sin(age * 30 + wave) * 0.6, -reach)
			part.Transparency = if t <= 0 or t >= 1 then 1 else 0.25 + 0.6 * t
		end
		return nil
	end)
end

function own.Swing(view)
	Audio.play("Cadena", view.Center, 0.9, 1.3)
	Audio.play("Latigazo", view.Center, 1, 0.55)
	CameraController.shakeFrom(view.Center, 0.3, 120)
end

function own.Hoist(view)
	Audio.play("Cadena", view.Center, 1.3, 0.9)
end

-- Una lágrima que cae cantando su nota.
function own.Note(_view, note: number, spot: Vector3, seconds: number)
	local part = Fx.take(Block, TEARS[note % 3 + 1], M.Glass, 0.05)
	part.Size = Vector3.one * 3
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = age / seconds
		if t >= 1 then
			Fx.give(part)
			glass(spot + UP, 7, 0.8)
			Audio.play("Campana", spot, 0.55, 1.9 * (NOTES[note] or 2))
			Audio.play("Cristal", spot, 0.45, 1.3)
			return true
		end
		part.CFrame = at(spot + UP * (1.5 + 46 * (1 - t * t))) * turn(age * 3, age * 4, 0.78)
		return nil
	end)
end

function own.Crash(view)
	local spot = view.Base.Position
	glass(spot + UP * 2, 18, 1.1)
	Fx.emit("Dust", spot + UP, 16, nil, 2.4)
	Fx.emit("Spark", spot + UP * 3, 14, FLAME)
	Audio.play("Cristal", spot, 1.4, 0.8)
	Audio.play("Derrumbe", spot, 1, 1.1)
	CameraController.shakeFrom(spot, 1.1, 180)
end

-- Tiras de luces que salen del centro y dan vueltas, a la altura de la rodilla.
function own.Carousel(
	view,
	home: Vector3,
	start: number,
	speed: number,
	arms: number,
	reach: number,
	warn: number,
	live: number
)
	local count = 8 -- el cable y siete bombillas
	local parts: { Part } = {}
	for index = 0, arms * count - 1 do
		if index % count == 0 then
			table.insert(parts, Fx.take(Block, WARNING, M.Neon, 0.35))
		else
			table.insert(parts, Fx.take(Block, FLAME, M.Neon, 0))
		end
	end
	Audio.play("Carraca", view.Center, 1.2, 1.2)
	CameraController.shakeFrom(view.Center, 0.3, 120)
	local age, tick = 0, 0
	Fx.run(function(dt)
		age += dt
		if age >= warn + live + 0.2 then
			for _, part in parts do
				Fx.give(part)
			end
			return true
		end
		local long = reach
			* math.clamp(age / (warn * 0.55), 0.05, 1)
			* math.clamp((warn + live + 0.2 - age) / 0.2, 0.02, 1)
		local angle = start + speed * math.clamp(age - warn, 0, live)
		local lit = age >= warn
		for index, part in parts do
			local arm, slot = (index - 1) // count, (index - 1) % count
			local side = angle + arm / arms * TAU
			local way = v3(math.cos(side), 0, math.sin(side))
			local base = CFrame.lookAlong(home + UP * 1.4, way)
			if slot == 0 then
				part.Size = v3(0.35, 0.35, math.max(long - 4, 0.1))
				part.CFrame = base * at(0, 0, -(long + 4) / 2)
				part.Transparency = if lit then 0 else 0.35 + 0.3 * math.sin(age * 24)
			else
				local size = if lit then 1.3 else 0.9
				part.Size = Vector3.one * size
				part.CFrame = base * at(0, 0.2, -math.max(long * slot / (count - 1), 4)) * turn(0.6, age * 3, 0.78)
			end
		end
		tick += dt
		if lit and tick > 0.5 then
			tick = 0
			Audio.play("Zumbido", home, 0.5, 1.5)
		end
		return nil
	end)
end

return {
	{
		Species = "diva",
		Face = { At = Vector3.new(0, 6.4, -2), Size = 6.4 },
		Behavior = "Diva",
		Voice = "Diva",
		Pitch = 1,
		Exposed = "Smash the bulb!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
