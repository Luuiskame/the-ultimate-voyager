-- Maqueta: levanta una isla sin dar a Play, para verla mientras se hace, y avisa de lo que esté mal puesto: casas en
-- cuesta o metidas en un bloque, puertas y rampas tapadas, barriles sin sitio y bichos que no saldrían a su altura.
--
-- Se ejecuta en modo edición: pégalo en la barra de comandos de Studio (o pásalo por execute_luau, en Edit). Usa el código
-- que haya en Studio en ese momento, así que tras cada cambio basta con ejecutarlo otra vez.
-- La isla sale en su sitio de verdad (Center, en RouteConfig). Se elige aquí o con el atributo "VerIsla" de Workspace. Puede
-- haber varias a la vez; con "" se quitan todas: hazlo antes de guardar o publicar, porque el terreno se guardaría.
local SHOW = workspace:GetAttribute("VerIsla") or "Cangrejal"

local storage = game:GetService("ReplicatedStorage")
local serverStorage = game:GetService("ServerStorage")
local Terrain = workspace.Terrain

local all = workspace:FindFirstChild("Maqueta")
if not all then
	all = Instance.new("Folder")
	all.Name = "Maqueta"
	all.Archivable = false
	all.Parent = workspace
end
for _, old in all:GetChildren() do
	-- La Dentadura la levanta El Faro Viejo, en una carpeta aparte y sin terreno
	if SHOW == "" or old.Name == SHOW or SHOW == "FaroViejo" and old.Name == "LaDentadura" then
		local corner, size = old:GetAttribute("Desde"), old:GetAttribute("Medida")
		if corner and size then
			Terrain:FillBlock(CFrame.new(corner + size / 2), size, Enum.Material.Air)
		end
		old:Destroy()
	end
end
if SHOW == "" then
	all:Destroy()
	return "Maqueta quitada"
end

-- `require` recuerda la primera versión de cada módulo: por eso se cargan copias.
local shared = storage.Shared
shared.Name = "SharedEnEspera"
local fresh = shared:Clone()
fresh.Name = "Shared"
fresh.Parent = storage
local world = game:GetService("ServerScriptService").Server.World:Clone()
world.Name = "MundoDeMaqueta"
world.Parent = serverStorage
local loaded, modules = pcall(function()
	local name = if SHOW:match("^Puerto") then "PuertoAlegre" else SHOW
	return {
		Island = require(world.Islands[name]),
		Common = require(world.Islands.Common),
		Build = require(world.Build),
		Terrain = require(world.TerrainBuilder),
		Route = require(fresh.Config.RouteConfig),
	}
end)
fresh:Destroy()
shared.Name = "Shared"
world:Destroy()
if not loaded then
	return "No se pudo cargar: " .. tostring(modules)
end

local stop
for _, item in modules.Route.Stops do
	if item.Id == SHOW then
		stop = item
	end
end
if not stop then
	return "No hay ninguna parada que se llame " .. SHOW
end

local started = os.clock()
local island = modules.Island
local reach = stop.Radius + 44
local folder = Instance.new("Folder")
folder.Name = SHOW
folder:SetAttribute("Desde", stop.Center - Vector3.new(reach + 8, 40, reach + 8))
folder:SetAttribute("Medida", Vector3.new(reach * 2 + 16, 340, reach * 2 + 16))
folder.Parent = all
local refs = { Stop = stop, Folder = folder, Spawns = {}, Shops = {}, Loot = {} }
modules.Terrain.style()
modules.Terrain.island(stop.Center, reach, island.Top, island.height(stop))
local ok, message = xpcall(function()
	if not island.OwnPier then
		modules.Common.pier(stop, folder)
	end
	island.decorate(stop, folder, refs)
end, debug.traceback)

-- Repaso ----------------------------------------------------------------------------------------------------

local notes = {}
local function note(text)
	table.insert(notes, text)
end
local groundY = modules.Build.groundY
local function place(position)
	local spot = position - stop.Center
	return string.format("(%d, %d)", spot.X, spot.Z)
end
-- Lo que choca dentro de una caja, sin contar lo que sea de `own`.
local function inside(frame, size, own)
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { own or Terrain, Terrain }
	for _, part in workspace:GetPartBoundsInBox(frame, size, params) do
		if part:IsDescendantOf(folder) then
			return (if part.Parent == folder then "" else part.Parent.Name .. "/") .. part.Name
		end
	end
	return nil
end

