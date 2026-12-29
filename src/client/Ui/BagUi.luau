--!strict
-- La bolsa (B, cruceta abajo o su botón en táctil): curaciones y barriles, y debajo las armas que llevas.
-- Se elige algo y a la derecha aparece lo que se puede hacer con ello. Las armas no se sueltan: tocar una la
-- pone en la mano. Aquí solo se pide: qué se puede y qué no lo decide el servidor (server/Services/Items).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Bag = require(ReplicatedStorage.Shared.Bag)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Controllers.Input)
local ItemIcon = require(script.Parent.ItemIcon)
local Kit = require(script.Parent.Kit)
local WeaponIcon = require(script.Parent.WeaponIcon)

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

type Tile = { Button: TextButton, Border: UIStroke, Count: TextLabel }
type Pick = { Slot: number, Weapon: string? } -- un hueco de la bolsa o un arma

local BagUi = {}

local WIDTH, HEIGHT = 880, 346
local CELL, GAP = 94, 10
local COLUMN = ItemConfig.Slots * (CELL + GAP) - GAP -- ancho de los huecos

local screen: ScreenGui
local panel: Frame
local fit: UIScale
local goalScale = 1
local titleText: TextLabel
local hint: TextLabel
local slots: { Tile } = {}
local icons: { ViewportFrame } = {}
local weapons: { [string]: Tile } = {}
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

local function mark(tile: Tile, color: Color3, strong: boolean)
	tile.Border.Color = color
	tile.Border.Thickness = if strong then 2.5 else 1.5
end

local function refresh()
	local pick = picked
	if pick and not pick.Weapon and not Bag.slot(player, pick.Slot) then
		picked, moving, pick = nil, false, nil
	end
	local first = Bag.first(player)
	for index, tile in slots do
		local id, count = Bag.slot(player, index)
		ItemIcon.set(icons[index], id)
		tile.Count.Text = if count > 1 then `x{count}` else ""
		local chosen = pick ~= nil and not pick.Weapon and pick.Slot == index
		local color = if chosen then C.Yellow elseif moving then C.Teal elseif index == first then C.Green else C.Line
		mark(tile, color, chosen or moving or index == first)
	end
	local inHand = WeaponConfig.Order[Input.currentSlot()]
	for id, tile in weapons do
		tile.Button.Visible = Input.owns(WeaponConfig.Weapons[id].Slot)
		mark(tile, if id == inHand then C.White else C.Line, id == inHand)
	end

	local item: ItemConfig.Item? = nil
	if pick and pick.Weapon then
		local def = WeaponConfig.Weapons[pick.Weapon]
		nameText.Text = def.Name
		infoText.Text = `{def.Tagline}\n\n<font color="#FFCB48">{def.Alt.Name}:</font> {def.Alt.Text}`
	elseif pick then
		local held = ItemConfig.Items[Bag.slot(player, pick.Slot) :: string]
		item = held
		nameText.Text = held.Name
		infoText.Text = if moving
			then "Which slot? Tap another one."
			elseif held.Fuel then held.Text
			else `{held.Text}.\nTakes {held.Use} seconds: attacking cancels it.`
	else
		nameText.Text = "Pick something"
		infoText.Text =
			"Whatever you drop stays on the ground, for anyone who wants it.\n\nWeapons always stay with you."
	end
	useButton.Visible = item ~= nil and not moving
	moveButton.Visible = item ~= nil
	dropButton.Visible = item ~= nil and not moving
	moveButton.Text = if moving then "Cancel" else "Move"
	if item then
		useButton.Text = if item.Fuel then "Into the boiler" else "Use"
		useButton.TextSize = if item.Fuel then 17 else 20
		useButton.BackgroundColor3 = if item.Fuel then C.Orange else C.Green
	end
	hint.Text = if Input.isTouch()
		then "The heal button uses the one with the green edge"
		elseif Input.isGamepad() then "Y uses the one with the green edge"
		else "F uses the one with the green edge"
end

local function choose(slot: number)
	Audio.play("Click")
	local before = picked
	if moving and before then
		if slot ~= before.Slot then
			send("Swap", before.Slot, slot)
		end
		moving, picked = false, nil
	else
		moving, picked = false, if Bag.slot(player, slot) then { Slot = slot } else nil
	end
	refresh()
end

local function tile(parent: Instance, order: number, onClick: () -> ()): Tile
	local button = make("TextButton", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(CELL, CELL),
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
			Size = UDim2.fromOffset(50, 24),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextSize = 22,
			FontFace = Kit.NumberFont,
			ZIndex = 3,
			Outline = 2,
			Text = "",
			Parent = button,
		}),
	}
