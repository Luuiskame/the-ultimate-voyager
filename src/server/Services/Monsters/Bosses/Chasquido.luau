--!strict
-- Maestro Chasquido (octava isla): un camarón pistola que dirige la orquesta. Todo va a compás: se avisa en los primeros
-- tiempos y se golpea justo en el que toca, así que la música ayuda a esquivar. Su tablado tiene 5 por 5 losas:
--   ajedrez    las negras, las blancas, las negras...
--   barrido    una fila detrás de otra
--   memoria    enseña un camino de losas y luego golpea todas menos la que toca, en el mismo orden
--   chasquido  un disparo en línea recta en el último tiempo
--   solo       salta a tu losa, y golpea también las de los lados
-- Con el último tramo toca dos piezas a la vez. Cada tres, saluda al público: es el momento de darle.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)

type Fight = Fight.Fight
-- Una pieza: cuántos tiempos dura y qué hace a partir de esa hora, con cada tiempo de `step` segundos.
type Piece = { Beats: (Fight) -> number, Beat: string, Play: (Fight, number, number) -> () }

local UP = Vector3.yAxis
local RULES = BossConfig.chasquido
local COUNT, SIZE = RULES.Tiles.Count, RULES.Tiles.Size
local MIDDLE = (COUNT - 1) / 2
local FULL = 2 ^ (COUNT * COUNT) - 1
-- Con un pie en una losa buena, te libras.
local LEANS = { Vector3.new(1.4, 0, 0), Vector3.new(-1.4, 0, 0), Vector3.new(0, 0, 1.4), Vector3.new(0, 0, -1.4) }

local function clockNow(): number
	return Workspace:GetServerTimeNow()
end

-- Losas ---------------------------------------------------------------------------------------------------

local function bit(column: number, row: number): number
	return bit32.lshift(1, row * COUNT + column)
end

local function centerOf(b: Fight, column: number, row: number): Vector3
	return b.Home + Vector3.new((column - MIDDLE) * SIZE, 0, (row - MIDDLE) * SIZE)
end

local function tileOf(b: Fight, position: Vector3): (number, number)
	local offset = (position - b.Home) / SIZE
	return math.clamp(math.round(offset.X + MIDDLE), 0, COUNT - 1),
		math.clamp(math.round(offset.Z + MIDDLE), 0, COUNT - 1)
end

-- Marca unas losas y las golpea a esa hora exacta. `shown` = cómo se avisa (client/View/BossFx).
local function tiles(b: Fight, mask: number, clock: number, shown: string?)
	b:event("Tiles", b.Home, SIZE, COUNT, mask, clock, shown)
	b:also(function()
		b:waitClock(clock)
		local edge = SIZE * COUNT / 2 + 1
		for _, target in b.Targets do
			local offset = target.Position - UP * 3 - b.Home
			if
				math.abs(offset.X) > edge
				or math.abs(offset.Z) > edge
				or offset.Y < -4
				or offset.Y > RULES.Tile.Tall
			then
				continue
			end
			local caught = true
			for _, lean in LEANS do
				local column, row = tileOf(b, target.Position + lean)
				caught = caught and bit32.btest(mask, bit(column, row))
			end
			if caught then
				b:hurt(target, RULES.Tile, target.Position - UP * 4, Vector3.zero)
			end
		end
		-- A los suyos también los manda por los aires: quien sigue el compás se los quita de encima
		for _, minion in b:gang() do
			if bit32.btest(mask, bit(tileOf(b, minion.Position))) then
				b:toss(minion, 48)
			end
		end
	end)
end

local function watchCrowd(b: Fight)
	local target = b:closest()
	if target then
		b:face(target.Position, 5)
	end
end

-- Piezas --------------------------------------------------------------------------------------------------

local pieces: { [string]: Piece } = {}

pieces.Chess = {
	Beat = "Groove",
	Beats = function(b: Fight)
		return math.ceil(3 + (RULES.Chess.Hits[b.Chapter] - 1) * RULES.Chess.Every[b.Chapter]) + 1
	end,
	Play = function(b: Fight, clock: number, step: number)
		local every = RULES.Chess.Every[b.Chapter]
		local color = math.random(0, 1)
		for index = 1, RULES.Chess.Hits[b.Chapter] do
			local at = clock + (3 + (index - 1) * every) * step
			b:waitClock(at - (if index == 1 then 3 else every) * step)
			local mask = 0
			for row = 0, COUNT - 1 do
				for column = 0, COUNT - 1 do
					if (row + column + index) % 2 == color then
						mask += bit(column, row)
					end
				end
			end
			tiles(b, mask, at)
		end
	end,
}

