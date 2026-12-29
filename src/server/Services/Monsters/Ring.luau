--!strict
-- El corro: el borde de la arena de un jefe. Dentro se pelea. Desde fuera no se le hace nada, y a quien se queda ahí (mirando,
-- descansando o disparando) lo levantan en vilo unos hilos y lo sueltan en medio. Si vuelve a salirse, además lo esperan unos
-- trastos.
--
-- Vale para cualquier jefe de isla: los que llevan guion (Fight) y La Viuda Coronada (Behaviors). El Tragamares no tiene: su
-- pelea es en el barco. Los números están en MonsterConfig.Ring; el vuelo, en la simulación (MovementSim), y lo que se ve, en
-- client/View/RingView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local Profiles = require(script.Parent.Parent.Profiles)
local State = require(script.Parent.Parent.State)
local Moves = require(script.Parent.Moves)
local Types = require(script.Parent.Types)

type Monster = Types.Monster
type Target = Types.Target

local RULES = MonsterConfig.Ring
local UP = Vector3.yAxis
local flat, unit = Moves.flat, Moves.unit

export type Ring = {
	Boss: Monster,
	Home: Vector3,
	Edge: number, -- hasta dónde se pelea
	Reach: number, -- y hasta dónde sigue pendiente de quien esté fuera
	Idle: { [Player]: number }, -- segundos que lleva fuera cada quien
	Shot: { [Player]: number }, -- cuándo le disparó desde fuera por última vez
	Told: { [Player]: number }, -- cuándo se le explicó por última vez
	Times: { [Player]: number }, -- cuántas veces han venido ya los hilos a por esa persona
	Joined: { [Player]: boolean }, -- quién ha entrado en esta pelea
	Pests: { { At: Vector3, When: number } }, -- por dónde está a punto de salir un trasto
}

local Ring = {}

function Ring.new(boss: Monster, edge: number, reach: number): Ring
	local ring: Ring = {
		Boss = boss,
		Home = boss.Home,
		Edge = edge,
		Reach = reach,
		Idle = {},
		Shot = {},
		Told = {},
		Times = {},
		Joined = {},
		Pests = {},
	}
	boss.Memory.Ring = ring
	boss.Holder:SetAttribute("Home", boss.Home)
	boss.Holder:SetAttribute("Edge", edge) -- lo dibuja cada cliente
	return ring
end

-- ¿Está dentro? Subirse a algo alto (o quedarse debajo) para que no lo alcancen también es estar fuera; pasar volando, no.
local function holds(ring: Ring, root: BasePart): boolean
	local offset = root.Position - ring.Home
	return flat(offset).Magnitude <= ring.Edge
		and offset.Y > -RULES.Sink
		and (offset.Y - 3 < RULES.Perch or root:GetAttribute("Air") == true)
end

local function count(player: Player, seconds: number?)
	if player:GetAttribute("Ring") ~= seconds then
		player:SetAttribute("Ring", seconds)
	end
end

-- Quién está dentro y quién cerca (contando a los de dentro).
function Ring.sort(ring: Ring, targets: { Target }): ({ Target }, { Target })
	local inside: { Target }, near: { Target } = {}, {}
	for _, target in targets do
		local offset = target.Position - ring.Home
		-- Quien pelea y se cae un piso sigue contando: los hilos lo devuelven, y el jefe no se duerme ni se cura
		local low = if ring.Joined[target.Player] then RULES.Drop else 10
		if flat(offset).Magnitude < ring.Reach and offset.Y > -low and offset.Y < 90 then
			table.insert(near, target)
			if holds(ring, target.Root) then
				table.insert(inside, target)
			end
		end
	end
	return inside, near
end

-- ¿Se pierde este golpe por venir de fuera? Se lo dice a quien disparó.
function Ring.refuses(boss: Monster, by: Player?): boolean
	local ring = boss.Memory.Ring :: Ring?
	local root = if ring and by then Profiles.root(by) else nil
	if not ring or not by or not root or holds(ring, root) then
		return false
	end
	local now = os.clock()
	if now - (ring.Shot[by] or 0) > 0.3 then
		Net.event("MonsterEvent"):FireClient(by, "Far", boss.Id)
	end
	ring.Shot[by] = now
	if now - (ring.Told[by] or -math.huge) > RULES.Tell then
		ring.Told[by] = now
		State.notice(by, "Nothing hurts it from out here. Step into the ring!", "Error")
	end
	return true
end