end

local function portrait(): { [string]: any }
	return {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.92),
	}
end

local function buildCard()
	local card = make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 60),
		Size = UDim2.new(0, WIDTH - COLUMN - 24 - 32, 1, -76),
		BackgroundColor3 = C.InkSoft,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = panel,
	}, { Kit.corner(8) })
	nameText = label({
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -28, 0, 28),
		TextSize = 20,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = card,
	})
	infoText = label({
		Position = UDim2.fromOffset(14, 38),
		Size = UDim2.new(1, -24, 1, -44),
		TextSize = 17,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = card,
	})
	-- Usar, arriba y grande; mover y soltar, debajo.
	local function action(
		text: string,
		color: Color3,
		position: UDim2,
		size: UDim2,
		onClick: (number) -> ()
	): TextButton
		return Kit.button({
			AnchorPoint = Vector2.new(0, 1),
			Position = position,
			Size = size,
			Text = text,
			TextSize = 17,
			BackgroundColor3 = color,
			Parent = card,
		}, function()
			Audio.play("Click")
			if picked then
				onClick(picked.Slot)
			end
			refresh()
		end)
	end
	useButton = action("Use", C.Green, UDim2.new(0, 10, 1, -72), UDim2.new(1, -20, 0, 58), function(slot)
		local id = Bag.slot(player, slot)
		send("Use", slot)
		if id and Bag.heals(id) then
			BagUi.close() -- que se vea cómo se lo toma, y lo que se le acerca mientras tanto
		end
	end)
	moveButton = action("Move", C.Blue, UDim2.new(0, 10, 1, -10), UDim2.new(0.5, -14, 0, 54), function()
		moving = not moving
	end)
	dropButton = action("Drop", C.Orange, UDim2.new(0.5, 4, 1, -10), UDim2.new(0.5, -14, 0, 54), function(slot)
		send("Drop", slot)
	end)
end

local function build()
	screen = Kit.menuScreen("Bolsa", 31)
	panel = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 0.04,
		Visible = false,
		Parent = screen,
	})
	fit = Kit.scaled(panel, nil, nil, Vector2.new(WIDTH, HEIGHT))
	titleText = label({
		Position = UDim2.fromOffset(24, 10),
		Size = UDim2.fromOffset(120, 36),
		Text = "BAG",
		TextSize = 32,
		FontFace = Kit.NumberFont,
		Parent = panel,
	})
	hint = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(24 + COLUMN, 16),
		Size = UDim2.fromOffset(380, 26),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 16,
		TextColor3 = C.Green,
		Parent = panel,
	})
	Kit.close({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 10),
		Parent = panel,
	}, function()
		Audio.play("Click")
		BagUi.close()
	end)

	local top = make("Frame", {
		Position = UDim2.fromOffset(24, 60),
		Size = UDim2.fromOffset(COLUMN, CELL),
		BackgroundTransparency = 1,
		Parent = panel,
	}, { Kit.list(Enum.FillDirection.Horizontal, GAP) })
	for index = 1, ItemConfig.Slots do
		local made = tile(top, index, function()
			choose(index)
		end)
		local props = portrait()
		props.Parent = made.Button
		icons[index] = ItemIcon.create(nil, props)
		slots[index] = made
	end
	label({
		Position = UDim2.fromOffset(24, 158),
		Size = UDim2.fromOffset(COLUMN, 22),
		Text = "WEAPONS · tap one to hold it",
		TextSize = 14,
		TextColor3 = C.Muted,
		Parent = panel,
	})
	local bottom = make("Frame", {
		Position = UDim2.fromOffset(24, 184),
		Size = UDim2.new(0, COLUMN + 1, 1, -184),
		BackgroundTransparency = 1,
		Parent = panel,
	}, {
		make("UIGridLayout", {
			CellSize = UDim2.fromOffset(CELL, 68),
			CellPadding = UDim2.fromOffset(GAP, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for order, id in WeaponConfig.Order do
		local made = tile(bottom, order, function()
			Audio.play("Click")
			moving, picked = false, { Slot = 0, Weapon = id }
			Input.selectSlot(WeaponConfig.Weapons[id].Slot)
			refresh()
		end)
		local props = portrait()
		props.Parent = made.Button
		WeaponIcon.live(id, props)
		weapons[id] = made
	end
	buildCard()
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
	titleText.Position = UDim2.fromOffset(Kit.titleInset(screen, WIDTH, goalScale), 10)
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
