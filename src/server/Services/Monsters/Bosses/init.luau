--!strict
-- Los jefes con guion (todos menos La Viuda Coronada). Cada uno es un archivo de esta carpeta que devuelve su Plan
-- (Monsters/Fight). Sus números están en shared/Config/BossConfig y su dibujo, en client/View/Bosses.
local Fight = require(script.Parent.Fight)
local Types = require(script.Parent.Types)

type Monster = Types.Monster
type Target = Types.Target

-- Behavior de su especie (MonsterConfig) -> su plan
local PLANS: { [string]: Fight.Plan } = {
	Angler = require(script.Pescador),
	Coach = require(script.Entrenador),
	Bather = require(script.Banista),
	Seamstress = require(script.Costurera),
	Diva = require(script.Diva),
	Tenant = require(script.Inquilino),
	Maestro = require(script.Chasquido),
	Blanket = require(script.Manta),
	Magician = require(script.Pulpini),
	Lantern = require(script.Farolero),
	Smith = require(script.Forjamares),
	Leviathan = require(script.Tragamares),
	Puppeteer = require(script.Piojeza),
}

local core: Types.Core = nil :: any

local Bosses = {}

function Bosses.attach(monsters: Types.Core)
	core = monsters
end

function Bosses.has(m: Monster): boolean
	return PLANS[m.Def.Behavior] ~= nil
end

-- Su pelea, o nil si es un bicho de los de siempre.
function Bosses.of(m: Monster): Fight.Fight?
	local plan = PLANS[m.Def.Behavior]
	if not plan then
		return nil
	end
	local fight = m.Memory.Fight :: Fight.Fight?
	if not fight then
		local created = Fight.new(m, core, plan)
		m.Memory.Fight = created
		return created
	end
	return fight
end

function Bosses.step(m: Monster, targets: { Target }, dt: number)
	local fight = Bosses.of(m)
	if fight then
		fight:step(targets, dt)
	end
end

return Bosses
