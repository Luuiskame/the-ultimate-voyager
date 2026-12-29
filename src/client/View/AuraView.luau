--!strict
-- Quién lleva un aura y cuándo se ve. Qué aura, lo dice el atributo "Aura" (server/Services/Lockers); cómo es y cómo se mueve
-- cada una, View/Auras.
--
-- Para que no pese en un móvil: solo se dibujan las que se tienen cerca, todas las piezas de todas se mueven con una sola
-- llamada, y las de quien está quieto y lejos, no en todos los cuadros. Y para que no estorbe: la propia se recoge si la cámara
-- se pega a la espalda.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Input = require(script.Parent.Parent.Controllers.Input)
local Auras = require(script.Parent.Auras)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig
type Worn = {
	Aura: Auras.Aura,
	Stage: Auras.Stage,
	Shown: boolean,
	Count: number, -- cuadros desde que existe
	Owed: number, -- tiempo que lleva sin moverse
}
type Stand = {
	Id: string,
	Feet: CFrame,
	Scale: number,
	Dummy: { BasePart }, -- el maniquí, y dónde va cada pieza respecto a sus pies
	Rests: { CFrame },
	Worn: Worn?,
}
type Choice = { Key: any, Far: number }

local SIGHT = 120 -- a cuántos studs de la cámara dejan de dibujarse
local MOST, MOST_TOUCH = 12, 7 -- y cuántas a la vez, además de la propia
local SIGHT_STAND = 75 -- las de los maniquíes, desde más cerca: que no le quiten el sitio a la de nadie
local FULL, HALF = 35, 70 -- quietas, más allá de FULL se mueven en uno de cada dos cuadros, y más allá de HALF, en uno de cada tres
local CLOSE = 5.5 -- con la cámara más cerca que esto, la propia se recoge
local LEVEL = RouteConfig.WaterLevel
local UP = Vector3.yAxis
local SPIN = 0.4 -- lo que gira un maniquí, en radianes por segundo

local worn: { [Player]: Worn } = {}
local stands: { Stand } = {}
local near: { [any]: boolean } = {} -- quién está entre los más cercanos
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
	return {
		Aura = aura,
		Shown = false,
		Count = 0,
		Owed = 0,
		Stage = {
			Feet = Vector3.zero,
			Turn = CFrame.identity,
			Shoulder = Vector3.zero,
			Drag = Vector3.zero,
			Pace = 0,
			Rest = 0,
			Age = 0,
			Now = 0,
			Dt = 0,
		},
	}
end

local function drop(player: Player)
	local item = worn[player]
	if item then
		worn[player] = nil
		item.Aura.Folder:Destroy()
	end
end

-- La enseña o la recoge. Al volver a salir, se abre otra vez desde dentro.
local function show(item: Worn, on: boolean)
	if item.Shown == on then
		return
	end
	item.Shown = on
	item.Stage.Age = 0
	for _, extra in item.Aura.Lively do
		extra.Enabled = on
		if on and extra:IsA("Trail") then
			extra:Clear()
		end
	end
	if not on then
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

-- Dónde está, cuánto corre y cuánto lleva quieto. Devuelve false si ahora mismo no se tiene que ver.
local function follow(rig: Rig, stage: Auras.Stage, dt: number, eye: Vector3): boolean
	local root = rig.Root
	local feet = root.Position - UP * (rig.Humanoid.HipHeight + root.Size.Y / 2)
	if rig.Humanoid:GetState() == Enum.HumanoidStateType.Swimming then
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
	local busy = speed > 1.5 or math.abs(velocity.Y) > 4 or (held ~= nil and held.Ready > 0.1)
	stage.Rest = if busy then 0 else stage.Rest + dt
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
	local list: { Choice } = {}
	for player, rig in Rigs.All do
		if wanted(player) then
			local far = if rig.IsLocal then 0 else (rig.Root.Position - eye).Magnitude
			table.insert(list, { Key = player, Far = far })
		end
	end
	for _, stand in stands do
		local far = (stand.Feet.Position - eye).Magnitude
		if far < SIGHT_STAND then
			table.insert(list, { Key = stand, Far = far })
		end
	end
	table.sort(list, function(a: Choice, b: Choice)
		return a.Far < b.Far
	end)
	for index = 1, math.min(#list, (if Input.isTouch() then MOST_TOUCH else MOST) + 1) do
		if list[index].Far < SIGHT then
			near[list[index].Key] = true
		end
	end
end

-- En los escaparates de la tienda del lobby: la lleva puesta Mopsy, una fregona, que da vueltas despacio.
function AuraView.stand(feet: CFrame, id: string, scale: number)
	local stand: Stand = { Id = id, Feet = feet, Scale = scale, Dummy = {}, Rests = {}, Worn = nil }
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
		end
		table.clear(parts)
		table.clear(frames)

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
				local made = create(id)
				if not made then
					continue
				end
				worn[player], item = made, made
				if rig.IsLocal then
					Fx.ring(rig.Root.Position - UP * 2, 0.6, 5, Color3.fromRGB(255, 232, 190), 0.35, 0.8)
				end
			end
			local owed = due(item, if rig.IsLocal then 0 else (rig.Root.Position - eye).Magnitude, dt)
			if owed then
				local seen = follow(rig, item.Stage, owed, eye)
				show(item, seen)
				if seen then
					draw(item, owed)
				end
			end
		end
		for _, stand in stands do
			local item = stand.Worn or (if near[stand] then create(stand.Id, stand.Scale) else nil)
			if not item then
				continue
			end
			stand.Worn = item
			show(item, near[stand] == true)
			local owed = if item.Shown then due(item, (stand.Feet.Position - eye).Magnitude, dt) else nil
			if owed then
				local stage, turned = item.Stage, stand.Feet * CFrame.Angles(0, now * SPIN % (math.pi * 2), 0)
				stage.Feet, stage.Turn = turned.Position, turned.Rotation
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
