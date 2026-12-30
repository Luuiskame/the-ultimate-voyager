--!strict
-- Quién lleva un aura y cuándo se ve. Qué aura, lo dice el atributo "Aura" (server/Services/Lockers); cómo es y cómo se mueve
-- cada una, View/Auras.
--
-- Para que no pese en un móvil: solo se dibujan las que se tienen cerca, con sus luces y partículas más cerca todavía; todas las
-- piezas de todas se mueven con una sola llamada, y las de quien está quieto y lejos, no en todos los cuadros. Y para que no
-- estorbe: al pelear, lo alto se agacha. La propia, además, con un jefe despierto delante, y se recoge si la cámara se le pega.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Input = require(script.Parent.Parent.Controllers.Input)
local Auras = require(script.Parent.Auras)
local Make = require(script.Parent.Make)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig
type Worn = {
	Aura: Auras.Aura,
	Stage: Auras.Stage,
	Shown: boolean,
	Fine: boolean, -- ¿lleva encendido lo fino?
	Seen: boolean, -- ¿ha salido ya alguna vez?
	Count: number, -- cuadros desde que existe
	Owed: number, -- tiempo que lleva sin moverse
	Marks: { [string]: any }, -- los contadores de saltos y dashes, para notar los nuevos
	Fights: number, -- cuándo peleó por última vez
}
type Stand = {
	Id: string,
	Feet: CFrame,
	Scale: number,
	Sight: number?, -- desde dónde se ve, si no es desde tan lejos como las de la entrada
	Dummy: { BasePart }, -- el maniquí, y dónde va cada pieza respecto a sus pies
	Rests: { CFrame },
	Worn: Worn?,
}
type Choice = { Key: any, Far: number }

local SIGHT = 120 -- a cuántos studs de la cámara dejan de dibujarse
local SIGHT_STAND, SIGHT_STAND_TOUCH = 160, 95 -- las de los maniquíes, desde la llegada al lobby: son el reclamo de la tienda
local MOST, MOST_TOUCH = 12, 6 -- y cuántas a la vez, además de la propia: las más cercanas
local FULL, HALF = 35, 70 -- quietas, más allá de FULL se mueven en uno de cada dos cuadros, y más allá de HALF, en uno de cada tres
local FINE, FINE_TOUCH = 60, 38 -- hasta dónde llevan lo fino: luces, partículas y el viento de la tormenta (Stage.Fine)
local CLOSE = 5.5 -- con la cámara más cerca que esto, la propia se recoge
local CALM = 1.6 -- lo que tarda en volver a levantarse lo alto después de pelear
local FALL = 14 -- hasta dónde se busca el suelo debajo de quien salta
local LEVEL = RouteConfig.WaterLevel
local UP = Vector3.yAxis
local SPIN = 0.4 -- lo que gira un maniquí, en radianes por segundo

local worn: { [Player]: Worn } = {}
local stands: { Stand } = {}
local near: { [any]: boolean } = {} -- quién está entre los más cercanos
local foes: { { Home: Vector3?, Reach: number } } = {} -- los jefes despiertos y hasta dónde se pelea con cada uno
local trial: { Id: string, Until: number }? = nil
local localPlayer = Players.LocalPlayer

local AuraView = {}

local function create(id: string, scale: number?): Worn?
	local folder = Instance.new("Folder")
	folder.Name = "Aura"
	folder.Parent = Make.Folder
	local aura = Auras.create(id, folder, true, scale)
	if not aura then
		folder:Destroy()
		return nil
	end
	for _, item in aura.Lively do
		item.Enabled = false
	end
	for _, item in aura.Fine do
		item.Enabled = false
	end
	return {
		Aura = aura,
		Shown = false,
		Fine = false,
		Seen = false,
		Count = 0,
		Owed = 0,
		Marks = {},
		Fights = -99,
		Stage = Auras.stage(),
	}
end

local function drop(player: Player)
	local item = worn[player]
	if item then
		worn[player] = nil
		item.Aura.Folder:Destroy()
	end
end

