-- Robot de pruebas, la mitad del servidor: prepara lo que haya que medir, lo cronometra y lo cuenta en la consola.
-- La otra mitad es jugador.client.luau. Las dos las mete tools/robot.js en un lugar aparte: no son parte del juego.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

if not RunService:IsStudio() then
	return -- por si este lugar se publica por error: en el juego de verdad no hace nada
end

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local BossConfig: any = require(Config:WaitForChild("BossConfig"))
local MonsterConfig = require(Config:WaitForChild("MonsterConfig"))
local RouteConfig = require(Config:WaitForChild("RouteConfig"))
local WeaponConfig = require(Config:WaitForChild("WeaponConfig"))
local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local Boat = require(Services:WaitForChild("Boat"))
local Health = require(Services:WaitForChild("Health"))
local Monsters = require(Services:WaitForChild("Monsters"))
local Behaviors: any = require(Services.Monsters:WaitForChild("Behaviors"))
local Fight: any = require(Services.Monsters:WaitForChild("Fight"))
local Moves: any = require(Services.Monsters:WaitForChild("Moves"))
local Profiles = require(Services:WaitForChild("Profiles"))
local Spawner = require(Services:WaitForChild("Spawner"))
local Voyage = require(Services:WaitForChild("Voyage"))

local FLAT = Vector3.new(1, 0, 1)
local FIGHT_LIMIT = 240 -- segundos, como mucho, por pelea
local SEA_LIMIT = 420 -- y en la batalla del mar
local VOLLEY = 5 -- segundos, más o menos, que se dispara con cada arma

local plan = HttpService:JSONDecode((ServerScriptService:WaitForChild("RobotPlan") :: StringValue).Value)
local player: Player
local stop: any = nil -- la parada donde se mide
for _, entry in RouteConfig.Stops do
	stop = if entry.Id == plan.Stop then entry else stop
end

-- Cada petición espera a que el robot conteste.
local remote = Instance.new("RemoteFunction")
remote.Name = "Robot"
remote.Parent = ReplicatedStorage
local function ask(name: string, ...: any): any
	return remote:InvokeClient(player, name, ...)
end

local function say(text: string)
	print(`[Robot] {text}`)
end

local function decimal(value: number): string
	return (string.gsub(string.format("%.1f", value), "%.", ","))
end

-- Lo que pasa mientras se mide. Los golpes se apuntan antes de que el juego los aplique: si uno fuera a dejarlo
-- sin vida, se cuenta como caída y se le rellena, para que la pelea siga.
type Score = {
	Hits: number,
	Lost: number,
	Falls: number,
	Out: number,
	Dealt: number,
	First: number?,
	Kinds: { [string]: number },
	-- Los que acompañan al jefe
	Helpers: number, -- cuántos salieron
	Beaten: number, -- a cuántos venció
	Nips: number, -- golpes que le dieron, y la vida que le quitaron
	Bitten: number,
}
local score: Score = nil :: any
local function reset()
	score = {
		Hits = 0,
		Lost = 0,
		Falls = 0,
		Out = 0,
		Dealt = 0,
		First = nil,
		Kinds = {},
		Helpers = 0,
		Beaten = 0,
		Nips = 0,
		Bitten = 0,
	}
end
reset()

-- Los que acompañan al jefe y pelean: secuaces, arañitas, piojitos y marionetas. Las chisteras, los dobles y las telarañas son
-- trucos, y no cuentan.
local function helps(m: any): boolean
	return m.Minion and (m.Def.Damage > 0 or m.Def.Behavior == "Marionette")
end

local create = Monsters.spawn
function Monsters.spawn(...)
	local m = create(...)
	if m and helps(m) then
		score.Helpers += 1
	end
	return m
end

-- ¿El golpe que está dando es de uno de ellos? (Las marionetas pegan por su jefa: sus golpes salen con el nombre del ataque.)
local helping = false
local think = Behaviors.step
function Behaviors.step(m, targets, dt)
	helping = helps(m)
	think(m, targets, dt)
	helping = false
