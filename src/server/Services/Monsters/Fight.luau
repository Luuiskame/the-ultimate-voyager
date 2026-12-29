--!strict
-- El guion de un jefe. En vez de un montón de estados sueltos, su pelea se escribe de corrido ("corre, salta, descansa") y
-- aquí está todo lo que puede hacer: esperar, moverse, marcar zonas y golpearlas, lanzar cosas, hablar y cansarse.
--
-- Cada jefe es un módulo de Bosses (ver Plan, más abajo). Su vida se reparte en Chapters: cada uno repite su guion (Play)
-- hasta que la vida baja de Until. Al llegar ahí el golpe se para en seco (no se puede saltar ninguno), se borra lo que
-- hubiera en marcha y empieza el siguiente.
--
-- Hay dos clases de órdenes. `wait` y todo lo que la usa (run, leap, slide, expose...) esperan: solo valen dentro del guion. Lo
-- que marca una zona (circle, line, ring, wave, lob...) no espera: avisa, sigue por su cuenta y golpea a su hora.
--
-- Los secuaces no van en ningún guion: si el jefe tiene Minions (BossConfig), acuden ellos solos (reinforce, más abajo). A un
-- guion solo le toca decir cuándo tienen que dejar en paz a la gente (Still).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Health = require(script.Parent.Parent.Health)
local Moves = require(script.Parent.Moves)
local Ring = require(script.Parent.Ring)
local Types = require(script.Parent.Types)

type Monster = Types.Monster
type Target = Types.Target

local UP = Vector3.yAxis
local TAU = math.pi * 2
local flat, unit = Moves.flat, Moves.unit

local ROPES = 15 -- a esta distancia del borde, un empujón hacia fuera se vuelve hacia dentro

-- De los secuaces
local DIG = 1.1 -- segundos que se remueve la tierra antes de que asome uno
local CLEAR = 24 -- salen, como poco, a esta distancia de todo el mundo (a la mitad, si no hay otro sitio)
local NOTICE = 0.65 -- lo que avisan antes de pegar, aunque su especie avise menos
local SPARE = 6 -- bichos que se dejan libres (de MaxAlive) para los trucos de su jefe

local Fight = {}
Fight.__index = Fight

-- Un golpe. Damage multiplica el del jefe (el de su especie por el de su nivel).
export type Blow = {
	Damage: number,
	Push: number?, -- empujón hacia fuera
	Lift: number?, -- y hacia arriba
	Burn: boolean?,
	Tall: number?, -- a cuánta altura de los pies del jefe llega. Con 4 se esquiva de un salto
	Kind: string?,
}

-- Un secuaz que está a punto de salir.
type Arrival = { Species: string, At: Vector3, When: number }

type Fields = {
	Boss: Monster,
	Core: Types.Core,
	Plan: Plan,
	Home: Vector3, -- centro de su arena, a ras de suelo
	Arena: number, -- hasta dónde se mueve
	Ring: Ring.Ring?, -- hasta dónde se le puede hacer daño, y qué pasa con quien se queda fuera
	Targets: { Target }, -- toda la tripulación que se puede atacar
	Present: { Target }, -- la que está en el corro o, si no hay nadie dentro, la que ande cerca
	Near: { Target }, -- toda la que anda cerca: a esa la persiguen los secuaces
	Seen: { [Player]: boolean }, -- quién ha peleado aquí desde que despertó
	Dt: number,
	Awake: boolean,
	Provoked: boolean, -- le han disparado mientras dormía
	Alone: number, -- segundos que lleva sin nadie delante
	Chapter: number,
	Floor: number, -- vida en la que acaba este tramo
	Open: boolean, -- enseña el punto débil
	Immune: boolean,
	Soft: number, -- por cuánto se multiplica lo que recibe
	Data: { [string]: any }, -- lo que cada jefe necesite recordar
	Main: thread?,
	Threads: { thread },
	Bag: { string }, -- ataques que quedan antes de repetir
	Last: Player?, -- a quién le tocó la última vez
	Retry: number, -- si un guion falla, cuándo se vuelve a intentar
	Lines: { [string]: number }, -- frases ya dichas
	-- Sus secuaces no empiezan ningún golpe: "Freeze" = se quedan donde están; "Aside" = se apartan hasta el borde
	Still: string?,
	Turn: number, -- cuándo le toca pegar al siguiente secuaz
	Call: number, -- cuándo llama a la siguiente tanda
	Called: number, -- cuántos ha llamado en esta pelea
	Coming: { Arrival },
}
export type Fight = typeof(setmetatable({} :: Fields, Fight))

export type Chapter = {
	Until: number, -- parte de la vida en la que acaba (0 = hasta el final)
	Enter: ((Fight) -> ())?, -- una sola vez, al empezar el tramo
	Play: (Fight) -> (), -- se repite
}
export type Plan = {
	Chapters: { Chapter },
	Forget: number?, -- segundos sin nadie delante antes de curarse y dormirse (si no, 6)
	Ready: ((Fight) -> ())?, -- recién nacido, o al volver a dormirse: deja todo como al principio
	Wakes: ((Fight) -> boolean)?, -- ¿se despierta ya? Si no se dice, en cuanto hay alguien en la arena
	Intro: ((Fight) -> ())?,
	Guard: ((Fight, Types.DamageInfo) -> number)?, -- por cuánto se multiplica cada golpe que recibe
	Ended: ((Fight) -> ())?, -- cae o se duerme: recoge lo que haya dejado por ahí
	Land: ((Fight) -> ())?, -- cómo se recoloca al cambiar de tramo, si no pisa el suelo
	Shy: boolean?, -- su nombre no sale al despertar: lo dirá su Intro (Fight:title)
	Open: boolean?, -- sin corro: se le puede dar desde cualquier sitio (la batalla del mar)
}