-- Lo fino, solo de cerca.
local function refine(item: Worn, far: number)
	local on = item.Shown and far < (if Input.isTouch() then FINE_TOUCH else FINE)
	if item.Fine ~= on then
		item.Fine, item.Stage.Fine = on, on
		for _, extra in item.Aura.Fine do
			extra.Enabled = on
		end
	end
end

-- La enseña o la recoge. Al volver a salir, se abre otra vez desde dentro.
local function show(item: Worn, on: boolean)
	if item.Shown == on then
		return
	end
	item.Shown = on
	item.Count = -1 -- se coloca en este mismo cuadro: si no, sus estelas unirían donde se guarda con donde sale
	item.Stage.Age = 0
	item.Stage.First = on and not item.Seen
	item.Seen = item.Seen or on
	for _, extra in item.Aura.Lively do
		extra.Enabled = on
		if on and extra:IsA("Trail") then
			extra:Clear()
		end
	end
	if not on then
		refine(item, 0)
		for _, part in item.Aura.Parts do
			part.CFrame = Auras.PARKED
		end
	end
end

-- Qué aura lleva alguien ahora mismo, contando la que se está probando en la tienda.
local function wanted(player: Player): string?
	local try = trial
	if try and player == localPlayer then
		if os.clock() < try.Until then
			return try.Id
		end
		trial = nil
	end
	local id = player:GetAttribute("Aura")
	return if type(id) == "string" then id else nil
end

-- ¿Ha subido este contador desde la última vez? (Los pone la simulación: ver shared/Simulation/MovementSim.)
local function rose(item: Worn, root: BasePart, name: string): boolean
	local count = root:GetAttribute(name) or 0
	local before = item.Marks[name]
	item.Marks[name] = count
	return before ~= nil and before ~= count
end

-- El suelo que tiene debajo, con su cuesta. Se acerca poco a poco: así no da saltos en las escaleras.
local function footing(stage: Auras.Stage, feet: Vector3, afloat: boolean, dt: number)
	local hit = if afloat then nil else Workspace:Raycast(feet + UP * 2.5, UP * -(FALL + 2.5), SimWorld.groundParams)
	local normal = if hit and hit.Normal.Y > 0.6 then hit.Normal else UP
	local height = if hit then hit.Position.Y elseif afloat then feet.Y else feet.Y - FALL
	-- De cara al norte del mundo, tumbado en la cuesta
	local goal = CFrame.fromMatrix(Vector3.zero, normal:Cross(Vector3.zAxis).Unit, normal)
	local before = stage.Floor
	local far = math.abs(before.Y - height) > 5 or (before.Position - feet).Magnitude > 30
	local pull = if far then 1 else 1 - math.exp(-20 * dt)
	local tilt = if far then goal else before.Rotation:Lerp(goal, 1 - math.exp(-12 * dt))
	stage.Floor = CFrame.new(feet.X, before.Y + (height - before.Y) * pull, feet.Z) * tilt
end

-- Los jefes que están despiertos. El del mar no tiene corro: cuenta desde cualquier sitio.
local function scout()
	table.clear(foes)
	local state = ReplicatedStorage:FindFirstChild("State")
	local monsters = state and state:FindFirstChild("Monsters")
	for _, holder in if monsters then monsters:GetChildren() else {} do
		if holder:GetAttribute("Elite") == true and holder:GetAttribute("Awake") == true then
			local edge, home = holder:GetAttribute("Edge"), holder:GetAttribute("Home")
			local ring = type(edge) == "number" and typeof(home) == "Vector3"
			table.insert(foes, { Home = if ring then home else nil, Reach = if ring then edge + 30 else 0 })
		end
	end
end

-- ¿Tiene un jefe despierto delante quien mira? Entonces la suya, que queda justo en medio, es como si ya peleara.
local function threatened(position: Vector3): boolean
	for _, foe in foes do
		if not foe.Home or (foe.Home - position).Magnitude < foe.Reach then
			return true
		end
	end
	return false
end

