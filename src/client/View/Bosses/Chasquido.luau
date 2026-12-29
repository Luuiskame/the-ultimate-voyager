--!strict
-- Maestro Chasquido: un camarón pistola de pie, con frac, pajarita y peluca blanca. En una mano, la batuta; la otra es una
-- pinza enorme con un martillo que se amartilla y chasquea. La música la toca este archivo, a la hora que dice el servidor:
-- así cada golpe cae justo en su tiempo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Parent.Controllers.CameraController)
local BossFx = require(script.Parent.Parent.BossFx)
local Fx = require(script.Parent.Parent.Fx)
local Sculpt = require(script.Parent.Parent.Sculpt)

type View = Sculpt.View
type Kit = Sculpt.Kit

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local TAU = math.pi * 2
local dark, octagon, eyes = Sculpt.dark, Sculpt.octagon, Sculpt.eyes
local pose, follow = Sculpt.pose, Sculpt.follow
local ROCK, STONE, CLOTH, FUR = Sculpt.ROCK, Sculpt.STONE, Sculpt.CLOTH, Sculpt.FUR
local IVORY = Sculpt.IVORY

local COAT, SHIRT, WIG = rgb(38, 38, 48), rgb(214, 208, 194), rgb(206, 202, 194)
local BOW = rgb(150, 50, 50)