end
local blast = Moves.hurtAround
function Moves.hurtAround(m, ...)
	local before = helping
	helping = before or (m == nil and score.Helpers > 0) -- un coco: cae sin decir de quién es
	blast(m, ...)
	helping = before
	return m
end

local hurt = Health.damage
function Health.damage(who, amount, source)
	local humanoid = Profiles.humanoid(who)
	local fatal = humanoid ~= nil and humanoid.Health - amount <= 1
	local before = if humanoid then humanoid.Health else 0
	if humanoid and fatal then
		humanoid.Health = humanoid.MaxHealth
	end
	local hit = hurt(who, amount, source)
	if hit then
		score.Hits += if source and source.Kind == "Burn" then 0 else 1 -- quemarse resta vida, pero no es otro golpe
		score.Lost += amount
		score.Falls += if fatal then 1 else 0
		score.Nips += if helping then 1 else 0
		score.Bitten += if helping then amount else 0
	elseif humanoid and fatal then
		humanoid.Health = before -- lo esquivó
	end
	return hit
end

-- Con qué ataque le dan, si es un jefe con guion: cada golpe es una tabla de BossConfig, y su nombre, el de su ataque.
local names: { [any]: string } = {}
local function nameAll(rules: any, name: string)
	for key, value in rules do
		if type(value) == "table" and not names[value] then
			names[value] = if type(key) == "number" or key == "Blow" then name else `{name}.{key}`
			nameAll(value, names[value])
		end
	end
end
for _, rules in BossConfig do
	for key, value in rules do
		if type(value) == "table" then
			names[value] = key
			nameAll(value, key)
		end
	end
end
local by: { [string]: number } = {}
local strike = Fight.hurt
function Fight.hurt(self, target, blow, from, way)
	local hit = strike(self, target, blow, from, way)
	if hit then
		local name = names[blow] or "?"
		by[name] = (by[name] or 0) + 1
	end
	return hit
end

local function blows(): string
	local list = {}
	local shots = score.Hits - score.Nips -- lo que no lleva nombre son balas
	for name, count in by do
		table.insert(list, { name, count })
		shots -= count
	end
	if #list > 0 and shots > 0 then
		table.insert(list, { "balas", shots })
	end
	table.sort(list, function(a, b)
		return a[2] > b[2]
	end)
	for index, entry in list do
		list[index] = `{entry[1]} {entry[2]}`
	end
	table.clear(by)
	return if #list > 0 then ` · le dieron con: {table.concat(list, ", ")}` else ""
end

local damage = Monsters.damage
function Monsters.damage(m, amount, info)
	local done, died = damage(m, amount, info)
	if done > 0 then
		score.First = score.First or os.clock()
		score.Dealt += done
		score.Beaten += if died and helps(m) then 1 else 0
		if MonsterConfig.Bosses[m.Def.Behavior] then
			local kind = if info.Kind == "Cannon"
				then "cañones"
				elseif info.Kind == "Turret" then "torretas"
				else "armas"
			score.Kinds[kind] = (score.Kinds[kind] or 0) + done
		end
	end
	return done, died
end

-- Se mide el arma y no el bolsillo: balas infinitas, sin chaleco y sin el modo dueño.
local function equip(id: string)
	Profiles.setOwner(player, false)
	Profiles.setArmor(player, 0)
	Profiles.setWeapons(player, if id == WeaponConfig.Starter then { id } else { WeaponConfig.Starter, id }, true)
	ask("equip", WeaponConfig.Weapons[id].Slot)
end