function Fight.new(boss: Monster, core: Types.Core, plan: Plan): Fight
	local rules = BossConfig[boss.Species]
	local fields: Fields = {
		Boss = boss,
		Core = core,
		Plan = plan,
		Home = boss.Home,
		Arena = rules.Arena,
		Ring = nil,
		Targets = {},
		Present = {},
		Near = {},
		Seen = {},
		Dt = 0,
		Awake = false,
		Provoked = false,
		Alone = 0,
		Chapter = 0,
		Floor = 0,
		Open = false,
		Immune = true,
		Soft = 1,
		Data = {},
		Main = nil,
		Threads = {},
		Bag = {},
		Last = nil,
		Retry = 0,
		Lines = {},
		Still = nil,
		Turn = 0,
		Call = math.huge,
		Called = 0,
		Coming = {},
	}
	local self = setmetatable(fields, Fight)
	boss.Holder:SetAttribute("Home", boss.Home)
	if not plan.Open then
		self.Ring = Ring.new(boss, rules.Ring or rules.Arena + MonsterConfig.Ring.Margin, boss.Def.Aggro)
	end
	local marks: { string } = {}
	for _, chapter in plan.Chapters do
		if chapter.Until > 0 then
			table.insert(marks, tostring(chapter.Until))
		end
	end
	boss.Holder:SetAttribute("Marks", table.concat(marks, " ")) -- las rayas de su barra de vida
	self:rest()
	return self
end

-- Tiempo -------------------------------------------------------------------------------------------------

-- Espera. `each` se ejecuta en cada paso con (segundos del paso, segundos que lleva); si devuelve true, deja de esperar.
-- Devuelve si lo cortó `each`.
function Fight.wait(_self: Fight, seconds: number, each: ((number, number) -> boolean?)?): boolean
	local passed = 0
	while passed < seconds do
		local dt = coroutine.yield() :: number
		passed += dt
		if each and each(dt, passed) then
			return true
		end
	end
	return false
end

-- Lo mismo, hasta una hora del reloj del servidor (para lo que va a compás).
function Fight.waitClock(_self: Fight, clock: number, each: ((number) -> ())?)
	while workspace:GetServerTimeNow() < clock do
		local dt = coroutine.yield() :: number
		if each then
			each(dt)
		end
	end
end

-- Hace algo a la vez que sigue el guion. También puede esperar. Se corta si el jefe cae, se duerme o cambia de tramo.
function Fight.also(self: Fight, play: () -> ())
	table.insert(self.Threads, coroutine.create(play))
end

-- Lo mismo dentro de un rato.
function Fight.later(self: Fight, seconds: number, play: () -> ())
	self:also(function()
		self:wait(seconds)
		play()
	end)
end

-- Avisos y aspecto ---------------------------------------------------------------------------------------

function Fight.event(self: Fight, kind: string, ...: any)
	self.Core.event(kind, ...)
end

-- Un efecto que solo entiende este jefe (client/View/Bosses).
function Fight.own(self: Fight, name: string, ...: any)
	self:event("Own", self.Boss.Id, name, ...)
end

-- Cambia de postura. Si repite la misma, la animación vuelve a empezar.
function Fight.pose(self: Fight, pose: number)
	local m = self.Boss
	if m.Pose == pose then
		m.Flip = not m.Flip
	end
	m.Pose = pose
	m.StateAt = os.clock()
end

-- Se prepara: postura, parpadeo en rojo y "!" sobre la cabeza.
function Fight.warn(self: Fight, pose: number, seconds: number)
	self:pose(pose)
	self:event("Windup", self.Boss.Id, seconds)
end

-- Qué lleva puesto (cada jefe sabe lo que significa: client/View/Bosses).
function Fight.look(self: Fight, look: number)
	self.Boss.Holder:SetAttribute("Look", look)
end

-- Desaparece de la vista: ni se dibuja ni se le puede dar.
function Fight.vanish(self: Fight, gone: boolean)
	self.Boss.Holder:SetAttribute("Gone", if gone then true else nil)
	self.Immune = gone
end

-- Dice una de sus frases (BossConfig, Lines). No repite hasta haberlas dicho todas.
function Fight.say(self: Fight, key: string)
	local lines = BossConfig[self.Boss.Species].Lines[key]
	if not lines then
		return
	end
	local index = (self.Lines[key] or 0) % #lines + 1
	self.Lines[key] = index
	self:event("Say", self.Boss.Id, lines[index])
end

-- Consejo en pantalla para quien está en la arena ("¡Salta!").
function Fight.tip(self: Fight, text: string)
	for _, target in self.Present do
		Net.event("Notice"):FireClient(target.Player, text, "Tip")
	end
