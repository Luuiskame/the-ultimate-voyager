--!strict
-- La bolsa (B, cruceta abajo o su botón en táctil): curaciones, armas y barriles que llevas encima.
-- Se elige algo y abajo aparece lo que se puede hacer con ello. Aquí solo se pide: qué se puede y qué
-- no lo decide el servidor (server/Services/Items).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Bag = require(ReplicatedStorage.Shared.Bag)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Controllers.Input)
local Kit = require(script.Parent.Kit)
local WeaponIcon = require(script.Parent.WeaponIcon)

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

type Tile = { Button: TextButton, Border: UIStroke, Icon: TextLabel?, Count: TextLabel }
type Pick = { Kind: "Item" | "Weapon" | "Fuel", Slot: number, Weapon: string }

local BagUi = {}

local panel: Frame
local fit: UIScale
local goalScale = 1
local hint: TextLabel
local slots: { Tile } = {}
local weapons: { [string]: Tile } = {}
local fuel: Tile
local nameText: TextLabel
local infoText: TextLabel
local useButton: TextButton
local moveButton: TextButton
local dropButton: TextButton

local open = false
local picked: Pick? = nil
local moving = false -- el próximo hueco que se toque es el destino

local function send(...: any)
	Net.event("ItemAction"):FireServer(...)
end

-- El revólver y el sable son de inicio y el hacha es de pago: esas van siempre contigo.
local function canDrop(weapon: string): boolean
	return WeaponConfig.Weapons[weapon].Pass == nil and table.find(GameConfig.StartingWeapons, weapon) == nil
end

local function carriedFuel(): number
	return player:GetAttribute("CarryFuel") :: number? or 0
end

-- Sigue teniendo lo que había elegido?
local function stillThere(pick: Pick): boolean
	if pick.Kind == "Item" then
		return Bag.slot(player, pick.Slot) ~= nil
	elseif pick.Kind == "Weapon" then
		return Input.owns(WeaponConfig.Weapons[pick.Weapon].Slot)
	end
	return carriedFuel() > 0
end

local function refresh()
	local pick = picked
	if pick and not stillThere(pick) then
		picked, moving = nil, false
		pick = nil
	end
	local first = Bag.first(player)
	for index, tile in slots do
		local id, count = Bag.slot(player, index)
		local item = if id then ItemConfig.Items[id] else nil
		local icon = tile.Icon :: TextLabel
		icon.Text = if item then item.Icon else ""
		tile.Count.Text = if count > 1 then `x{count}` else ""
		local chosen = pick ~= nil and pick.Kind == "Item" and pick.Slot == index
		tile.Border.Color = if chosen
			then C.Yellow
			elseif moving then C.Teal
			elseif index == first then C.Green
			else C.Line
		tile.Border.Thickness = if chosen or moving then 2.5 else 1.5
	end
	for id, tile in weapons do
		tile.Button.Visible = Input.owns(WeaponConfig.Weapons[id].Slot)
		local chosen = pick ~= nil and pick.Kind == "Weapon" and pick.Weapon == id
		tile.Border.Color = if chosen then C.Yellow else C.Line
		tile.Border.Thickness = if chosen then 2.5 else 1.5
	end
	local barrels = carriedFuel()
	fuel.Button.Visible = barrels > 0
	fuel.Count.Text = `x{barrels}`
	fuel.Border.Color = if pick and pick.Kind == "Fuel" then C.Yellow else C.Line

	local droppable = false
	if not pick then
		nameText.Text = "Elige algo"
		infoText.Text = "Lo que sueltes se queda en el suelo: lo puede recoger cualquiera de la tripulación."
	elseif pick.Kind == "Item" then
		local item = ItemConfig.Items[Bag.slot(player, pick.Slot) :: string]
		nameText.Text = item.Name
		infoText.Text = if moving then "¿A qué hueco? Toca otro para cambiarlo de sitio." else item.Text
		droppable = true
	elseif pick.Kind == "Weapon" then
		local def = WeaponConfig.Weapons[pick.Weapon]
		nameText.Text = def.Name
		droppable = canDrop(pick.Weapon)
		infoText.Text = if droppable then def.Tagline else "Esta va siempre contigo."
	else
		nameText.Text = "Barril de combustible"
		infoText.Text = "Llévalo al barco y se vacía solo en el tanque."
		droppable = true
	end
	useButton.Visible = pick ~= nil and pick.Kind == "Item" and not moving
	moveButton.Visible = pick ~= nil and pick.Kind == "Item"
	moveButton.Text = if moving then "Cancelar" else "Mover"
	dropButton.Visible = droppable and not moving
	hint.Text = if Input.isTouch()
		then "El botón de curarte gasta lo primero"
		elseif Input.isGamepad() then "Y gasta lo primero"
		else "F gasta lo primero"
end

local function choose(pick: Pick)
	Audio.play("Click")
	local before = picked
	if moving and before and pick.Kind == "Item" then
		if pick.Slot ~= before.Slot then
			send("Swap", before.Slot, pick.Slot)
		end
		moving, picked = false, nil
	elseif pick.Kind == "Item" and not Bag.slot(player, pick.Slot) then
		moving, picked = false, nil
	else
		moving, picked = false, pick
	end
	refresh()
end

local function tile(parent: Instance, order: number, size: number, onClick: () -> ()): Tile
	local button = make("TextButton", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = C.InkSoft,
		BackgroundTransparency = 0.35,
		AutoButtonColor = false,
		Text = "",
		Parent = parent,
	}, { Kit.corner(7) })
	local border = Kit.stroke(C.Line, 1.5)
	border.Parent = button
	button.Activated:Connect(onClick)
	return {
		Button = button,
		Border = border,
		Count = label({
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -6, 1, -2),
			Size = UDim2.fromOffset(50, 22),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextSize = 20,
			FontFace = Kit.NumberFont,
			ZIndex = 3,
			Outline = 2,
			Text = "",
			Parent = button,
		}),
	}