-- Un sitio de la guarida a la misma altura que el jefe, a media distancia de él.
local function ringside(home: Vector3, distance: number): CFrame
	for index = 0, 15 do
		local angle = index / 16 * math.pi * 2
		local x, z = home.X + math.cos(angle) * distance, home.Z + math.sin(angle) * distance
		local y = Monsters.groundAt(x, home.Y, z, 10, 20)
		if y and math.abs(y - home.Y) < 5 then
			return CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(home.X, y, home.Z))
		end
	end
	return CFrame.new(home)
end

-- Jefes --------------------------------------------------------------------------------------------

local function findBoss(species: string): any
	while true do
		for _, m in Monsters.All do
			if m.Species == species then
				return m
			end
		end
		task.wait(0.2)
	end
end

local laps: { string } = {} -- los segundos que duró cada tramo de su vida

local function fight(species: string, tier: number, home: Vector3, group: string): (boolean, number, any)
	local reach = MonsterConfig.Species[species].Aggro
	local entrance = ringside(home, reach * 0.45)
	Monsters.clearGroup(nil) -- sin los demás bichos de la isla: se mide solo al jefe
	local humanoid = Profiles.humanoid(player)
	if humanoid then
		humanoid.Health = humanoid.MaxHealth
	end
	Spawner.move(player, entrance)
	local boss: any = Monsters.spawn(species, tier, home, { Group = group })
	reset()
	ask("fight", plan.Level, home, reach * 0.6)
	local began, awake = os.clock(), nil
	local chapter, chapterAt = 0, 0
	table.clear(laps)
	while not boss.Dead and os.clock() - (awake or began) < FIGHT_LIMIT do
		RunService.Heartbeat:Wait()
		local play = boss.Memory.Fight
		if play and play.Chapter ~= chapter then
			if chapter > 0 then
				table.insert(laps, tostring(math.round(os.clock() - chapterAt)))
			end
			chapter, chapterAt = play.Chapter, os.clock()
		end
		if not awake and boss.State ~= "Idle" then
			awake = os.clock()
		end
		-- Si se cae de la guarida, vuelve a entrar.
		local root = Profiles.root(player)
		if root and Profiles.isAlive(player) then
			local offset = root.Position - home
			if (offset * FLAT).Magnitude > reach * 1.3 or offset.Y < -14 then
				score.Out += 1
				Spawner.move(player, entrance)
			end
		end
	end
	ask("rest")
	if chapter > 0 then
		table.insert(laps, tostring(math.round(os.clock() - chapterAt)))
	end
	return boss.Dead, os.clock() - (awake or began), boss
end

-- La batalla del mar: la primera es la del viaje, tal cual; las siguientes, en el mismo sitio y con otro Tragamares.
local function battle(first: any?): (boolean, number, any)
	local arena = RouteConfig.Arena
	local root, model = Boat.Root :: BasePart, Boat.Model :: Model
	Monsters.clearGroup("Robot")
	root:SetAttribute("Driver", 0)
	root.AssemblyLinearVelocity = Vector3.zero
	model:PivotTo(CFrame.new(arena.Center + Vector3.new(0, model:GetPivot().Position.Y, 310)))
	task.wait(0.2)
	Spawner.move(player, Boat.spawnFrame(1) :: CFrame)
	task.wait(1)
	root:SetAttribute("Driver", player.UserId)
	ask("sail", plan.Level, arena.Center)
	local boss = first
	if not boss then
		Boat.leash(arena.Center, arena.Reach)
		boss = Monsters.spawn("tragamares", 7, arena.Center, { Group = "Robot" })
	end
	reset()
	table.clear(laps)
	local began, awake = os.clock(), nil
	local chapter, chapterAt = 0, 0
	while not boss.Dead and os.clock() - (awake or began) < SEA_LIMIT do
		RunService.Heartbeat:Wait()
		local humanoid = Profiles.humanoid(player)
		if boss.State ~= "Idle" and not awake then
			awake = os.clock()
			if humanoid then
				humanoid.Health = humanoid.MaxHealth
			end
		end
		local play = boss.Memory.Fight
		if play and play.Chapter ~= chapter then
			if chapter > 0 then
				table.insert(laps, tostring(math.round(os.clock() - chapterAt)))
			end
			chapter, chapterAt = play.Chapter, os.clock()
		end
	end
	ask("rest")
	table.insert(laps, tostring(math.round(os.clock() - chapterAt)))
	local dead, seconds = boss.Dead, os.clock() - (awake or began)
	if not dead then
		Monsters.dispose(boss)
	end
	Boat.leash()
	return dead, seconds, boss