local function build(k: Kit, variant: MonsterConfig.Variant)
	local shell, gold = variant.Body, variant.Accent
	local shade, belly = dark(shell, 0.3), rgb(206, 158, 130)

	-- El tronco, de frac
	local body = k.Bone("Body", at(0, 2.2, 0.2))
	octagon(k, body, v3(2.7, 3.2, 2.1), at(0, 1.4, 0), COAT, FUR)
	k.Add(body, v3(1.4, 2.7, 0.3), at(0, 1.5, -1.1), SHIRT, CLOTH)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.5, 2, 0.26), at(side * 0.72, 1.9, -1.24) * turn(0, 0, side * 0.2), dark(COAT, 0.4), CLOTH)
		k.Add(body, v3(0.7, 0.5, 0.3), at(side * 0.38, 2.75, -1.32) * turn(0, 0, side * 0.3), BOW, CLOTH)
		k.Add(body, v3(1.1, 2.3, 0.35), at(side * 0.66, -0.5, 1.1) * turn(0.32, 0, side * 0.1), COAT, CLOTH)
		for index = 0, 1 do
			k.Add(
				body,
				v3(0.34, 1.7, 0.34),
				at(side * (0.75 + index * 0.35), -1.2, -0.7 + index * 0.8) * turn(0.1, 0, side * 0.28),
				shell,
				STONE
			)
		end
	end
	for index = 0, 1 do
		k.Add(body, v3(0.26, 0.26, 0.2), at(0, 1.9 - index * 0.75, -1.3), gold)
	end

	-- La cola, que se dobla hasta apoyarse en el suelo
	local tail = k.Bone("Tail", at(0, 1.9, 1))
	k.Add(tail, v3(2.1, 1.7, 1.3), at(0, -0.1, 0.5) * turn(0.35, 0, 0), shell, ROCK)
	k.Add(tail, v3(1.8, 1.4, 1.2), at(0, -0.6, 1.5) * turn(0.5, 0, 0), dark(shell, 0.1), ROCK)
	k.Add(tail, v3(1.5, 1.1, 1.1), at(0, -1.1, 2.4) * turn(0.3, 0, 0), shell, ROCK)
	for side = -1, 1 do
		k.Add(tail, v3(1, 0.26, 1.7), at(side * 0.75, -1.55, 3.6) * turn(0, side * 0.5, 0), shade, STONE)
	end

	-- La cabeza: pico, ojos con mucho ceño y peluca de rizos
	local head = k.Bone("Head", at(0, 5.1, -0.1))
	octagon(k, head, v3(2.3, 1.9, 2.5), at(0, 0.6, -0.3), shell, ROCK)
	k.Add(head, v3(1.2, 0.7, 0.9), at(0, -0.1, -1.6), belly, Sculpt.SKIN)
	k.Add(head, v3(0.5, 0.6, 2), at(0, 1.25, -2.1) * turn(-0.12, 0, 0), shade, Sculpt.ROCK_WEDGE)
	eyes(k, head, v3(0, 1.2, -1.5), 0.78, 0.95, WIG)
	octagon(k, head, v3(2.7, 1.1, 2.4), at(0, 1.85, 0.25), WIG, FUR)
	for _, side in { -1, 1 } do
		for index = 0, 2 do
			k.Add(
				head,
				v3(0.8, 0.72, 0.95),
				at(side * 1.5, 1.35 - index * 0.68, 0.3 + index * 0.12) * turn(0, 0, side * 0.2),
				if index % 2 == 0 then WIG else dark(WIG, 0.12),
				CLOTH
			)
		end
		k.Add(head, v3(0.13, 0.13, 4.6), at(side * 0.9, 2.9, 1.2) * turn(-0.5, side * -0.3, 0), shade)
	end
	k.Add(head, v3(0.7, 1.8, 0.6), at(0, 0.5, 1.7) * turn(0.2, 0, 0), WIG, CLOTH)
	k.Add(head, v3(1, 0.4, 0.4), at(0, 1.25, 1.75), BOW, CLOTH)

	-- La pinza de chasquear. El martillo va aparte: se abre y golpea.
	local claw = k.Bone("ClawL", at(-1.5, 4.2, -0.2))
	k.Add(claw, v3(0.9, 0.9, 1.9), at(-0.45, -0.2, -0.7) * turn(0, 0.35, 0), COAT, CLOTH)
	k.Add(claw, v3(1.2, 1.2, 0.4), at(-0.85, -0.2, -1.7) * turn(0, 0.35, 0), SHIRT, CLOTH)
	octagon(k, claw, v3(2.3, 2.5, 3), at(-1.1, 0, -3.4), shell, ROCK, true)
	k.Add(claw, v3(1.6, 1.1, 2.4), at(-1.1, -0.7, -5.7), shade, ROCK)
	k.Add(claw, v3(1.3, 0.9, 1), at(-1.1, -0.6, -7.2), shade, Sculpt.ROCK_WEDGE)
	local hammer = k.Bone("Hammer", at(-2.6, 5, -4.7))
	k.Add(hammer, v3(1.4, 1, 2.5), at(0, 0.2, -1.1), shell, ROCK)
	k.Add(hammer, v3(1, 0.8, 0.9), at(0, -0.45, -1.7), belly, STONE)
	k.Add(hammer, v3(1.2, 0.9, 1), at(0, 0.2, -2.8), shade, Sculpt.ROCK_WEDGE)

	-- La batuta
	local hand = k.Bone("ClawR", at(1.5, 4.2, -0.2))
	k.Add(hand, v3(0.8, 0.8, 1.8), at(0.35, -0.1, -0.7) * turn(0, -0.3, 0), COAT, CLOTH)
	k.Add(hand, v3(1, 1, 0.4), at(0.6, -0.1, -1.6) * turn(0, -0.3, 0), SHIRT, CLOTH)
	k.Add(hand, v3(0.9, 0.8, 1.2), at(0.8, -0.05, -2.3), shell, ROCK)
	for _, side in { -1, 1 } do
		k.Add(hand, v3(0.3, 0.4, 0.9), at(0.8 + side * 0.3, 0.05, -3.2), shade, STONE)
	end
	k.Add(hand, v3(0.18, 0.18, 3.6), at(0.8, 0.6, -4.4) * turn(0.32, 0, 0), IVORY, Sculpt.WOOD)
	k.Add(hand, v3(0.36, 0.36, 0.6), at(0.8, 0.05, -2.95) * turn(0.32, 0, 0), gold)

	table.insert(k.Puppet.Weak, {
		Offset = v3(0, 3.4, -1) * k.Scale,
		Radius = 2.4 * k.Scale,
		Poses = { Pose.Bow, Pose.Rest },
	})
	k.Puppet.Height = 9 * k.Scale
