--!strict
-- Las auras de energía, en las fichas. Son todo luz y partículas, y en un retrato no se dibuja ninguna de las dos: aquí se pintan
-- con imágenes, por detrás de Mopsy y a su escala. Las medidas van en studs desde los pies, como en client/View/Auras.
local Glow = require(script.Parent.Parent.View.Glow)

type Rim = { Color: Color3, Wide: number, Tall: number, Clear: number }
type Rise = { Texture: string, Color: Color3, Count: number, Wide: number, Tall: number, Speed: number, Clear: number }
type Mark = { Texture: string, Color: Color3, X: number, Y: number, Wide: number, Tall: number, Clear: number }
export type Look = { Rims: { Rim }, Rises: { Rise }, Marks: { Mark } }
type Mote = { Image: ImageLabel, X: number, Phase: number, How: Rise }

local rgb = Color3.fromRGB
local TOP = 7.6 -- hasta dónde suben las llamas

local LOOKS: { [string]: Look } = {
	hondura = {
		Rims = {
			{ Color = rgb(70, 20, 255), Wide = 8, Tall = 10, Clear = 0.15 },
			{ Color = rgb(255, 20, 235), Wide = 6.2, Tall = 8.6, Clear = 0 },
		},
		Rises = {
			{
				Texture = Glow.Cloud,
				Color = rgb(255, 80, 245),
				Count = 6,
				Wide = 2,
				Tall = 3,
				Speed = 0.9,
				Clear = 0.45,
			},
			{
				Texture = Glow.Soft,
				Color = rgb(255, 190, 255),
				Count = 7,
				Wide = 0.14,
				Tall = 1.2,
				Speed = 1.7,
				Clear = 0,
			},
			{ Texture = Glow.Soft, Color = rgb(20, 4, 34), Count = 5, Wide = 0.16, Tall = 1.1, Speed = 1.5, Clear = 0 },
		},
		Marks = {},
	},
	santelmo = {
		Rims = {
			{ Color = rgb(0, 70, 255), Wide = 7.6, Tall = 9.4, Clear = 0.15 },
			{ Color = rgb(0, 200, 255), Wide = 5.6, Tall = 7.8, Clear = 0.1 },
		},
		Rises = {
			{
				Texture = Glow.Soft,
				Color = rgb(170, 236, 255),
				Count = 9,
				Wide = 0.13,
				Tall = 0.9,
				Speed = 2,
				Clear = 0,
			},
		},
		Marks = {
			{ Texture = Glow.Soft, Color = rgb(60, 160, 255), X = 0, Y = 6.4, Wide = 1.3, Tall = 2.4, Clear = 0 },
			{ Texture = Glow.Soft, Color = rgb(60, 160, 255), X = -1.5, Y = 4.8, Wide = 1, Tall = 1.9, Clear = 0 },
			{ Texture = Glow.Soft, Color = rgb(60, 160, 255), X = 1.5, Y = 4.8, Wide = 1, Tall = 1.9, Clear = 0 },
			{ Texture = Glow.Soft, Color = rgb(220, 248, 255), X = 0, Y = 6.2, Wide = 0.6, Tall = 1.6, Clear = 0 },
			{ Texture = Glow.Soft, Color = rgb(220, 248, 255), X = -1.5, Y = 4.7, Wide = 0.45, Tall = 1.2, Clear = 0 },
			{ Texture = Glow.Soft, Color = rgb(220, 248, 255), X = 1.5, Y = 4.7, Wide = 0.45, Tall = 1.2, Clear = 0 },
		},
	},
	dorada = {
		Rims = {
			{ Color = rgb(255, 90, 0), Wide = 7.6, Tall = 9.6, Clear = 0.2 },
			{ Color = rgb(255, 180, 30), Wide = 5.8, Tall = 8, Clear = 0.1 },
		},
		Rises = {
			{
				Texture = Glow.Star,
				Color = rgb(255, 220, 120),
				Count = 10,
				Wide = 0.7,
				Tall = 0.7,
				Speed = 0.45,
				Clear = 0,
			},
			{
				Texture = Glow.Soft,
				Color = rgb(255, 206, 90),
				Count = 8,
				Wide = 0.26,
				Tall = 0.26,
				Speed = 0.6,
				Clear = 0,
			},
		},
		Marks = {
			{ Texture = Glow.Star, Color = rgb(255, 190, 60), X = 0, Y = 5, Wide = 6.4, Tall = 6.4, Clear = 0.35 },
			{ Texture = Glow.Circle, Color = rgb(255, 232, 160), X = 0, Y = 5, Wide = 3.5, Tall = 3.5, Clear = 0 },
		},
	},
	bandera = {
		Rims = {
			{ Color = rgb(255, 0, 20), Wide = 7.8, Tall = 9.8, Clear = 0 },
			{ Color = rgb(12, 6, 10), Wide = 4.8, Tall = 7.6, Clear = 0.1 },
		},
		Rises = {
			{
				Texture = Glow.Cloud,
				Color = rgb(96, 14, 22),
				Count = 8,
				Wide = 2.2,
				Tall = 2.8,
				Speed = 0.7,
				Clear = 0.2,
			},
			{
				Texture = Glow.Soft,
				Color = rgb(255, 90, 50),
				Count = 7,
				Wide = 0.14,
				Tall = 0.9,
				Speed = 1.3,
				Clear = 0,
			},
		},
		Marks = {},
	},
}