end

local function measureBoss(): string
	local sea = plan.Boss == "tragamares"
	local weapon = plan.Weapon or WeaponConfig.Starter
	if sea then
		equip(weapon)
		-- Al entrar en la zona, el viaje saca al Tragamares
		local boat = Boat.Model :: Model
		boat:PivotTo(CFrame.new(RouteConfig.Arena.Center + Vector3.new(0, boat:GetPivot().Position.Y, 310)))
		task.wait(0.2)
		Spawner.move(player, Boat.spawnFrame(1) :: CFrame)
	end
	local first = findBoss(plan.Boss)
	local tier, home, group, health = first.Tier, first.Home, first.Group, first.MaxHealth
	equip(weapon)
	say(
		`{first.Variant.Name} ({health} de vida) · nivel {plan.Level} · {WeaponConfig.Weapons[weapon].Name} · peleas: {plan.Times}`
	)
	local wins, seconds, lost, falls, helpers, beaten = 0, 0, 0, 0, 0, 0
	for index = 1, plan.Times do
		local won, time, boss
		if sea then
			won, time, boss = battle(if index == 1 then first else nil)
		else
			won, time, boss = fight(plan.Boss, tier, home, group)
		end
		wins += if won then 1 else 0
		seconds += time
		lost += score.Lost
		falls += score.Falls
		helpers += score.Helpers
		beaten += score.Beaten
		local ending = if won
			then "Victoria"
			else `Sin vencer (le queda el {math.ceil(boss.Health / boss.MaxHealth * 100)} %)`
		local out = if score.Out > 0 then ` · salidas de la guarida: {score.Out}` else ""
		out ..= if #laps > 1 then ` · tramos: {table.concat(laps, " + ")} s` else ""
		out ..= blows()
		if score.Helpers > 0 then
			local nips = `le dieron {score.Nips} golpes, {math.floor(score.Bitten)} de vida`
			out ..= ` · secuaces: {score.Helpers} (venció a {score.Beaten}; {nips})`
		end
		if score.Kinds["cañones"] then
			local parts = {}
			for kind, amount in score.Kinds do
				table.insert(parts, `{kind} {math.round(amount)}`)
			end
			out ..= ` · daño: {table.concat(parts, ", ")}`
		end
		say(
			`{index}. {ending} en {decimal(time)} s · golpes recibidos: {score.Hits} ({math.floor(score.Lost)} de vida) · caídas: {score.Falls}{out}`
		)
		task.wait(if sea then 20 else 1.5) -- en el mar, que termine la escena
	end
	local n = plan.Times
	local summary =
		`{decimal(seconds / n)} s, {math.floor(lost / n)} de vida perdida y {decimal(falls / n)} caídas. Victorias: {wins} de {n}`
	if helpers > 0 then
		summary ..= `. Secuaces: {decimal(helpers / n)}, de los que venció a {decimal(beaten / n)}`
	end
	say(`De media: {summary}`)
	return `{first.Variant.Name} ({health} de vida): {summary}`
end

-- Todos los jefes seguidos, para ver si cada uno cuesta más que el anterior.
local function measureAll()
	local lines = {}
	for _, entry in plan.Tour do
		for index, place in RouteConfig.Stops do
			if place.Id == entry.Stop and place ~= stop then
				stop = place
				Voyage.skipTo(index)
			end
		end
		plan.Boss = entry.Boss
		table.insert(lines, measureBoss())
	end
	say("Resumen de la ronda")
	for _, line in lines do
		say(line)
	end