-- Dónde lo sueltan: hacia dentro por el lado en el que esté, y lejos del jefe.
local function landing(ring: Ring, target: Target): Vector3
	local out = unit(flat(target.Position - ring.Home))
	local best, clear = ring.Home, -math.huge
	for _, turn in { 0, 0.5, -0.5, 1, -1 } do
		local way = CFrame.fromAxisAngle(UP, turn):VectorToWorldSpace(out)
		local spot = ring.Home + way * ring.Edge * RULES.Depth
		local gap = math.min(flat(spot - ring.Boss.Position).Magnitude, RULES.Clear) - math.abs(turn) * 2
		if gap > clear then
			best, clear = spot, gap
		end
	end
	return best
end

local function haul(ring: Ring, core: Types.Core, target: Target)
	local player, root = target.Player, target.Root
	local times = (ring.Times[player] or 0) + 1
	ring.Times[player] = times
	local spot = landing(ring, target)
	local y = core.groundAt(spot.X, ring.Home.Y, spot.Z, 12, 24) or ring.Home.Y
	local now = time()
	root:SetAttribute("HaulFrom", root.Position)
	root:SetAttribute("HaulTo", Vector3.new(spot.X, y + 7, spot.Z))
	root:SetAttribute("HaulAt", now)
	root:SetAttribute("HaulUntil", now + RULES.Haul)
	root:SetAttribute("Invuln", now + RULES.Haul + 0.5)
	Net.event("Notice"):FireClient(player, "No spectators!", "Tip")
	-- La primera vez basta con el susto
	for index = 1, RULES.Pests[math.min(times, #RULES.Pests)] do
		local angle = (index + times * 0.37) * 2.4
		local x, z = spot.X + math.cos(angle) * 13, spot.Z + math.sin(angle) * 13
		local floor = core.groundAt(x, ring.Home.Y, z, 12, 24)
		if floor and math.abs(floor - ring.Home.Y) < 4 then
			local at = Vector3.new(x, floor, z)
			table.insert(ring.Pests, { At = at, When = os.clock() + RULES.Haul + 0.4 })
			core.event("Dig", at, RULES.Haul + 0.4, index > 1)
		end
	end
end

-- En cada paso de la pelea, con el jefe despierto. `greet` = qué hacer con cada trasto recién salido.
function Ring.step(ring: Ring, core: Types.Core, near: { Target }, dt: number, greet: ((Monster) -> ())?)
	local now = os.clock()
	local here: { [Player]: boolean } = {}
	for _, target in near do
		local player = target.Player
		here[player] = true
		if holds(ring, target.Root) then
			ring.Joined[player] = true
			ring.Idle[player] = nil
			count(player, nil)
			continue
		end
		-- A quien solo pasa por ahí, ni entró ni disparó, no se le dice nada
		local shooting = now - (ring.Shot[player] or 0) < 1.5
		if not (ring.Joined[player] or shooting or ring.Idle[player]) or target.Caught then
			continue
		end
		local idle = (ring.Idle[player] or 0) + dt * (if shooting then RULES.Hurry else 1)
		local patience = math.max(RULES.Patience - (ring.Times[player] or 0) * RULES.Less, RULES.Least)
		ring.Idle[player] = idle
		if idle < patience then
			local left = math.ceil(patience - idle)
			count(player, if left <= RULES.Warn then left else nil)
		else
			ring.Idle[player] = nil
			count(player, nil)
			haul(ring, core, target)
		end
	end
	-- Quien se aleja del todo se va de la pelea
	for player in ring.Idle do
		if not here[player] then
			ring.Idle[player] = nil
			count(player, nil)
		end
	end
	for index = #ring.Pests, 1, -1 do
		local pest = ring.Pests[index]
		if now >= pest.When then
			table.remove(ring.Pests, index)
			local minion = core.spawn(RULES.Pest, ring.Boss.Tier, pest.At, {
				Group = ring.Boss.Group,
				Minion = true,
				State = "Alert",
				Scale = RULES.PestScale,
				HealthScale = RULES.PestHealth,
				Worth = 0,
			})
			if minion then
				minion.Home = ring.Home
				minion.Air, minion.AirVelocity = 0.5, 44
				minion.NextAttack = now + 1.4
				if greet then
					greet(minion)
				end
			end
		end
	end
end

-- El jefe cae o se duerme: se olvida de todo el mundo.
function Ring.clear(ring: Ring)
	for player in ring.Idle do
		count(player, nil)
	end
	for _, list in { ring.Idle, ring.Shot, ring.Told, ring.Times } :: { { [Player]: number } } do
		table.clear(list)
	end
	table.clear(ring.Joined)
	table.clear(ring.Pests)
end

return Ring
