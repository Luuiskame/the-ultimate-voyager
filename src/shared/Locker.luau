--!strict
-- La taquilla de cada quien, tal como la ve todo el mundo: qué auras y skins tiene, cuáles lleva puestas y qué enseña
-- sobre la cabeza. Aquí solo se lee; quien la llena y la guarda es server/Services/Lockers.
--
-- Lo que tiene va en atributos de player.Locker ("Has_<Id>"). Lo que lleva puesto, en atributos del propio jugador, que es
-- donde lo miran los dibujos: "Aura", "Skin_<arma>", "Show" (qué enseña), "Rank" (su puesto en el Top 10) y "Crown".
local CosmeticConfig = require(script.Parent.Config.CosmeticConfig)

export type Show = "Top" | "Crown" | "None"

local Locker = {}

Locker.NAME = "Locker"
Locker.SHOWS = { "Top", "Crown", "None" } :: { Show }

function Locker.folder(player: Player): Instance?
	return player:FindFirstChild(Locker.NAME)
end

-- Un número de la taquilla (Claims, Day, Seconds, Hours).
function Locker.number(player: Player, name: string): number
	local folder = Locker.folder(player)
	local value = folder and folder:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- ¿Se ha podido leer ya lo que tenía guardado?
function Locker.ready(player: Player): boolean
	local folder = Locker.folder(player)
	return folder ~= nil and folder:GetAttribute("Ready") == true
end

-- La ganó o la pagó.
function Locker.has(player: Player, id: string): boolean
	local folder = Locker.folder(player)
	return folder ~= nil and folder:GetAttribute("Has_" .. id) == true
end

-- La puede llevar: es suya, o es quien creó el juego.
function Locker.owns(player: Player, id: string): boolean
	return Locker.has(player, id) or player:GetAttribute("Owner") == true
end

function Locker.wears(player: Player, id: string): boolean
	local item = CosmeticConfig.Items[id]
	if not item then
		return false
	end
	return player:GetAttribute(if item.Weapon then "Skin_" .. item.Weapon else "Aura") == id
end

-- Qué lleva sobre la cabeza: su puesto en el Top 10, su corona (cuál) o nada. Si no dice otra cosa, lo mejor que tenga.
function Locker.above(player: Player): (number?, string?)
	local show, rank, crown = player:GetAttribute("Show"), player:GetAttribute("Rank"), player:GetAttribute("Crown")
	if show == "None" then
		return nil, nil
	elseif type(rank) == "number" and show ~= "Crown" then
		return rank, nil
	end
	return nil, if type(crown) == "string" then crown else nil
end

-- Entre qué puede elegir para enseñar. Vacía, si no ha ganado ni puesto ni corona.
function Locker.shows(player: Player): { Show }
	local list: { Show } = {}
	for _, show in Locker.SHOWS do
		local has = if show == "Top"
			then player:GetAttribute("Rank") ~= nil
			elseif show == "Crown" then player:GetAttribute("Crown") ~= nil
			else #list > 0
		if has then
			table.insert(list, show)
		end
	end
	return list
end

-- Lo que enseña ahora mismo.
function Locker.showing(player: Player): Show
	local rank, crown = Locker.above(player)
	return if rank then "Top" elseif crown then "Crown" else "None"
end

-- Cómo se le llama en los ajustes y en la taquilla.
function Locker.showName(player: Player, show: Show): string
	return if show == "Top" then `TOP {player:GetAttribute("Rank")}` elseif show == "Crown" then "crown" else "nothing"
end

return Locker