local EnergyIcon = {}

-- Las pinta detrás de un retrato ya colocado. `middle` = la altura que queda en su centro; `tall` = los studs que caben de arriba
-- abajo. Devuelve con qué se mueven, o nil si esa aura no es de energía.
function EnergyIcon.paint(id: string, view: ViewportFrame, middle: number, tall: number): ((clock: number) -> ())?
	local look = LOOKS[id]
	if not look then
		return nil
	end
	local window = Instance.new("Frame")
	window.BackgroundTransparency = 1
	window.ClipsDescendants = true
	window.AnchorPoint, window.Position, window.Size = view.AnchorPoint, view.Position, view.Size
	window.ZIndex = view.ZIndex - 1
	-- Un cuadrado tan alto como el retrato: así un stud mide lo mismo a lo ancho que a lo alto
	local square = Instance.new("Frame")
	square.BackgroundTransparency = 1
	square.AnchorPoint, square.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	square.SizeConstraint, square.Size = Enum.SizeConstraint.RelativeYY, UDim2.fromScale(1, 1)
	square.Parent = window

	local function spot(x: number, y: number): UDim2
		return UDim2.fromScale(0.5 + x / tall, 0.5 - (y - middle) / tall)
	end
	local function image(texture: string, color: Color3, wide: number, high: number, clear: number): ImageLabel
		local made = Instance.new("ImageLabel")
		made.BackgroundTransparency = 1
		made.Image, made.ImageColor3, made.ImageTransparency = texture, color, clear
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.Size = UDim2.fromScale(wide / tall, high / tall)
		made.Parent = square
		return made
	end

	for _, rim in look.Rims do
		image(Glow.Soft, rim.Color, rim.Wide, rim.Tall, rim.Clear).Position = spot(0, 2.9)
	end
	local motes: { Mote } = {}
	for _, how in look.Rises do
		for index = 1, how.Count do
			table.insert(motes, {
				Image = image(how.Texture, how.Color, how.Wide, how.Tall, 1),
				-- Repartidas sin que se note el orden, y siempre igual: una ficha no baila al abrirse
				X = ((index * 0.618 + how.Count * 0.37) % 1 - 0.5) * 4.2,
				Phase = (index * 0.383 + how.Wide) % 1,
				How = how,
			})
		end
	end
	for _, mark in look.Marks do
		image(mark.Texture, mark.Color, mark.Wide, mark.Tall, mark.Clear).Position = spot(mark.X, mark.Y)
	end
	window.Parent = view.Parent

	return function(clock)
		for _, mote in motes do
			local at = (clock * mote.How.Speed / 2 + mote.Phase) % 1
			-- Se afinan hacia arriba, como la llama
			mote.Image.Position = spot(mote.X * (1 - at * 0.45), 0.4 + at * (TOP - 0.4))
			mote.Image.ImageTransparency = 1 - (1 - mote.How.Clear) * math.sin(at * math.pi)
		end
	end
end

return EnergyIcon