end

-- El compás -----------------------------------------------------------------------------------------------

type Tempo = { Clock: number, Step: number }
local tempos: { [number]: Tempo } = {}

-- Por qué parte del tiempo va (0 a 1) y cuál es.
local function beatOf(view: View): (number, number)
	local tempo = tempos[view.Id]
	local beats = if tempo then (Workspace:GetServerTimeNow() - tempo.Clock) / tempo.Step else os.clock() * 1.7
	return beats % 1, math.floor(beats)
end

local function animate(view: View, t: number, walk: number, now: number): CFrame
	local state = view.Pose
	local phase, beat = beatOf(view)
	local hit = (1 - phase) ^ 3 -- fuerte al empezar cada tiempo
	local swing = if beat % 2 == 0 then 1 else -1

	local claw: CFrame = turn(-0.35 + math.sin(now * 2) * 0.05, 0.25, 0)
	local hammer: CFrame = turn(0.12 + math.sin(now * 3) * 0.04, 0, 0)
	-- Dirige de verdad: abajo, a un lado, al otro y arriba
	local way = beat % 4
	local side = if way == 1 then 0.6 elseif way == 2 then -0.6 else 0
	local hand: CFrame = at(0, 0.5 - hit * 0.7, 0) * turn(0.75 - hit * 1.05, side * (1 - phase), 0)
	local head: CFrame = turn(-hit * 0.14, math.sin(now * 1.3) * 0.18, swing * 0.07 * (1 - phase))
	local whole: CFrame = at(0, hit * -0.14, 0) * turn(0, 0, swing * 0.035 * (1 - phase))
	pose(view, "Body", CFrame.identity)
	pose(view, "Tail", turn(0, math.sin(now * 2.2) * 0.14, 0))

	if state == Pose.Hidden then
		-- Se ha quedado dormido encima de la partitura
		local breath = math.sin(now * 1.6) * 0.03
		claw = turn(-0.95, 0.3, 0)
		hammer = turn(0.05, 0, 0)
		hand = turn(-1.1 + breath, 0, 0)
		head = at(0, -0.35, -0.5) * turn(-0.65 + breath * 2, 0, 0.12)
		whole = at(0, -0.1 + breath, 0) * turn(-0.08, 0, 0)
	elseif state == Pose.Windup then
		local k = math.min(t / 0.2, 1)
		claw = turn(0.8 * k, 0.3, 0)
		hand = turn(0.9 * k, -0.4 * k, 0)
		whole = at(0, -0.75 * k, 0.3 * k) * turn(0.1 * k, 0, math.sin(now * 60) * 0.01)
	elseif state == Pose.Air then
		claw = turn(0.4, 0.8, 0)
		hand = turn(1.3, -0.7, 0)
		whole = turn(0, t * 15, 0)
	elseif state == Pose.Aim then
		-- Amartilla y apunta: la pinza tiembla cada vez más
		local k = math.min(t / 0.35, 1)
		local shake = math.min(t, 1.2) * 0.02
		claw = at(0, 0.2, 0.7 * k) * turn(0.02 + math.sin(now * 70) * shake, -0.12 * k, 0)
		hammer = turn(1.15 * k, 0, 0)
		hand = at(0, 0.6 * k, 0.6 * k) * turn(1.7 * k, -0.7 * k, 0)
		head = turn(-0.05, 0.2 * k, 0.1 * k)
		whole = at(0, -0.3 * k, 0.2 * k) * turn(0, -0.16 * k, 0)
	elseif state == Pose.Attack then
		local k = 1 - math.min(t / 0.4, 1)
		claw = at(0, 0.8 * k, 1.9 * k) * turn(0.75 * k, 0, 0)
		hammer = CFrame.identity
		whole = at(0, 0, 0.9 * k) * turn(0.16 * k, 0, 0)
	elseif state == Pose.Roar then
		local k = math.min(t / 0.25, 1)
		claw = at(0, 0.8 * k, 0) * turn(1.5 * k + math.sin(now * 26) * 0.1, 0.4 * k, 0)
		hammer = turn(0.5 + math.sin(now * 30) * 0.5, 0, 0)
		hand = at(0, 0.8 * k, 0) * turn(1.7 * k + math.sin(now * 30) * 0.2, -0.4 * k, 0)
		head = turn(0.3 * k, 0, math.sin(now * 24) * 0.08)
		whole = at(0, 0.4 * k, 0) * turn(0.1 * k, 0, 0)
	elseif state == Pose.Bow or state == Pose.Rest then
		-- La reverencia: baja, se queda y mira de reojo si aplauden
		local k = 1 - (1 - math.min(t / 0.45, 1)) ^ 3
		claw = at(0, -0.3 * k, 0.3) * turn(-0.5 * k, 1.1 * k, 0)
		hammer = turn(0.05, 0, 0)
		hand = at(-0.6 * k, 0, 0.2) * turn(-0.3 * k, 1.2 * k, 0)
		head = turn(-0.3 * k + (if t % 1.6 > 1.15 then 0.4 else 0), math.sin(now * 2) * 0.1, 0)
		pose(view, "Tail", turn(0.6 * k, 0, 0))
		whole = at(0, -0.5 * k, 0.7 * k) * turn(-0.62 * k + math.sin(now * 2.4) * 0.03, 0, 0)
	elseif state == Pose.Move then
		whole = at(0, math.abs(math.sin(walk)) * 0.3, 0) * turn(-0.08, 0, math.sin(walk) * 0.06)
	end
	pose(view, "ClawL", claw)
	follow(view, "Hammer", "ClawL", hammer)
	pose(view, "ClawR", hand)
	pose(view, "Head", head)
	return whole