end

local function row(y: number, height: number): Frame
	return make("Frame", {
		Position = UDim2.fromOffset(24, y),
		Size = UDim2.new(1, -48, 0, height),
		BackgroundTransparency = 1,
		Parent = panel,
	}, { Kit.list(Enum.FillDirection.Horizontal, 10) })
end

local function icon(text: string, size: number, parent: Instance): TextLabel
	return label({
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = parent,
	})
end

local function build()
	local screen = Kit.screen("Bolsa", 31)
	panel = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(662, 398),
		BackgroundTransparency = 0.04,
		Visible = false,
		Parent = screen,
	})
	fit = Kit.scaled(panel)
	label({
		Position = UDim2.fromOffset(26, 12),
		Size = UDim2.fromOffset(200, 34),
		Text = "BOLSA",
		TextSize = 32,
		FontFace = Kit.NumberFont,
		Parent = panel,
	})
	hint = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -78, 0, 18),
		Size = UDim2.fromOffset(360, 24),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 15,
		TextColor3 = C.Green,
		Parent = panel,
	})
	Kit.close({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 9),
		Parent = panel,
	}, function()
		Audio.play("Click")
		BagUi.close()
	end)

	local top = row(60, 94)
	for index = 1, ItemConfig.Slots do
		local made = tile(top, index, 94, function()
			choose({ Kind = "Item", Slot = index, Weapon = "" })
		end)
		made.Icon = icon("", 50, made.Button)
		slots[index] = made
	end
	label({
		Position = UDim2.fromOffset(26, 164),
		Size = UDim2.fromOffset(300, 24),
		Text = "ARMAS Y CARGA",
		TextSize = 14,
		TextColor3 = C.Muted,
		Parent = panel,
	})
	local bottom = row(190, 68)
	for order, id in WeaponConfig.Order do
		local made = tile(bottom, order, 68, function()
			choose({ Kind = "Weapon", Slot = 0, Weapon = id })
		end)
		WeaponIcon.create(id, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.94, 0.94),
			Parent = made.Button,
		})
		weapons[id] = made
	end
	fuel = tile(bottom, 99, 68, function()
		choose({ Kind = "Fuel", Slot = 0, Weapon = "" })
	end)
	icon("🛢️", 38, fuel.Button)

	local card = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.new(1, -36, 0, 112),
		BackgroundColor3 = C.InkSoft,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = panel,
	}, { Kit.corner(8) })
	nameText = label({
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.fromOffset(250, 28),
		TextSize = 20,
		Parent = card,
	})
	infoText = label({
		Position = UDim2.fromOffset(18, 40),
		Size = UDim2.fromOffset(236, 66),
		TextSize = 16,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = card,
	})
	local actions = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(350, 60),
		BackgroundTransparency = 1,
		Parent = card,
	}, {
		Kit.list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center),
	})
	local function action(order: number, text: string, color: Color3, onClick: (Pick) -> ()): TextButton
		return Kit.button({
			LayoutOrder = order,
			Size = UDim2.fromOffset(108, 54),
			Text = text,
			TextSize = 17,
			BackgroundColor3 = color,
			Parent = actions,
		}, function()
			Audio.play("Click")
			if picked then
				onClick(picked)
			end
			refresh()
		end)
	end
	useButton = action(1, "Usar", C.Green, function(pick)
		send("Use", pick.Slot)
	end)
	moveButton = action(2, "Mover", C.Blue, function()
		moving = not moving
	end)
	dropButton = action(3, "Soltar", C.Orange, function(pick)
		if pick.Kind == "Item" then
			send("Drop", "Item", pick.Slot)
		elseif pick.Kind == "Weapon" then
			send("Drop", "Weapon", pick.Weapon)
		else
			send("Drop", "Fuel")
		end
	end)
end

function BagUi.close()
	if not open then
		return
	end
	open, picked, moving = false, nil, false
	Input.setMenu("Bolsa", false)
	Kit.focus(nil)
	panel.Visible = false
	fit.Scale = goalScale
end

function BagUi.toggle()
	if open then
		BagUi.close()
		return
	end
	local humanoid = Input.humanoid()
	if Input.MenuOpen or player:GetAttribute("InVoyage") ~= true or not humanoid or humanoid.Health <= 0 then
		return
	end
	open = true
	refresh()
	panel.Visible = true
	goalScale = Kit.baseScale(fit)
	fit.Scale = goalScale * 0.5
	Kit.tween(fit, 0.25, { Scale = goalScale }, Enum.EasingStyle.Back)
	Input.setMenu("Bolsa", true)
	Kit.focus(slots[1].Button)
	Audio.play("Click")
end

function BagUi.start()
	build()
	Input.bind("Bag", { Enum.KeyCode.B, Enum.KeyCode.DPadDown }, BagUi.toggle)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB then
			BagUi.close()
		end
	end)
	local slow = 0
	RunService.Heartbeat:Connect(function(dt)
		if not open then
			return
		end
		slow += dt
		if slow > 0.1 then
			slow = 0
			local humanoid = Input.humanoid()
			if player:GetAttribute("InVoyage") ~= true or not humanoid or humanoid.Health <= 0 then
				BagUi.close()
			else
				refresh()
			end
		end
	end)
end

return BagUi