local houses = 0
for _, model in folder:GetDescendants() do
	if not model:IsA("Model") then
		continue
	end
	local first = model:FindFirstChildWhichIsA("BasePart")
	if model.Name == "Cabana" then
		houses += 1
		local base = first.CFrame * CFrame.new(0, 1.5, 0)
		for _, x in { -17, 17 } do
			for _, z in { -13, 13 } do
				local corner = (base * CFrame.new(x, 0, z)).Position
				local ground = groundY(corner.X, corner.Z)
				if not ground or math.abs(ground - corner.Y) > 0.9 then
					note(
						`Casa en cuesta o mal apoyada en {place(corner)}: casa a {math.round(corner.Y)}, suelo a {ground}`
					)
				end
			end
		end
		local intruder = inside(base * CFrame.new(0, 7, 0), Vector3.new(33, 9, 25), model)
		if intruder and not intruder:match("^Muebles") then
			note(`Casa de {place(base.Position)}: dentro hay {intruder}`)
		end
		local blocked = inside(base * CFrame.new(0, 6, -21), Vector3.new(8, 8, 9), model)
		if blocked then
			note(`Casa de {place(base.Position)}: la puerta la tapa {blocked}`)
		end
	elseif model.Name == "Rampa" or model.Name == "Puente" then
		local long, wide = first.Size.Z, first.Size.X
		local top = first.CFrame * CFrame.new(0, first.Size.Y / 2, 0)
		for _, side in { -1, 1 } do
			local tip = (top * CFrame.new(0, 0, side * (long / 2 - 0.8))).Position
			local past = (top * CFrame.new(0, 0, side * (long / 2 + 1.6))).Position
			local ground = groundY(past.X, past.Z)
			local house = inside(CFrame.new(past - Vector3.new(0, 1.4, 0)), Vector3.one * 1.6, model)
			if not house and (not ground or math.abs(ground - tip.Y) > 1.6) then
				note(`{model.Name} suelta en {place(tip)}: acaba a {math.round(tip.Y)} y el suelo está a {ground}`)
			end
		end
		local blocked = inside(top * CFrame.new(0, 4.6, 0), Vector3.new(wide - 3, 6, long - 9), model)
		if blocked then
			note(`{model.Name} de {place(top.Position)}: la corta {blocked}`)
		end
		if math.abs(first.CFrame.LookVector.Y) > 0.56 then
			note(`{model.Name} de {place(top.Position)}: demasiado empinada`)
		end
	end
end

if not island.OwnPier or folder:FindFirstChild("Muelle") then
	for step = 0, 1, 0.1 do
		local spot = stop.PierFrom:Lerp(stop.PierTo, step)
		local ground = groundY(stop.Center.X + spot.X, stop.Center.Z + spot.Y)
		if stop.Kind ~= "City" and ground and ground > 3.6 then
			note(`El muelle se hunde en la arena en ({math.round(spot.X)}, {math.round(spot.Y)}): suelo a {ground}`)
		end
	end
end
for _, fuel in stop.Fuel do
	local spot = modules.Common.spot(stop, fuel.X, fuel.Y)
	local blocked = inside(CFrame.new(spot + Vector3.new(0, 3.4, 0)), Vector3.new(5, 5, 5))
	if spot.Y < 1 or blocked then
		note(`Barril de ({fuel.X}, {fuel.Y}): {blocked or "en el agua"}`)
	end
end
if stop.Chest and not refs.Chest then
	local spot = modules.Common.spot(stop, stop.Chest.At.X, stop.Chest.At.Y)
	local blocked = inside(CFrame.new(spot + Vector3.new(0, 5, 0)), Vector3.new(6, 7, 6))
	if blocked then
		note(`El cofre: encima tiene {blocked}`)
	end
end
for index, group in stop.Monsters do
	local good, total = 0, 0
	local center = groundY(stop.Center.X + group.At.X, stop.Center.Z + group.At.Y)
	local wanted = group.Y or center or 0
	for turn = 0, 11 do
		for _, share in { 0.35, 0.9 } do
			local angle, far = turn / 12 * math.pi * 2, (group.Spread or 0) * share
			local x, z = group.At.X + math.cos(angle) * far, group.At.Y + math.sin(angle) * far
			local ground = groundY(stop.Center.X + x, stop.Center.Z + z)
			total += 1
			if ground and ground > 1 and math.abs(ground - wanted) < 5 then
				good += 1
			end
		end
	end
	if good / total < 0.55 then
		local where = `({group.At.X}, {group.At.Y})`
		note(
			`Bichos {index} ({group.Species}) en {where}: altura {math.round(wanted)}, vale el {math.round(
				good / total * 100
			)} %`
		)
	end
end

local parts, glows, lights = 0, 0, 0
for _, item in folder:GetDescendants() do
	if item:IsA("BasePart") then
		parts += 1
		glows += if item.Material == Enum.Material.Neon then 1 else 0
	elseif item:IsA("Light") then
		lights += 1
	end
end
local loot = 0
for _, house in refs.Loot do
	loot += #house
end
if not ok then
	note("ERROR: " .. tostring(message))
end
return string.format(
	"%s (%s) en %s, radio %d: %d piezas, %d que brillan, %d luces, %d casas, %d sitios de botín, %.1f s\n%s",
	stop.Name,
	stop.Id,
	tostring(stop.Center),
	stop.Radius,
	parts,
	glows,
	lights,
	houses,
	loot,
	os.clock() - started,
	if #notes == 0 then "Todo en su sitio" else table.concat(notes, "\n")
)