-- Dónde está, cuánto corre y cuánto lleva quieto. Devuelve false si ahora mismo no se tiene que ver.
local function follow(rig: Rig, item: Worn, dt: number, eye: Vector3): boolean
	local root, stage = rig.Root, item.Stage
	local feet = root.Position - UP * (rig.Humanoid.HipHeight + root.Size.Y / 2)
	local afloat = rig.Humanoid:GetState() == Enum.HumanoidStateType.Swimming
	if afloat then
		if root.Position.Y < LEVEL - 4 then
			return false -- bucea
		end
		feet = Vector3.new(feet.X, LEVEL - 0.3, feet.Z) -- nadando, va sobre el agua
	end
	if rig.IsLocal and (eye - root.Position).Magnitude < CLOSE then
		return false
	end
	local velocity = Rigs.velocity(rig)
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local lag = Vector3.new(velocity.X * 0.03, math.clamp(velocity.Y * 0.02, -0.7, 0.7), velocity.Z * 0.03)
	lag = if lag.Magnitude > 1.3 then lag.Unit * 1.3 else lag
	stage.Drag = stage.Drag:Lerp(-lag, 1 - math.exp(-7 * dt))
	stage.Pace += (math.clamp(speed / 22, 0, 1) - stage.Pace) * (1 - math.exp(-6 * dt))
	local held = rig.Data.Held
	local tense = rig.IsLocal and threatened(root.Position)
	local busy = tense or speed > 1.5 or math.abs(velocity.Y) > 4 or (held ~= nil and held.Ready > 0.1)
	stage.Rest = if busy then 0 else stage.Rest + dt
	-- Peleando, lo alto se agacha. En la propia, también al moverse: que no tape por dónde se va
	local now = os.clock()
	local struck = rig.Data.StruckAt
	if tense or (held ~= nil and held.Ready > 0.1) or (struck and now - struck < CALM) then
		item.Fights = now
	end
	local fighting = now - item.Fights < CALM
	local grand = if fighting then 0 elseif rig.IsLocal then 1 - 0.55 * stage.Pace else 1
	stage.Grand += (grand - stage.Grand) * (1 - math.exp(-4 * dt))
	stage.Fight += ((if fighting then 1 else 0) - stage.Fight) * (1 - math.exp(-5 * dt))
	stage.Struck = if struck then now - struck else 99
	stage.Landed = if rose(item, root, "LandSeq") then 0 else stage.Landed + dt
	stage.Dashed = if rose(item, root, "DashSeq") then 0 else stage.Dashed + dt
	stage.Own, stage.Eye, stage.Aboard = rig.IsLocal, eye, root:GetAttribute("OnBoat") == true
	footing(stage, feet, afloat, dt)
	local _, yaw = root.CFrame:ToOrientation()
	stage.Turn = CFrame.Angles(0, yaw, 0)
	stage.Shoulder = root.CFrame:PointToWorldSpace(rig.LeftShoulder)
	stage.Feet = feet
	return true
end

-- ¿Le toca moverse en este cuadro? Si es que sí, cuánto tiempo ha pasado desde la última vez.
local function due(item: Worn, far: number, dt: number): number?
	local every = if far < FULL or item.Stage.Pace > 0.05 then 1 elseif far < HALF then 2 else 3
	item.Count += 1
	item.Owed += dt
	if item.Count % every ~= 0 then
		return nil
	end
	local owed = item.Owed
	item.Owed = 0
	return owed
end