end

-- Su nombre en grande, para quien está en la arena.
function Fight.title(self: Fight)
	local m = self.Boss
	for _, target in self.Present do
		Net.event("Notice"):FireClient(target.Player, m.Variant.Name, "Title", BossConfig[m.Species].Title)
	end
end

function Fight.ratio(self: Fight): number
	return self.Boss.Health / self.Boss.MaxHealth
end

-- A quién y dónde ----------------------------------------------------------------------------------------

-- Hasta `count` personas distintas de las que están en la arena, empezando por quien no le tocó la última vez. Quien lleva
-- más rato sin que le ataquen no se libra.
function Fight.crowd(self: Fight, count: number): { Target }
	local list = table.clone(self.Present)
	for index = #list, 2, -1 do
		local other = math.random(index)
		list[index], list[other] = list[other], list[index]
	end
	for index, target in list do
		if target.Player == self.Last and index < #list then
			table.remove(list, index)
			table.insert(list, target)
			break
		end
	end
	while #list > math.max(count, 1) do
		table.remove(list)
	end
	if list[1] then
		self.Last = list[1].Player
	end
	return list
end

function Fight.pick(self: Fight): Target?
	return self:crowd(1)[1]
end

-- La misma persona, con su posición de ahora mismo (o quien quede, si ya no está).
function Fight.fresh(self: Fight, target: Target?): Target?
	if target then
		for _, other in self.Present do
			if other.Player == target.Player then
				return other
			end
		end
	end
	return self.Present[1]
end

-- La persona más cercana al jefe y a qué distancia está.
function Fight.closest(self: Fight): (Target?, number)
	local best: Target?, distance = nil, math.huge
	for _, target in self.Present do
		local gap = flat(target.Position - self.Boss.Position).Magnitude
		if gap < distance then
			best, distance = target, gap
		end
	end
	return best, distance
end

