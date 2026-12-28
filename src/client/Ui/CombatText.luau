--!strict
-- Textos que saltan en el mundo: daño, "¡POW!", recompensas...
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Kit = require(script.Parent.Kit)

type Entry = {
	Label: TextLabel,
	Position: Vector3,
	Velocity: Vector3,
	Age: number,
	Life: number,
	Size: number,
	Key: any,
	Amount: number,
	Banner: boolean,
}

local CombatText = {}
CombatText.Top = 0 -- hasta dónde llega lo que hay arriba en la pantalla, como AbsolutePosition (lo pone Notices)
local entries: { Entry } = {}
local spare: { TextLabel } = {}
local screen = Kit.screen("Textos", 5, true)

local function take(): TextLabel
	local label = table.remove(spare)
	if label then
		label.Visible = true
		return label
	end
	return Kit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(300, 60),
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 3,
		Parent = screen,
	})
end

local function add(
	position: Vector3,
	text: string,
	color: Color3,
	size: number,
	life: number,
	key: any,
	amount: number
): Entry
	local label = take()
	label.Text = text
	label.TextColor3 = color
	label.TextTransparency = 0
	label.ZIndex = if size > 34 then 3 else 2
	local entry: Entry = {
		Label = label,
		Position = position + Vector3.new(math.random() * 2 - 1, math.random(), math.random() * 2 - 1),
		Velocity = Vector3.new(math.random() * 8 - 4, 15, math.random() * 8 - 4),
		Age = 0,
		Life = life,
		Size = size,
		Key = key,
		Amount = amount,
		Banner = false,
	}
	table.insert(entries, entry)
	return entry
end

function CombatText.show(position: Vector3, text: string, color: Color3, size: number?, life: number?)
	add(position, text, color, size or 26, life or 0.9, nil, 0)
end

-- Aviso sobre un jefe. En un móvil, con el jefe cerca, quedaría detrás de su barra de vida o lo taparía a él: por
-- eso no sube más allá de lo que hay arriba y encoge con la pantalla.
function CombatText.banner(position: Vector3, text: string, color: Color3, size: number, life: number)
	add(position, text, color, size, life, nil, 0).Banner = true
end

-- Los golpes seguidos al mismo bicho se suman en un solo número que crece.
function CombatText.damage(id: any, position: Vector3, amount: number, crit: boolean)
	for _, entry in entries do
		if entry.Key == id and entry.Age < 0.28 then
			entry.Amount += amount
			entry.Age = 0
			entry.Position = position
			entry.Label.Text = tostring(entry.Amount)
			entry.Size = math.min(entry.Size + 1.5, 46)
			if crit then
				entry.Label.TextColor3 = Kit.Colors.Yellow
				entry.Size = math.max(entry.Size, 36)
			end
			return
		end
	end
	add(
		position,
		tostring(amount),
		if crit then Kit.Colors.Yellow else Kit.Colors.White,
		if crit then 36 else 25 + math.min(amount / 12, 11),
		0.75,
		id,
		amount
	)
end

function CombatText.start()
	RunService:BindToRenderStep("Textos", Enum.RenderPriority.Last.Value + 1, function(dt)
		local camera = Workspace.CurrentCamera
		local origin = screen.AbsolutePosition -- en un teléfono con muesca no es la esquina que mide la cámara
		for index = #entries, 1, -1 do
			local entry = entries[index]
			entry.Age += dt
			if entry.Age >= entry.Life then
				entry.Label.Visible = false
				table.insert(spare, entry.Label)
				entries[index] = entries[#entries]
				table.remove(entries)
				continue
			end
			entry.Velocity *= math.exp(-3.4 * dt)
			entry.Position += entry.Velocity * dt
			local point, visible = camera:WorldToScreenPoint(entry.Position)
			entry.Label.Visible = visible
			if visible then
				local t = entry.Age / entry.Life
				-- Aparece con un rebote y se desvanece al final.
				local pop = if entry.Age < 0.08
					then 0.6 + entry.Age / 0.08 * 0.75
					else 1.35 - math.min((entry.Age - 0.08) / 0.1, 1) * 0.35
				local near = math.clamp(70 / math.max(point.Z, 1), 0.55, 1.25)
				local fit = if entry.Banner then Kit.fit(0.55, 1) else 1
				entry.Label.TextSize = math.max(entry.Size * pop * near * fit, 8)
				local highest = if entry.Banner
					then CombatText.Top - origin.Y + entry.Label.TextSize / 2
					else -math.huge
				entry.Label.Position = UDim2.fromOffset(point.X - origin.X, math.max(point.Y - origin.Y, highest))
				local fade = math.clamp((t - 0.65) / 0.35, 0, 1)
				entry.Label.TextTransparency = fade
				local outline = entry.Label:FindFirstChildOfClass("UIStroke")
				if outline then
					outline.Transparency = fade
				end
			end
		end
	end)
end

return CombatText