end

-- Armas --------------------------------------------------------------------------------------------

-- Un muñeco que ni se mueve ni se rompe, sobre una plataforma lejos de todo.
local function target(): (any, Vector3)
	local top = stop.Center + Vector3.new(0, 150, 0)
	local floor = Instance.new("Part")
	floor.Anchored = true
	floor.Size = Vector3.new(120, 4, 120)
	floor.Position = top - Vector3.new(0, 2, 0)
	floor.Parent = Workspace:WaitForChild("Map")
	task.wait(0.5) -- que los rayos del suelo ya lo conozcan
	local dummy: any = Monsters.spawn("muneco", 1, top, { Group = "Robot" })
	dummy.Health, dummy.MaxHealth = 1e7, 1e7
	RunService.Heartbeat:Connect(function()
		dummy.Position, dummy.Push, dummy.Air, dummy.AirVelocity = top, Vector3.zero, 0, 0
	end)
	return dummy, top
end

-- Lo que se dispara con un arma: cargadores enteros (con su recarga) o combos enteros. Así cinco segundos bastan.
local function volleyTime(def: any): number
	local cycle = 0
	if def.Kind == "Melee" then
		for _, hit in def.Combo do
			cycle += hit.Delay
		end
	else
		cycle = (def.Mag - 1) * def.FireDelay + math.min(def.FireDelay, 0.15) + def.ReloadTime
	end
	return math.max(math.round(VOLLEY / cycle), 1) * cycle
end

-- Daño por segundo contando las recargas, sin usar el poder.
local function volley(def: any, weak: boolean): number
	local time = volleyTime(def)
	reset()
	ask("shoot", plan.Level, weak)
	local began = os.clock()
	-- El último instante no entra: ahí ya empieza el cargador siguiente.
	while os.clock() - (score.First or began + 2) < time - 0.06 do
		RunService.Heartbeat:Wait()
	end
	local dealt = score.Dealt
	ask("rest")
	task.wait(0.3)
	return dealt / time
end

local function measureWeapons()
	local _, top = target()
	Spawner.move(player, CFrame.lookAt(top + Vector3.new(0, 0, 24), top))
	say(`Daño por segundo contra un muñeco quieto, con recargas y sin poderes · nivel {plan.Level}`)
	for _, id in if plan.Weapon then { plan.Weapon } else WeaponConfig.Order do
		local def = WeaponConfig.Weapons[id]
		equip(id)
		local text = `{def.Name}: {math.round(volley(def, false))}`
		if plan.Weapon and def.Kind == "Hitscan" then
			text ..= ` · apuntando al punto débil: {math.round(volley(def, true))}`
		end
		say(text)
	end
end

-- Paseo --------------------------------------------------------------------------------------------

local function walk()
	Monsters.clearGroup(nil)
	local points: { Vector3 } = {}
	for _, pair in plan.Points do
		table.insert(points, stop.Center + Vector3.new(pair[1], 0, pair[2]))
	end
	local start = table.remove(points, 1) :: Vector3
	local y = Monsters.groundAt(start.X, 0, start.Z, 200, 210) or 4
	Spawner.move(player, CFrame.new(start.X, y, start.Z))
	task.wait(1)
	say(`Paseo por {stop.Name}: {#points} puntos`)
	for _, line in ask("walk", points) do
		say(line)
	end
end

-- Arranque -----------------------------------------------------------------------------------------

player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
while player:GetAttribute("InVoyage") ~= true or not Profiles.isAlive(player) or not Workspace:FindFirstChild("Map") do
	task.wait(0.2)
end
task.wait(2) -- que termine de cargar y se levante la cortina
local modes: { [string]: () -> any } = { Boss = measureBoss, Tour = measureAll, Weapons = measureWeapons, Walk = walk }
modes[plan.Mode]()
say("Listo: ya puedes parar la partida.")