-- Cuántos blancos a la vez: uno solo para una persona, y más según crece la tripulación.
function Fight.share(self: Fight, most: number): number
	return math.clamp(math.ceil(#self.Present / 2), 1, most)
end

-- Cuántos bichos saca: `alone` con una sola persona en la arena y `each` más por cada otra, hasta `most`.
function Fight.many(self: Fight, alone: number, each: number, most: number): number
	return math.min(alone + each * math.max(#self.Present - 1, 0), most)
end

-- El mismo punto sin salirse de la arena, a ras de suelo.
function Fight.inside(self: Fight, point: Vector3, margin: number?): Vector3
	local offset = flat(point - self.Home)
	local limit = self.Arena - (margin or 0)
	if offset.Magnitude > limit then
		offset = offset.Unit * limit
	end
	local x, z = self.Home.X + offset.X, self.Home.Z + offset.Z
	return Vector3.new(x, self:floor(x, z), z)
end

function Fight.floor(self: Fight, x: number, z: number): number
	return self.Core.groundAt(x, self.Home.Y, z, 12, 24) or self.Home.Y
end

-- Un punto de la arena, por ángulo (0 a 1 = la vuelta entera) y distancia al centro.
function Fight.around(self: Fight, share: number, reach: number): Vector3
	local angle = share * TAU
	return self:inside(self.Home + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach))
end

-- Dónde estará alguien dentro de un momento si sigue corriendo igual.
function Fight.ahead(self: Fight, target: Target, seconds: number): Vector3
	return Moves.leading(self.Boss, target, seconds)
end

-- Cuánto hay desde un punto hasta el borde de la arena en esa dirección.
function Fight.edge(self: Fight, from: Vector3, direction: Vector3): number
	local offset = flat(from - self.Home)
	local along = offset:Dot(direction)
	local inner = math.max(self.Arena ^ 2 - offset.Magnitude ^ 2 + along ^ 2, 0)
	return math.max(math.sqrt(inner) - along, 8)
end

function Fight.toward(self: Fight, point: Vector3): Vector3
	return unit(flat(point - self.Boss.Position))
end

-- Moverse ------------------------------------------------------------------------------------------------

function Fight.face(self: Fight, point: Vector3, speed: number?)
	Moves.face(self.Boss, flat(point - self.Boss.Position), self.Dt, speed or 10)
end

-- Se queda mirando a alguien un rato.
function Fight.watch(self: Fight, target: Target?, seconds: number, speed: number?)
	self:wait(seconds, function()
		local now = self:fresh(target)
		if now then
			self:face(now.Position, speed)
		end
		return nil
	end)
end

-- Corre hasta un punto. Devuelve si llegó.
function Fight.run(self: Fight, goal: Vector3, limit: number, speed: number?, near: number?): boolean
	local m = self.Boss
	return self:wait(limit, function(dt)
		local offset = flat(goal - m.Position)
		if offset.Magnitude < (near or 3) then
			return true
		end
		local pace = math.min(speed or m.Speed, offset.Magnitude / dt)
		Moves.walk(m, unit(offset), pace, dt)
		Moves.face(m, offset, dt, 14)
		return nil
	end)
end

-- Va hacia alguien, aunque se mueva, hasta tenerlo a `near` studs o hasta que pase `limit`.
function Fight.chase(self: Fight, target: Target?, near: number, limit: number, speed: number?): boolean
	local m = self.Boss
	self:pose(Pose.Move)
	return self:wait(limit, function(dt)
		local now = self:fresh(target)
		if not now then
			return true
		end
		local offset = flat(now.Position - m.Position)
		local way = flat(self:inside(now.Position) - m.Position)
		if offset.Magnitude < near or way.Magnitude < 2 then
			return true
		end
		Moves.walk(m, unit(way), math.min(speed or m.Speed, way.Magnitude / dt), dt)
		Moves.face(m, offset, dt, 12)
		return nil
	end)
end

-- Salta y cae justo en `to`.
function Fight.leap(self: Fight, to: Vector3, flight: number, height: number, each: ((number) -> ())?)
	local m = self.Boss
	local from = m.Position
	self:wait(flight, function(dt, passed)
		local t = math.min(passed / flight, 1)
		m.Position = from:Lerp(to, t) + UP * math.sin(t * math.pi) * height
		Moves.face(m, flat(to - from), dt, 10)
		if each then
			each(t)
		end
		return nil
	end)
	m.Position = to
end

-- Sale disparado en línea recta hasta el borde de la arena, una pared o `seconds`, y se lleva por delante a quien pille
-- (una vez a cada uno). Devuelve si lo paró el borde.
function Fight.slide(
	self: Fight,
	direction: Vector3,
	speed: number,
	seconds: number,
	width: number,
	blow: Blow,
	struck: { [Player]: boolean }?
): boolean
	local m = self.Boss
	local hit = struck or {}
	return self:wait(seconds, function(dt)
		local ahead = m.Position + direction * speed * dt
		local out = flat(ahead - self.Home)
		local leaving = out.Magnitude > self.Arena and out:Dot(direction) > 0
		if leaving or self.Core.blocked(m, direction, speed * dt + self.Core.radius(m) * 0.7) then
			return true
		end
		local y = self:floor(ahead.X, ahead.Z)
		m.Position = Vector3.new(ahead.X, y, ahead.Z)
		m.Yaw = Moves.yawOf(direction)
		self:touch(m.Position, width / 2, blow, hit, direction)
		return nil
	end)
end

-- Si se quedó en el aire al cambiar de tramo, baja.
function Fight.land(self: Fight)
	local m = self.Boss
	local spot = self:inside(m.Position)
	if m.Position.Y - spot.Y > 1 or flat(spot - m.Position).Magnitude > 1 then
		local from = m.Position
		self:wait(0.25, function(_, passed)
			m.Position = from:Lerp(spot, math.min(passed / 0.25, 1) ^ 2)
			return nil
		end)
	end
	m.Position = spot
end

-- Golpear ------------------------------------------------------------------------------------------------

-- Como en las cuerdas de un ring: quien esté cerca del borde sale empujado hacia dentro. Fuera no se puede pelear, así que
-- ningún golpe tiene que echar a nadie.
local function inward(self: Fight, target: Target, way: Vector3): Vector3
	local offset = flat(target.Position - self.Home)
	if not self.Ring or offset.Magnitude < self.Arena - ROPES then
		return way
	end
	local out = offset.Unit
	return way - out * math.max(way:Dot(out), 0) * 2
end

function Fight.hurt(self: Fight, target: Target, blow: Blow, from: Vector3, way: Vector3?): boolean
	local out = inward(self, target, way or unit(flat(target.Position - from)))
	local hit = Health.damage(target.Player, self.Boss.Damage * blow.Damage, {
		From = from,
		Kick = out * (blow.Push or 34) + UP * (blow.Lift or 28),
		Kind = blow.Kind,
	})
	if hit and blow.Burn then
		Health.burn(target.Player)
	end
	return hit
end

-- ¿Pisa el suelo? Para lo que se esquiva saltando. Quien lleva el timón no puede saltar, pero va bien agarrado.
function Fight.grounded(_self: Fight, target: Target): boolean
	return target.Root:GetAttribute("Air") ~= true and not target.Helm
end

-- Golpea a quien esté a esa distancia de un punto. Con `struck`, a cada uno una sola vez.
function Fight.touch(
	self: Fight,
	at: Vector3,
	radius: number,
	blow: Blow,
	struck: { [Player]: boolean }?,
	way: Vector3?
): number
	local count = 0
	local tall = blow.Tall or radius * 0.7 + 4
	for _, target in self.Targets do
		local offset = target.Position - UP * 3 - at
		if struck and struck[target.Player] then
			continue
		end
		if flat(offset).Magnitude <= radius + 1 and offset.Y < tall and offset.Y > -tall then
			if self:hurt(target, blow, at, way) then
				count += 1
			end
			if struck then
				struck[target.Player] = true
			end
		end
	end
	return count
end

-- Golpea a quien esté dentro de una franja.
function Fight.strip(
	self: Fight,
	from: Vector3,
	direction: Vector3,
	length: number,
	width: number,
	blow: Blow,
	struck: { [Player]: boolean }?
): number
	local count = 0
	local tall = blow.Tall or 12
	for _, target in self.Targets do
		if struck and struck[target.Player] then
			continue
		end
		local offset = target.Position - UP * 3 - from
		local plane = flat(offset)
		local along = plane:Dot(direction)
		local aside = (plane - direction * along).Magnitude
		if along > -1 and along < length + 1 and aside < width / 2 + 1 and offset.Y < tall and offset.Y > -tall then
			if self:hurt(target, blow, target.Position - direction * 6, direction) then
				count += 1
			end
			if struck then
				struck[target.Player] = true
			end
		end
	end
	return count
end

-- Marca un círculo y, al cumplirse el aviso, golpea ahí.
function Fight.circle(
	self: Fight,
	at: Vector3,
	radius: number,
	warn: number,
	blow: Blow,
	style: string?,
	after: (() -> ())?
)
	self:event("Circle", at, radius, warn)
	self:later(warn, function()
		if style then
			self:event("Boom", at + UP, radius * 0.8, style)
		end
		self:touch(at, radius, blow)
		if after then
			after()
		end
	end)
end

-- Marca una franja y, al cumplirse el aviso, golpea ahí.
function Fight.line(
	self: Fight,
	from: Vector3,
	direction: Vector3,
	length: number,
	width: number,
	warn: number,
	blow: Blow?,
	after: (() -> ())?
)
	self:event("Line", self.Boss.Id, from, direction, length, width, warn, false)
	if blow or after then
		self:later(warn, function()
			if blow then
				self:strip(from, direction, length, width, blow)
			end
			if after then
				after()
			end
		end)
	end
end

-- Zarpazo delante de él: marca un abanico y, al cumplirse el aviso, golpea.
function Fight.cone(self: Fight, from: Vector3, direction: Vector3, length: number, warn: number, blow: Blow)
	self:event("Cone", self.Boss.Id, from, direction, length, warn)
	self:later(warn, function()
		for _, target in self.Targets do
			local offset = target.Position - UP * 3 - from
			local plane = flat(offset)
			local near = plane.Magnitude < length + 1 and math.abs(offset.Y) < (blow.Tall or 12)
			if near and (plane.Magnitude < 6 or unit(plane):Dot(direction) > 0.5) then
				self:hurt(target, blow, from)
			end
		end
	end)
end

-- Onda por el suelo, de `from` a `to` studs del centro: se esquiva saltando. Si `to` es menor, se cierra hacia dentro.
function Fight.ring(
	self: Fight,
	at: Vector3,
	from: number,
	to: number,
	seconds: number,
	blow: Blow,
	style: string?,
	quiet: boolean?
)
	self:event("Ring", at, to, seconds, from, style, quiet)
	self:also(function()
		local struck: { [Player]: boolean } = {}
		self:wait(seconds, function(dt, passed)
			local radius = from + (to - from) * passed / seconds
			local reach = 2.6 + math.abs(to - from) / seconds * dt
			for _, target in self.Targets do
				local offset = target.Position - UP * 3 - at
				if
					not struck[target.Player]
					and self:grounded(target)
					and math.abs(flat(offset).Magnitude - radius) < reach
					and math.abs(offset.Y) < 6
				then
					struck[target.Player] = true
					self:hurt(target, blow, at)
				end
			end
			return nil
		end)
	end)
end

-- Muro que avanza: con blow.Tall = 4 se salta; más alto, hay que apartarse o colarse por un lado.
function Fight.wave(
	self: Fight,
	from: Vector3,
	direction: Vector3,
	length: number,
	width: number,
	speed: number,
	blow: Blow,
	style: string?
)
	local tall = blow.Tall or 12
	self:event("Wave", from, direction, length, width, speed, tall, style)
	self:also(function()
		local struck: { [Player]: boolean } = {}
		self:wait(length / speed, function(dt, passed)
			local front = speed * passed
			for _, target in self.Targets do
				local offset = target.Position - UP * 3 - from
				local plane = flat(offset)
				local along = plane:Dot(direction)
				local aside = (plane - direction * along).Magnitude
				if
					not struck[target.Player]
					and math.abs(along - front) < 2.2 + speed * dt
					and aside < width / 2 + 1
					and offset.Y < tall
					and offset.Y > -8
				then
					struck[target.Player] = true
					self:hurt(target, blow, target.Position - direction * 6, direction)
				end
			end
			return nil
		end)
	end)
end

-- Lo que hace daño mientras se pisa: a cada uno, cada tanto. `inside` dice si un punto (a sus pies) está dentro.
function Fight.linger(
	self: Fight,
	seconds: number,
	every: number,
	blow: Blow,
	inside: (Vector3) -> boolean,
	from: Vector3
)
	self:also(function()
		local next: { [Player]: number } = {}
		self:wait(seconds, function(_, passed)
			for _, target in self.Targets do
				if passed >= (next[target.Player] or 0) and inside(target.Position - UP * 3) then
					next[target.Player] = passed + every
					self:hurt(target, blow, from)
				end
			end
			return nil
		end)
	end)
end

-- Charco que quema (o lo que diga `style`) un rato.
function Fight.patch(self: Fight, at: Vector3, radius: number, seconds: number, blow: Blow, style: string?)
	self:event("Patch", at, radius, seconds, style)
	self:linger(seconds, 0.8, blow, function(feet)
		return flat(feet - at).Magnitude < radius and math.abs(feet.Y - at.Y) < 3
	end, at)
end

-- Una franja entera del suelo: avisa, golpea y se queda ardiendo.
function Fight.scorch(
	self: Fight,
	from: Vector3,
	direction: Vector3,
	length: number,
	width: number,
	warn: number,
	seconds: number,
	blow: Blow,
	style: string?
)
	self:line(from, direction, length, width, warn, nil, function()
		self:event("Scorch", from, direction, length, width, seconds, style)
		self:linger(seconds, 0.8, blow, function(feet)
			local plane = flat(feet - from)
			local along = plane:Dot(direction)
			local aside = (plane - direction * along).Magnitude
			return along > 0 and along < length and aside < width / 2 and math.abs(feet.Y - from.Y) < 3
		end, from)
	end)
end

-- Cable tenso entre dos puntos: avisa y luego da calambre a quien lo toque sin saltar.
function Fight.wire(self: Fight, a: Vector3, b: Vector3, warn: number, live: number, blow: Blow, style: string?)
	self:event("Wire", a, b, warn, live, style)
	local along = flat(b - a)
	local length = along.Magnitude
	local way = unit(along)
	self:later(warn, function()
		local next: { [Player]: number } = {}
		self:wait(live, function(_, passed)
			for _, target in self.Targets do
				local plane = flat(target.Position - a)
				local at = math.clamp(plane:Dot(way), 0, length)
				if
					passed >= (next[target.Player] or 0)
					and (plane - way * at).Magnitude < 2.2
					and self:grounded(target)
					and math.abs(target.Position.Y - 3 - a.Y) < 7
				then
					next[target.Player] = passed + 1
					self:hurt(target, blow, a + way * at)
				end
			end
			return nil
		end)
	end)
end

-- Marca a alguien: el círculo va con él hasta que se cumple el tiempo.
function Fight.mark(self: Fight, target: Target, seconds: number, radius: number, style: string?)
	self:event("Mark", target.Player.UserId, seconds, radius, style)
end

-- Lo chupa hacia un punto mientras se siga llamando (en cada paso).
function Fight.pull(_self: Fight, target: Target, to: Vector3, speed: number)
	target.Root:SetAttribute("PullTo", to)
	target.Root:SetAttribute("PullSpeed", speed)
	target.Root:SetAttribute("PullUntil", time() + 0.25)
end

-- Lanza algo en parábola: el círculo de donde cae lo marca el cliente.
function Fight.lob(
	self: Fight,
	from: Vector3,
	at: Vector3,
	flight: number,
	radius: number,
	blow: Blow,
	kind: string?,
	after: ((Vector3) -> ())?
)
	self:event("Lob", from, at, flight, radius, blow.Burn == true, false, kind)
	self:later(flight, function()
		self:touch(at, radius, blow)
		if after then
			after(at)
		end
	end)
end

-- Una bala recta. Se esquiva a un lado, con el dash o entre medias de dos.
function Fight.shoot(self: Fight, from: Vector3, direction: Vector3, speed: number, blow: Blow, look: Moves.ShotLook?)
	Moves.fire(from, direction * speed, self.Boss.Damage * blow.Damage, blow.Burn == true, look, self.Boss.Id)
end

-- Un abanico de balas. `spread` = ángulo entero, en grados.
function Fight.fan(
	self: Fight,
	from: Vector3,
	direction: Vector3,
	count: number,
	spread: number,
	speed: number,
	blow: Blow,
	look: Moves.ShotLook?
)
	for index = 1, count do
		local angle = if count > 1 then math.rad(spread) * ((index - 1) / (count - 1) - 0.5) else 0
		self:shoot(from, CFrame.fromAxisAngle(UP, angle):VectorToWorldSpace(direction), speed, blow, look)
	end
end

-- Se queda sin fuelle y enseña el punto débil.
function Fight.expose(self: Fight, seconds: number, pose: number?)
	self:pose(pose or Pose.Rest)
	self.Open = true
	self:event("Exposed", self.Boss.Id, seconds)
	local viewer = self:closest()
	self:wait(seconds, function(_, passed)
		local now = self:fresh(viewer)
		if now then
			self:face(now.Position, if passed < 0.4 then 12 else 1.5)
		end
		return nil
	end)
	self.Open = false
end

-- El siguiente ataque de la lista, al azar y sin repetir hasta que hayan salido todos.
function Fight.draw(self: Fight, moves: { string }): string
	if #self.Bag == 0 then
		self.Bag = table.clone(moves)
	end
	return table.remove(self.Bag, math.random(#self.Bag)) :: string
end

-- Bichos que lleva consigo --------------------------------------------------------------------------------

function Fight.summon(self: Fight, species: string, at: Vector3, options: Types.SpawnOptions?): Monster?
	local o: Types.SpawnOptions = options or {}
	o.Group = self.Boss.Group
	o.Minion = true
	return self.Core.spawn(species, self.Boss.Tier, at, o)
end

function Fight.minions(self: Fight, species: string?): { Monster }
	local list: { Monster } = {}
	for _, other in self.Core.All do
		local mine = other ~= self.Boss and other.Group == self.Boss.Group and not other.Dead
		if mine and (species == nil or other.Species == species) then
			table.insert(list, other)
		end
	end
	return list
end

function Fight.dismiss(self: Fight, species: string?)
	for _, other in self:minions(species) do
		self.Core.kill(other, nil)
	end
end

-- Secuaces -------------------------------------------------------------------------------------------------

-- Los que acudieron a su llamada (chisteras, dobles, marionetas y piojitos no: esos los sacan los guiones).
function Fight.gang(self: Fight): { Monster }
	local list: { Monster } = {}
	for _, other in self.Core.All do
		if other.Memory.Chief == self and not other.Dead then
			table.insert(list, other)
		end
	end
	return list
end

-- Lo pone a sus órdenes (Behaviors): avisa un poco más antes de pegar y espera su turno.
function Fight.enlist(self: Fight, minion: Monster)
	minion.Memory.Chief = self
	minion.Memory.Windup = math.max(minion.Def.Windup, NOTICE)
	minion.NextAttack = os.clock() + 1.4 + math.random()
end

-- Manda por los aires a uno de los suyos: no le duele, pero pierde el turno.
function Fight.toss(self: Fight, minion: Monster, speed: number)
	minion.Air = math.max(minion.Air, 0.1)
	minion.AirVelocity = math.max(minion.AirVelocity, speed)
	self.Core.setState(minion, "Stagger", Pose.Stun)
end

-- Por dónde sale el siguiente: cerca del borde y lejos de todo el mundo. nil = ahora no hay ningún buen sitio.
local function doorway(self: Fight): Vector3?
	local best: Vector3?, clear = nil, CLEAR / 2
	for _ = 1, 14 do
		local spot = self:around(math.random(), self.Arena * (0.86 + math.random() * 0.1))
		local gap = if math.abs(spot.Y - self.Home.Y) < 3 then math.huge else 0
		for _, target in self.Present do
			gap = math.min(gap, flat(target.Position - spot).Magnitude)
		end
		for _, arrival in self.Coming do
			if flat(arrival.At - spot).Magnitude < 9 then
				gap = 0 -- por ahí ya sale otro
			end
		end
		if gap > clear then
			best, clear = spot, gap
			if gap >= CLEAR then
				break
			end
		end
	end
	return best
end

-- Asoma de un brinco, y desde ahí pelea como los de su especie (Behaviors), pero a las órdenes de su jefe.
local function enter(self: Fight, rules: BossConfig.Minions, arrival: Arrival)
	local minion = self:summon(arrival.Species, arrival.At, {
		State = "Alert",
		Scale = rules.Scale,
		Health = rules.Health,
		Damage = rules.Damage,
	})
	if minion then
		self:enlist(minion)
		minion.Home = self.Home
		minion.Yaw = Moves.yawOf(unit(flat(self.Home - arrival.At)))
		minion.Air, minion.AirVelocity = 0.5, 44
	end
end

-- Cuántos caben todavía en el mundo.
local function room(self: Fight): number
	local count = #self.Coming
	for _, other in self.Core.All do
		if not MonsterConfig.Bosses[other.Def.Behavior] then
			count += 1
		end
	end
	return MonsterConfig.MaxAlive - SPARE - count
end

-- Las tandas: si falta alguno y ya toca, la tierra avisa de por dónde van a salir, y salen. No llama a nadie mientras enseña el
-- punto débil (es el rato de apuntarle), mientras no se le puede hacer nada ni cuando tienen que estarse quietos.
local function reinforce(self: Fight)
	local rules = BossConfig[self.Boss.Species].Minions
	if not rules then
		return
	end
	local now = os.clock()
	for index = #self.Coming, 1, -1 do
		local arrival = self.Coming[index]
		if now >= arrival.When then
			table.remove(self.Coming, index)
			enter(self, rules, arrival)
		end
	end
	local missing = self:many(rules.Alone, rules.Each, rules.Most) - #self:gang() - #self.Coming
	if missing <= 0 then
		self.Call = math.max(self.Call, now + rules.Every) -- la espera empieza cuando falta alguno
		return
	elseif now < self.Call or #self.Present == 0 or self.Open or self.Immune or self.Still then
		return
	end
	local called = 0
	for _ = 1, math.min(missing, room(self)) do
		local at = doorway(self)
		if at then
			local wait = DIG + called * 0.25
			local species = rules.Species[self.Called % #rules.Species + 1]
			table.insert(self.Coming, { Species = species, At = at, When = now + wait })
			self:event("Dig", at, wait, called > 0)
			self.Called += 1
			called += 1
		end
	end
	if called == 0 then
		self.Call = now + 2 -- no había por dónde: lo intenta otra vez dentro de un momento
		return
	end
	self.Call = now + rules.Every
	self:say("Secuaces")
end

-- La marcha de la pelea -----------------------------------------------------------------------------------

function Fight.cancel(self: Fight)
	self.Main = nil
	table.clear(self.Threads)
	table.clear(self.Bag)
	Moves.forget(self.Boss.Id)
end

-- Como al principio: dormido, entero y en su sitio.
function Fight.rest(self: Fight)
	local m = self.Boss
	self:cancel()
	self.Awake, self.Provoked, self.Alone = false, false, 0
	self.Chapter, self.Floor = 0, 0
	self.Open, self.Immune, self.Soft = false, true, 1
	self.Still, self.Turn, self.Call, self.Called = nil, 0, math.huge, 0
	table.clear(self.Coming)
	m.Position, m.Health, m.Push, m.Air = m.Home, m.MaxHealth, Vector3.zero, 0
	m.State = "Idle"
	m.Pose = Pose.Hidden
	m.Holder:SetAttribute("Health", m.Health)
	m.Holder:SetAttribute("Awake", false)
	m.Holder:SetAttribute("Gone", nil)
	table.clear(self.Seen)
	if self.Ring then
		Ring.clear(self.Ring)
	end
	if self.Plan.Ready then
		self.Plan.Ready(self)
	end
end

function Fight.close(self: Fight)
	self:cancel()
	table.clear(self.Coming)
	if self.Ring then
		Ring.clear(self.Ring)
	end
	self:dismiss()
	if self.Plan.Ended then
		self.Plan.Ended(self)
	end
end

local function begin(self: Fight, index: number)
	local chapter = self.Plan.Chapters[index]
	self:cancel()
	self.Chapter = index
	self.Floor = math.ceil(self.Boss.MaxHealth * chapter.Until) -- entera: así el daño que sale en pantalla también
	self.Open, self.Immune, self.Soft, self.Still = false, false, 1, nil
	local minions = BossConfig[self.Boss.Species].Minions
	if minions then
		self.Call = math.min(self.Call, os.clock() + minions.First) -- cada tramo empieza con refuerzos
	end
	self.Boss.Holder:SetAttribute("Gone", nil)
	self.Main = coroutine.create(function()
		if index > 1 then
			local land = self.Plan.Land or self.land
			land(self)
		end
		if chapter.Enter then
			chapter.Enter(self)
		end
		while true do
			chapter.Play(self)
			coroutine.yield() -- por si un guion no espera nunca
		end
	end)
end

local function wake(self: Fight)
	local m = self.Boss
	self.Awake, self.Alone = true, 0
	m.State = "Fight"
	m.Holder:SetAttribute("Awake", true)
	if not self.Plan.Shy then
		self:title()
	end
	self.Main = coroutine.create(function()
		if self.Plan.Intro then
			self.Plan.Intro(self)
		else
			self:pose(Pose.Roar)
			self:event("Roar", m.Id)
			self:watch(nil, 1.4, 6)
		end
		self.Main = nil -- lo siguiente es el primer tramo
	end)
end

local function advance(self: Fight, thread: thread): boolean
	local ok, problem = coroutine.resume(thread, self.Dt)
	if not ok then
		warn(`[Jefes] {self.Boss.Species}: {problem}\n{debug.traceback(thread)}`)
		return false
	end
	return coroutine.status(thread) ~= "dead"
end

function Fight.step(self: Fight, targets: { Target }, dt: number)
	local m = self.Boss
	self.Targets, self.Dt = targets, dt
	m.Push = Vector3.zero -- los tiros no lo mueven (y el que vuela se caería)
	local ring, inside = self.Ring, nil :: { Target }?
	if ring then
		inside, self.Near = Ring.sort(ring, targets)
	else
		self.Near = {}
		for _, target in targets do
			local offset = target.Position - self.Home
			if flat(offset).Magnitude < m.Def.Aggro and offset.Y > -10 and offset.Y < 90 then
				table.insert(self.Near, target)
			end
		end
	end
	-- Mientras haya alguien dentro, el jefe no pierde el tiempo con quien está fuera
	self.Present = if inside and #inside > 0 then inside else self.Near
	if not self.Awake then
		if #self.Present > 0 then
			local wakes = self.Plan.Wakes
			if self.Provoked or not wakes or wakes(self) then
				wake(self)
			end
		end
		self.Provoked = false
		return
	end

	for _, target in inside or self.Present do
		self.Seen[target.Player] = true
	end
	if ring then
		Ring.step(ring, self.Core, self.Near, dt, function(minion)
			self:enlist(minion)
		end)
	end
	self.Alone = if #self.Present > 0 or Moves.patient() then 0 else self.Alone + dt
	if self.Alone > (self.Plan.Forget or 6) then
		self:close()
		self:rest()
		return
	end
	local ending = self.Chapter > 0 and self.Floor > 0 and m.Health <= self.Floor + 0.5
	if ending and self.Plan.Chapters[self.Chapter + 1] then
		begin(self, self.Chapter + 1)
	elseif not self.Main and os.clock() > self.Retry then
		begin(self, math.max(self.Chapter, 1))
	end
	local main = self.Main
	if main and not advance(self, main) and self.Main == main then
		-- Se rompió algo del guion: vuelve a empezar este tramo en vez de quedarse parado.
		self.Main, self.Retry = nil, os.clock() + 1
	end
	local threads = self.Threads
	for index = #threads, 1, -1 do
		local thread = threads[index]
		if m.Dead then
			break
		elseif thread and not advance(self, thread) and threads[index] == thread then
			table.remove(threads, index)
		end
	end
	if self.Chapter > 0 and not m.Dead then
		reinforce(self)
	end
end

-- Quién ha peleado con él, aunque al caer estuviera esperando para reaparecer (para la corona de esta partida).
function Fight.witnesses(self: Fight): { Player }
	local list: { Player } = {}
	for player in self.Seen do
		if player.Parent == Players then
			table.insert(list, player)
		end
	end
	return list
end

return Fight
