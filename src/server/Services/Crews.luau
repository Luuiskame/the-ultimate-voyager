--!strict
-- Tripulaciones en el lobby: te paras en un muelle y ya eres parte del grupo.
-- El primero en llegar es capitán: elige cuántos caben (1-6) y da la orden de zarpar.
--
-- El lobby es de todos, pero al zarpar cada tripulación se va sola a su propio servidor (Travel).
-- El muelle queda libre al momento para el siguiente grupo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local World = require(script.Parent.Parent.World)
local Profiles = require(script.Parent.Profiles)
local Spawner = require(script.Parent.Spawner)
local State = require(script.Parent.State)
local Travel = require(script.Parent.Travel)
local Voyage = require(script.Parent.Voyage)

type Crew = {
	Id: number,
	Holder: Configuration,
	List: StringValue, -- ids separados por comas (no cabe en un atributo)
	Members: { Player },
	Size: number,
	Countdown: number?, -- reloj en el que zarpa
	Pad: any,
}

local Crews = {}
local crews: { Crew } = {}

local function launch(members: { Player }, size: number)
	if Travel.Role == "Lobby" then
		if Travel.sail(members, size) or not RunService:IsStudio() then
			return
		end
		-- Studio no dejó cambiar de servidor: desde aquí, los viajes corren en este mismo.
		Travel.setRole("Both")
		task.spawn(World.route, nil)
	end
	if Voyage.Active then
		State.noticeAll(
			members,
			"En esta prueba local solo cabe un viaje a la vez. Publicado, cada tripulación tiene su propio mar",
			"Error"
		)
		return
	end
	Voyage.launch(members, size)
end

local function publish(crew: Crew)
	local ids: { string } = {}
	for _, member in crew.Members do
		table.insert(ids, tostring(member.UserId))
	end
	local holder = crew.Holder
	crew.List.Value = table.concat(ids, ",")
	holder:SetAttribute("Size", crew.Size)
	holder:SetAttribute(
		"Countdown",
		if crew.Countdown then math.max(0, math.ceil(crew.Countdown - os.clock())) else nil
	)

	local lines = { `<b>TRIPULACIÓN {crew.Id}</b>` }
	if crew.Countdown then
		table.insert(lines, `¡Zarpa en {math.max(0, math.ceil(crew.Countdown - os.clock()))}!`)
	elseif #crew.Members == 0 then
		table.insert(lines, "Súbete para crear grupo")
	else
		local names: { string } = {}
		for index, member in crew.Members do
			table.insert(names, (if index == 1 then "★ " else "") .. member.DisplayName)
		end
		table.insert(lines, `{#crew.Members}/{crew.Size}  {table.concat(names, " · ")}`)
	end
	crew.Pad.Sign.Text = table.concat(lines, "\n")
	for _, part in crew.Pad.Ring do
		part.Transparency = if #crew.Members > 0 then 0.05 else 0.45
	end
end

-- Navegando, o a punto de irse a su servidor.
local function away(player: Player): boolean
	return player:GetAttribute("InVoyage") == true or player:GetAttribute("Traveling") ~= nil
end

local function crewOf(player: Player): Crew?
	for _, crew in crews do
		if table.find(crew.Members, player) then
			return crew
		end
	end
	return nil
end

local function remove(crew: Crew, player: Player)
	local index = table.find(crew.Members, player)
	if index then
		table.remove(crew.Members, index)
		if index == 1 then
			crew.Countdown = nil -- se va quien dio la orden: que nadie zarpe sin querer
		end
		if player.Parent then
			player:SetAttribute("CrewId", 0)
		end
	end
	if #crew.Members == 0 then
		crew.Countdown = nil
		crew.Size = GameConfig.DefaultCrewSize
	end
end

local function step()
	for _, crew in crews do
		local pad = crew.Pad
		-- Quién sigue en el muelle
		for index = #crew.Members, 1, -1 do
			local member = crew.Members[index]
			local root = Profiles.root(member)
			local offset = if root then root.Position - pad.Position else Vector3.one * 999
			local gone = not member.Parent
				or away(member)
				or Vector3.new(offset.X, 0, offset.Z).Magnitude > pad.Radius + 3
				or math.abs(offset.Y) > 40
			if gone then
				remove(crew, member)
			end
		end
		-- Quién acaba de subir
		for _, player in Players:GetPlayers() do
			local root = Profiles.root(player)
			if not root or away(player) or crewOf(player) then
				continue
			end
			local offset = root.Position - pad.Position
			if Vector3.new(offset.X, 0, offset.Z).Magnitude < pad.Radius and offset.Y > 0 and offset.Y < 12 then
				if #crew.Members < crew.Size then
					table.insert(crew.Members, player)
					player:SetAttribute("CrewId", crew.Id)
				elseif player:GetAttribute("FullWarned") ~= crew.Id then
					player:SetAttribute("FullWarned", crew.Id)
					State.notice(player, "Esta tripulación está completa", "Error")
				end
			elseif player:GetAttribute("FullWarned") == crew.Id then
				player:SetAttribute("FullWarned", nil)
			end
		end
		if crew.Countdown and os.clock() >= crew.Countdown then
			local members = table.clone(crew.Members)
			local size = crew.Size
			crew.Members = {}
			crew.Countdown = nil
			crew.Size = GameConfig.DefaultCrewSize
			task.spawn(launch, members, size)
		end
		publish(crew)
	end
end

local function onAction(player: Player, action: any, value: any)
	local crew = crewOf(player)
	if not crew then
		return
	end
	local captain = crew.Members[1] == player
	if action == "Size" and captain and type(value) == "number" and value == value then
		crew.Size = math.clamp(math.floor(value), math.max(#crew.Members, 1), GameConfig.MaxCrew)
	elseif action == "Launch" and captain and not crew.Countdown then
		crew.Countdown = os.clock() + GameConfig.LaunchCountdown
	elseif action == "Cancel" and captain then
		crew.Countdown = nil
	elseif action == "Leave" then
		-- Fuera del aro, de cara al lobby
		remove(crew, player)
		Spawner.move(player, CFrame.lookAlong(crew.Pad.Position + Vector3.zAxis * (crew.Pad.Radius + 8), Vector3.zAxis))
	end
	publish(crew)
end

function Crews.start()
	Net.event("CrewAction").OnServerEvent:Connect(onAction)
	task.spawn(function()
		while not World.Lobby do
			task.wait(0.1)
		end
		for _, pad in (World.Lobby :: any).Pads do
			local holder = Instance.new("Configuration")
			holder.Name = "Crew" .. pad.Id
			local list = Instance.new("StringValue")
			list.Name = "Members"
			list.Parent = holder
			holder.Parent = State.Crews
			table.insert(crews, {
				Id = pad.Id,
				Holder = holder,
				List = list,
				Members = {},
				Size = GameConfig.DefaultCrewSize,
				Countdown = nil,
				Pad = pad,
			})
		end
		while true do
			step()
			task.wait(0.2)
		end
	end)
end

return Crews
