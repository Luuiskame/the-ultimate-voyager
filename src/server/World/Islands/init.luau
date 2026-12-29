--!strict
-- Las islas de la ruta. Cada una es un módulo hijo: cuenta en tablas qué lleva y dónde (Layout), y pone aparte lo que
-- solo tiene ella. Las piezas son las de World/Village y World/Kit.
--
-- Para añadir una: entrada en RouteConfig.Stops y un módulo aquí con el mismo Id. Se ve sin dar a Play con
-- tools/isla.luau, que además avisa de lo que quede mal puesto.
--
-- Para reemplazar una por un mapa hecho a mano: pon un Model con su Id en Assets/Islas, colocado en
-- sus coordenadas reales (Center de RouteConfig, agua en Y = 0). Trae su propio suelo; el muelle lo
-- pone el juego, salvo que dentro haya algo llamado "Muelle". Donde haya una pieza llamada "Botin"
-- aparecerá botín; las que estén en el mismo Model cuentan como una casa (la primera, siempre monedas).
-- Otras piezas que se buscan por nombre:
--   IslaBrisa:    "Campana", "LuzFaro" (lo que se traga el jefe) y "Aparicion" (una o varias).
--                 Opcional: "Plaza" (donde aparecen los cangrejos del comienzo)
--   PuertoAlegre y los demás puertos: "Aparicion" y "Mostrador_armeria", "Mostrador_enfermeria", etc. (Id de ShopConfig)
-- Si falta algo imprescindible, avisa en la consola y se usa la isla genérica. FaroViejo no se puede reemplazar: la batalla
-- final depende de sus rocas, sus hilos y su botiquín.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local Build = require(script.Parent.Build)
local Common = require(script.Common)
local T = require(script.Parent.TerrainBuilder)

type Stop = RouteConfig.Stop
export type Refs = Common.Refs

local generic: { [string]: Common.Island } = {
	IslaBrisa = require(script.IslaBrisa),
	Cangrejal = require(script.Cangrejal),
	SelvaRebote = require(script.SelvaRebote),
	Volcancito = require(script.Volcancito),
	PuertoAlegre = require(script.PuertoAlegre),
	Isla4 = require(script.Isla4),
	Isla5 = require(script.Isla5),
	Isla6 = require(script.Isla6),
	Isla7 = require(script.Isla7),
	Isla8 = require(script.Isla8),
	Isla9 = require(script.Isla9),
	Isla10 = require(script.Isla10),
	Isla11 = require(script.Isla11),
	Isla12 = require(script.Isla12),
	-- Iguales que la primera ciudad, cada una con su propio cartel.
	Puerto2 = require(script.PuertoAlegre),
	Puerto3 = require(script.PuertoAlegre),
	Puerto4 = require(script.PuertoAlegre),
	FaroViejo = require(script.FaroViejo),
}

-- Agua alrededor de la isla que también se esculpe, para que la playa entre suave en el mar.
local SHELF = 44

local REQUIRED: { [string]: { string } } = {
	Start = { "Campana", "LuzFaro", "Aparicion" },
	Island = {},
	City = { "Aparicion" },
}

local Islands = {}

local function custom(stop: Stop): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild("Islas")
	local found = library and library:FindFirstChild(stop.Id)
	if not found or not found:IsA("Model") then
		return nil
	elseif stop.Kind == "Final" then
		warn(`[Islas] {stop.Id} no se puede cambiar por un modelo: la batalla final depende de lo que hay en ella`)
		return nil
	end
	for _, name in REQUIRED[stop.Kind] do
		local part = found:FindFirstChild(name, true)
		if not part or not part:IsA("BasePart") then
			warn(`[Islas] A {stop.Id} le falta una pieza llamada "{name}": uso la isla genérica`)
			return nil
		end
	end
	return found
end

local function adopt(stop: Stop, source: Model, folder: Folder, refs: Refs)
	local model = source:Clone()
	local houses: { [Instance]: { Vector3 } } = {}
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		part.Anchored = true
		local shopId = string.match(part.Name, "^Mostrador_(%w+)$")
		if part.Name == "Aparicion" then
			table.insert(refs.Spawns, part.CFrame * CFrame.new(0, part.Size.Y / 2 + 0.4, 0))
		elseif part.Name == "Campana" and stop.Kind == "Start" then
			Common.addBell(refs, part)
		elseif part.Name == "LuzFaro" then
			refs.Tower = part.Position
		elseif part.Name == "Plaza" then
			refs.Plaza = part.Position
		elseif part.Name == "Botin" then
			local house = part.Parent :: Instance
			if not houses[house] then
				houses[house] = {}
				table.insert(refs.Loot, houses[house])
			end
			table.insert(houses[house], part.Position - Vector3.new(0, part.Size.Y / 2, 0))
		elseif shopId and ShopConfig.Shops[shopId] then
			Common.addShop(refs, shopId, part)
		end
	end
	refs.Plaza = refs.Plaza or if refs.Spawns[1] then refs.Spawns[1].Position else stop.Center
	model.Parent = folder
	Build.solidGround(model)
	if not model:FindFirstChild("Muelle", true) then
		Common.pier(stop, folder)
	end
end

function Islands.build(stop: Stop, map: Instance): Refs
	local folder = Instance.new("Folder")
	folder.Name = stop.Id
	folder.Parent = map
	local refs: Refs = { Stop = stop, Folder = folder, Spawns = {}, Shops = {}, Loot = {} }

	local source = custom(stop)
	if source then
		adopt(stop, source, folder, refs)
		return refs
	end

	local island = generic[stop.Id]
	T.island(stop.Center, stop.Radius + SHELF, island.Top, island.height(stop))
	if not island.OwnPier then
		Common.pier(stop, folder)
	end
	island.decorate(stop, folder, refs)
	return refs
end

return Islands