pieces.Sweep = {
	Beat = "Groove",
	Beats = function(b: Fight)
		return math.ceil(RULES.Sweep.Passes[b.Chapter] * COUNT * RULES.Sweep.Every[b.Chapter] + 2)
	end,
	Play = function(b: Fight, clock: number, step: number)
		local every = RULES.Sweep.Every[b.Chapter]
		local columns = math.random() < 0.5
		local number = 0
		for pass = 1, RULES.Sweep.Passes[b.Chapter] do
			local backwards = math.random() < 0.5
			-- A partir del segundo tramo, una de cada dos se cierra desde los lados
			local closing = b.Chapter > 1 and pass % 2 == 0
			for index = 0, COUNT - 1 do
				local at = clock + (2 + number * every) * step
				number += 1
				b:waitClock(at - 2 * step)
				local lanes = { if backwards then COUNT - 1 - index else index }
				if closing then
					lanes = if index <= MIDDLE then { index, COUNT - 1 - index } else {}
				end
				local mask = 0
				for lane = 0, COUNT - 1 do
					if table.find(lanes, lane) then
						for other = 0, COUNT - 1 do
							mask += if columns then bit(lane, other) else bit(other, lane)
						end
					end
				end
				if mask > 0 then
					tiles(b, mask, at)
				end
			end
			columns = not columns
		end
	end,
}

pieces.Memory = {
	Beat = "Count",
	Beats = function(b: Fight)
		return RULES.Memory.Count[b.Chapter] * (1 + RULES.Memory.Every[b.Chapter]) + 1
	end,
	Play = function(b: Fight, clock: number, step: number)
		local rules = RULES.Memory
		local count, every = rules.Count[b.Chapter], rules.Every[b.Chapter]
		b.Still = "Aside" -- ya hay bastante con acordarse
		b:say("Memoria")
		b:tip("¡Recuerda el orden!")
		local column, row = math.random(1, COUNT - 2), math.random(1, COUNT - 2)
		local path: { number } = {}
		for index = 1, count do
			if index > 1 then
				-- Cada una, a un paso o dos de la anterior: siempre da tiempo a llegar
				local nextColumn, nextRow
				repeat
					nextColumn = math.clamp(column + math.random(-2, 2), 0, COUNT - 1)
					nextRow = math.clamp(row + math.random(-2, 2), 0, COUNT - 1)
					local far = math.abs(nextColumn - column) + math.abs(nextRow - row)
				until far >= 1 and far <= 3
				column = nextColumn
				row = nextRow
			end
			path[index] = bit(column, row)
			b:waitClock(clock + (index - 1) * step)
			b:event("Tiles", b.Home, SIZE, COUNT, path[index], clock + index * step, "Safe")
			b:own("Note", index, centerOf(b, column, row))
		end
		for index = 1, count do
			local at = clock + (count + index * every) * step
			b:waitClock(at - every * step)
			-- La primera vez que toca esta pieza, enseña también la primera losa buena
			local taught = b.Data.Taught or index > 1
			b.Data.Taught = b.Data.Taught or index == count
			tiles(b, FULL - path[index], at, if taught then "Blind" else nil)
		end
		b:waitClock(clock + count * (1 + every) * step, function() -- hasta que golpee la última
			watchCrowd(b)
		end)
		b.Still = nil
	end,
}

pieces.Snap = {
	Beat = "Count",
	Beats = function(b: Fight)
		return 4 + (RULES.Snap.Shots[b.Chapter] - 1) * 2
	end,
	Play = function(b: Fight, clock: number, step: number)
		local m = b.Boss
		local rules = RULES.Snap
		b:say("Chasquido")
		for index = 1, rules.Shots[b.Chapter] do
			local at = clock + (3 + (index - 1) * 2) * step
			local victim = b:pick()
			b:pose(Pose.Aim)
			b:waitClock(at - rules.Lock * step, function()
				local now = b:fresh(victim)
				if now then
					b:face(now.Position, 14)
				end
			end)
			local now = b:fresh(victim)
			if not now then
				return
			end
			local from = m.Position
			local way = b:toward(b:ahead(now, 0.3))
			b:line(from, way, rules.Length, rules.Width, math.max(at - clockNow(), 0.1), rules.Blow, function()
				b:own("Snap", from, way, rules.Length)
			end)
			b:waitClock(at, function()
				b:face(m.Position + way, 18)
			end)
			b:pose(Pose.Attack)
		end
	end,
}