end

local lastBeat = 0
local function frame(view: View, _dt: number, now: number)
	local _, beat = beatOf(view)
	if beat ~= lastBeat then
		lastBeat = beat
		if view.Pose == Pose.Cast then
			Fx.emit("Spark", Sculpt.point(view, v3(2.3, 5.4, -6)), 3, rgb(204, 160, 72))
		end
	end
	if view.Pose == Pose.Bow and math.random() < 0.05 then
		Fx.emit("Star", Sculpt.point(view, v3(0, 6, -3)), 1)
	elseif view.Pose == Pose.Aim and now % 0.1 < 0.02 then
		Fx.emit("Foam", Sculpt.point(view, v3(-2.6, 4.6, -7)), 1, nil, 0.5)
	end
end

-- La orquesta ---------------------------------------------------------------------------------------------

-- "En la gruta del rey de la montaña", de Grieg: la pieza que nunca deja de acelerar. En semitonos y a dos notas por
-- tiempo; false = silencio.
local SONG: { number | false } = {
	0,
	2,
	3,
	5,
	7,
	3,
	7,
	false,
	6,
	2,
	6,
	false,
	5,
	1,
	5,
	false,
	0,
	2,
	3,
	5,
	7,
	3,
	7,
	12,
	10,
	7,
	3,
	7,
	10,
	false,
	false,
	false,
}
local SHIFTS = { 0, 0, 7, 7 } -- se repite dos veces, y otras dos una quinta más arriba
local LEARN = { 0, 3, 7, 12, 15 } -- las notas de la pieza de memoria
local note, songEnds = 0, 0

local function sing(semitones: number, volume: number)
	Audio.play("Nota", nil, volume, 2 ^ (semitones / 12))
end

