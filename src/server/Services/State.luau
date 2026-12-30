--!strict
-- Estado de la partida que todos los clientes pueden leer (atributos en ReplicatedStorage.State).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)

local State = {}

local folder = Instance.new("Folder")
folder.Name = GameConfig.Folders.State
State.Folder = folder

local function child(name: string): Folder
	local created = Instance.new("Folder")
	created.Name = name
	created.Parent = folder
	return created
end

State.Monsters = child(GameConfig.Folders.Monsters)
State.Crews = child("Crews")
State.Shared = child("Shared") -- compras en grupo: cuánto lleva aportado la tripulación
State.Drops = child("Drops") -- cosas soltadas en el suelo o en cubierta (Services/Items)

folder:SetAttribute("Phase", "Lobby") -- Lobby | Voyage | End
folder:SetAttribute("Stage", "")
folder:SetAttribute("Music", "Lobby")

-- Los atributos de texto no pasan de 50 caracteres: lo largo va en un StringValue.
local objective = Instance.new("StringValue")
objective.Name = "Objective"
objective.Parent = folder

-- El camino de luz hasta Su Piojeza, punto a punto: "x y z;x y z..." (client/View/TrailView). Vacío = no hay.
local trail = Instance.new("StringValue")
trail.Name = "Trail"
trail.Parent = folder

folder.Parent = ReplicatedStorage

function State.set(name: string, value: any)
	folder:SetAttribute(name, value)
end

function State.get(name: string): any
	return folder:GetAttribute(name)
end

-- `prey` = una especie de bicho: la flecha se pone roja y señala, a cada quien, el que tenga más cerca (client/Ui/AimUi).
-- `marker` queda para quien aún no los vea.
function State.objective(text: string, marker: Vector3?, onBoat: boolean?, prey: string?)
	objective.Value = text
	folder:SetAttribute("Marker", marker)
	folder:SetAttribute("MarkerBoat", onBoat == true) -- marker es local al barco
	folder:SetAttribute("MarkerPrey", prey)
end

function State.trail(points: { Vector3 })
	local list: { string } = {}
	for _, spot in points do
		table.insert(list, string.format("%.0f %.1f %.0f", spot.X, spot.Y, spot.Z))
	end
	trail.Value = table.concat(list, ";")
end

function State.notice(player: Player, text: string, style: string?)
	Net.event("Notice"):FireClient(player, text, style or "Info")
end

function State.noticeAll(players: { Player }, text: string, style: string?)
	for _, player in players do
		State.notice(player, text, style)
	end
end

return State