pieces.Solo = {
	Beat = "Groove",
	Beats = function(b: Fight)
		return RULES.Solo.Jumps[b.Chapter] * 2 + 1
	end,
	Play = function(b: Fight, clock: number, step: number)
		b:say("Solo")
		for index = 1, RULES.Solo.Jumps[b.Chapter] do
			local at = clock + index * 2 * step
			b:waitClock(at - 2 * step)
			local victim = b:pick()
			if not victim then
				return
			end
			local column, row = tileOf(b, b:ahead(victim, step))
			local mask = bit(column, row)
			for _, side in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local c, r = column + side[1], row + side[2]
				if c >= 0 and c < COUNT and r >= 0 and r < COUNT then
					mask += bit(c, r)
				end
			end
			tiles(b, mask, at)
			local goal = centerOf(b, column, row)
			b:pose(Pose.Windup)
			b:waitClock(at - step, function()
				b:face(goal, 14)
			end)
			b:pose(Pose.Air)
			b:leap(goal, math.max(at - clockNow(), 0.1), 22)
			b:pose(Pose.Attack)
		end
	end,
}

-- El concierto ----------------------------------------------------------------------------------------------

-- Toca una o varias piezas a la vez, empezando justo donde acabó el compás anterior.
local function perform(b: Fight, names: { string })
	local step = 60 / RULES.Tempo[b.Chapter]
	local beats = 0
	for _, name in names do
		beats = math.max(beats, pieces[name].Beats(b))
	end
	-- Empieza donde acabó el compás anterior, para que la música no se corte
	local clock: number = math.max((b.Data.Clock or 0) :: number, clockNow() + 0.35)
	local ends = clock + beats * step
	b.Data.Clock = ends
	b:own("Bar", clock, step, beats, pieces[names[1]].Beat, b.Chapter)
	for index = 2, #names do
		b:also(function()
			pieces[names[index]].Play(b, clock, step)
		end)
	end
	pieces[names[1]].Play(b, clock, step)
	b:waitClock(ends - 0.3, function()
		watchCrowd(b)
	end)
end

-- Da un salto hasta otra losa y se pone a dirigir.
local function takeStage(b: Fight)
	local victim = b:closest()
	local here, there = tileOf(b, b.Boss.Position)
	local column: number, row: number = here, there
	for _ = 1, 8 do
		column = math.random(0, COUNT - 1)
		row = math.random(0, COUNT - 1)
		local spot = centerOf(b, column, row)
		local clear = not victim or (victim.Position - spot).Magnitude > SIZE * 1.2
		if clear and (column ~= here or row ~= there) then
			break
		end
	end
	b:pose(Pose.Air)
	b:leap(centerOf(b, column, row), 0.45, 14)
	b:pose(Pose.Cast)
end

local function bow(b: Fight)
	b:say("Gracias")
	b:own("Applause")
	b:expose(RULES.Bow, Pose.Bow)
	b.Data.Clock = 0
end

-- A quien se baja del tablado para librarse de las losas, el público le tira tomates.
local function heckle(b: Fight)
	local rules = RULES.Tomatoes
	local edge = SIZE * COUNT / 2 + 1
	b:also(function()
		while true do
			b:wait(rules.Every)
			for _, target in b.Present do
				local offset = target.Position - b.Home
				if math.max(math.abs(offset.X), math.abs(offset.Z)) > edge then
					local at = target.Position - UP * 3 + Vector3.new(target.Velocity.X, 0, target.Velocity.Z) * 0.4
					local ground = b.Core.groundAt(at.X, at.Y, at.Z, 14, 30)
					if ground then
						local seat = b.Home + (offset * Vector3.new(1, 0, 1)).Unit * 88 + UP * 18
						b:lob(seat, Vector3.new(at.X, ground, at.Z), rules.Flight, rules.Radius, rules.Blow, "Tomato")
					end
				end
			end
		end
	end)
end

local function concert(b: Fight)
	for _ = 1, 3 do
		local name = b:draw(RULES.Program[b.Chapter])
		if name ~= "Solo" then
			takeStage(b)
		end
		-- "Chess+Snap" = las dos a la vez
		perform(b, string.split(name, "+"))
	end
	bow(b)
end

return {
	Chapters = {
		{ Until = 0.66, Enter = heckle, Play = concert },
		{
			Until = 0.33,
			Enter = function(b: Fight)
				b.Data.Clock = 0 -- el compás que estaba tocando ya no cuenta: el siguiente empieza en cuanto pueda
				heckle(b)
				b:pose(Pose.Roar)
				b:say("Rapido")
				b:watch(nil, 1.2, 6)
			end,
			Play = concert,
		},
		{
			Until = 0,
			Enter = function(b: Fight)
				b.Data.Clock = 0
				heckle(b)
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:say("Forte")
				b:tip("¡Dos piezas a la vez!")
				b:watch(nil, 1.4, 6)
			end,
			Play = concert,
		},
	},
	Intro = function(b: Fight)
		b:pose(Pose.Cast)
		b:say("Hola")
		b:watch(nil, 1.3, 5)
		b:own("Tap") -- golpecitos con la batuta
		b:watch(nil, 1, 6)
	end,
} :: Fight.Plan