-- Lo que suena en cada medio tiempo.
local function playNote(index: number, kind: string, chapter: number)
	local beat, on = index // 2, index % 2 == 0
	local song = SONG[note % #SONG + 1]
	local shift = SHIFTS[(note // #SONG) % #SHIFTS + 1]
	note += 1
	local counting = kind == "Count"
	if song then
		sing(song + shift - 12, if counting then 0.4 else 0.75)
		if chapter >= 3 then
			sing(song + shift, 0.45)
		end
	end
	if counting then
		if on then
			Audio.play("Tac", nil, 1, if beat % 4 == 3 then 1.25 else 1)
		end
		return
	end
	if on and beat % 2 == 0 then
		Audio.play("Bombo", nil, 1)
	elseif on then
		Audio.play("Caja", nil, 0.8)
	elseif chapter >= 2 then
		Audio.play("Tac", nil, 0.35, 1.7)
	end
	if on and beat % 8 == 0 and chapter >= 2 then
		Audio.play("Platillo", nil, 0.5, 1.1)
	end
end

local own: { [string]: (View, ...any) -> () } = {}

-- Un compás entero: a qué hora empieza, lo que dura cada tiempo y cuántos son.
function own.Bar(view, clock: number, step: number, beats: number, kind: string, chapter: number)
	if clock - songEnds > 0.3 then
		note = 0 -- después de saludar, desde el principio
	end
	songEnds = clock + beats * step
	tempos[view.Id] = { Clock = clock, Step = step }
	local index = 0
	Fx.run(function()
		local now = Workspace:GetServerTimeNow()
		while index < beats * 2 do
			local when = clock + index * step / 2
			local newest = tempos[view.Id]
			if newest and newest.Clock > clock and when > newest.Clock - 0.01 then
				return true -- cambió de tramo a medio compás: manda el nuevo
			end
			if now < when - 0.008 then
				return if view.Holder.Parent then nil else true
			end
			local camera = Workspace.CurrentCamera
			if now - when < 0.12 and (camera.CFrame.Position - view.Center).Magnitude < 170 then
				playNote(index, kind, chapter)
			end
			index += 1
		end
		return true
	end)
end

-- "Silencio, por favor": tres toquecitos en el atril.
function own.Tap(view)
	for index = 0, 2 do
		task.delay(index * 0.24, function()
			local spot = Sculpt.point(view, v3(2.3, 5, -6))
			Audio.play("Tac", view.Center, 1.6)
			Fx.emit("Spark", spot, 4, rgb(204, 160, 72))
		end)
	end
end

-- Losa que hay que recordar, con su número.
function own.Note(_view, index: number, spot: Vector3)
	sing(LEARN[index] or 12, 1.3)
	BossFx.write(spot + UP * 4, tostring(index), "Note", 74, 1.1)
end

-- El chasquido de un camarón pistola revienta el agua: aquí, el aire.
function own.Snap(view, from: Vector3, way: Vector3, length: number)
	local muzzle = from + way * 7 + UP * 6
	Fx.beam(muzzle, muzzle + way * length, rgb(206, 228, 236), 3.2, 0.22)
	Fx.flash(CFrame.lookAlong(muzzle, way), 4, rgb(206, 228, 236))
	for index = 1, 7 do
		local spot = from + UP * 4 + way * (length * index / 7.5)
		task.delay(index * 0.018, function()
			Fx.sphere(spot, 1, 7, rgb(190, 220, 232), 0.3, 0.45)
			Fx.emit("Foam", spot, 3, nil, 1.8)
		end)
	end
	Audio.play("Chasquido", from, 1.2, 0.85)
	Audio.play("Trabuco", from, 0.5, 1.3)
	CameraController.shakeFrom(from, 0.5, 150)
	view.TiltSpeed += Vector2.new(0, 4)
end

-- El público se pone en pie: palmas y flores.
function own.Applause(view)
	Audio.play("Aplausos", view.Center, 1)
	for index = 1, 5 do
		task.delay(index * 0.35, function()
			local angle = math.random() * TAU
			local spot = view.Center + v3(math.cos(angle) * 12, 12, math.sin(angle) * 12)
			Fx.bits(spot, 4, {
				Colors = { BOW, rgb(206, 178, 92), rgb(94, 128, 74) },
				Speed = 9,
				Up = 6,
				Size = 0.8,
				Life = 1.6,
				Gravity = 46,
				Floor = view.Base.Position.Y,
			})
		end)
	end
end

return {
	{
		Species = "chasquido",
		Face = { At = Vector3.new(0, 5.3, -0.4), Size = 5 },
		Behavior = "Maestro",
		Voice = "Cangrejo",
		Pitch = 0.7,
		Exposed = "Applaud… with bullets!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