-- Los más cercanos a la cámara. No hace falta mirarlo en cada cuadro.
local function choose(eye: Vector3)
	table.clear(near)
	local touch = Input.isTouch()
	local list: { Choice } = {}
	local function add(key: any, far: number, sight: number)
		if far < sight then
			table.insert(list, { Key = key, Far = far })
		end
	end
	for player, rig in Rigs.All do
		if wanted(player) then
			add(player, if rig.IsLocal then 0 else (rig.Root.Position - eye).Magnitude, SIGHT)
		end
	end
	for _, stand in stands do
		local sight = stand.Sight or if touch then SIGHT_STAND_TOUCH else SIGHT_STAND
		add(stand, (stand.Feet.Position - eye).Magnitude, sight)
	end
	table.sort(list, function(a: Choice, b: Choice)
		return a.Far < b.Far
	end)
	for index = 1, math.min(#list, (if touch then MOST_TOUCH else MOST) + 1) do
		near[list[index].Key] = true
	end
end

-- En la tienda del lobby: la lleva puesta Mopsy, una fregona, que da vueltas despacio.
function AuraView.stand(feet: CFrame, id: string, scale: number, sight: number?)
	for _, other in stands do
		if other.Id == id and (other.Feet.Position - feet.Position).Magnitude < 1 then
			return -- su marca se fue de lejos y ha vuelto a cargarse: ya está puesto
		end
	end
	local stand: Stand = { Id = id, Feet = feet, Scale = scale, Sight = sight, Dummy = {}, Rests = {}, Worn = nil }
	local source = Make.asset("Auras", "maniqui")
	if source then
		local dummy = source:Clone()
		dummy:ScaleTo(scale)
		dummy:PivotTo(feet)
		for _, part in dummy:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
				table.insert(stand.Dummy, part)
				table.insert(stand.Rests, feet:Inverse() * part.CFrame)
			end
		end
		dummy.Parent = Make.Folder
	end
	table.insert(stands, stand)
end

-- Se la prueba un rato quien mira la tienda. Solo la ve en su pantalla. Con nil, se la quita.
function AuraView.try(id: string?, seconds: number)
	trial = if id then { Id = id, Until = os.clock() + seconds } else nil
end

function AuraView.trying(): string?
	return if trial then trial.Id else nil
end

function AuraView.start()
	table.insert(Rigs.Removed, function(rig: Rig)
		drop(rig.Player)
	end)
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local chosen = 0
	RunService:BindToRenderStep("Auras", Enum.RenderPriority.Camera.Value + 6, function(dt)
		local now = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		if now - chosen > 0.3 then
			chosen = now
			choose(eye)
			scout()
		end
		table.clear(parts)
		table.clear(frames)
		local busy = false -- como mucho se crea una en cada cuadro: todas a la vez darían un tirón

		local function draw(item: Worn, owed: number)
			local stage, aura = item.Stage, item.Aura
			stage.Now, stage.Dt = now, owed
			stage.Age += owed
			aura.Step(stage)
			table.move(aura.Parts, 1, #aura.Parts, #parts + 1, parts)
			table.move(aura.Frames, 1, #aura.Frames, #frames + 1, frames)
		end

		for player, rig in Rigs.All do
			local id = wanted(player)
			local item = worn[player]
			if item and item.Aura.Id ~= id then
				drop(player)
				item = nil :: any
			end
			if not id or not near[player] then
				if item then
					show(item, false)
				end
				continue
			end
			if not item then
				local made = if busy then nil else create(id)
				if not made then
					continue
				end
				busy = true
				worn[player], item = made, made
			end
			local owed = due(item, if rig.IsLocal then 0 else (rig.Root.Position - eye).Magnitude, dt)
			if owed then
				local seen = follow(rig, item, owed, eye)
				show(item, seen)
				refine(item, (rig.Root.Position - eye).Magnitude)
				if seen then
					draw(item, owed)
				end
			end
		end
		for _, stand in stands do
			local item = stand.Worn
			if not item and near[stand] and not busy then
				item = create(stand.Id, stand.Scale)
				busy = item ~= nil
			end
			if not item then
				continue
			end
			stand.Worn = item
			show(item, near[stand] == true)
			local far = (stand.Feet.Position - eye).Magnitude
			refine(item, far)
			local owed = if item.Shown then due(item, far, dt) else nil
			if owed then
				local stage, turned = item.Stage, stand.Feet * CFrame.Angles(0, now * SPIN % (math.pi * 2), 0)
				stage.Feet, stage.Turn, stage.Eye = turned.Position, turned.Rotation, eye
				stage.Floor = stand.Feet
				stage.Shoulder = turned:PointToWorldSpace(Vector3.new(-1, 3.5, 0))
				stage.Rest += owed
				draw(item, owed)
				for index, part in stand.Dummy do
					table.insert(parts, part)
					table.insert(frames, turned * stand.Rests[index])
				end
			end
		end
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return AuraView
