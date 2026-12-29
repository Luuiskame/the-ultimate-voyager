--!strict
-- El número en llamas de quien está en el Top 10: flota sobre su cabeza en vez de la corona. Qué enseña cada quien lo decide en
-- los ajustes (shared/Locker.above); su puesto lo pone server/Services/Champions.
--
-- Las cifras y las lenguas de fuego salen de blender/taller/numeros.py (assets/Numeros). El fuego es de piezas, como el de la
-- hoguera del lobby: se ve mejor que unas partículas y pesa menos. Las tres primeras arden más y son de otro metal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Locker = require(ReplicatedStorage.Shared.Locker)
local CrownView = require(script.Parent.CrownView)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig
type Tier = { Metal: Color3, Ember: Color3, Size: number, Tongues: { { number } } }
type Tongue = { Part: BasePart, Rest: CFrame, Foot: CFrame, Lean: number, Phase: number }
type Number = {
	Rank: number,
	Folder: Folder,
	Parts: { BasePart },
	Offsets: { CFrame },
	Tongues: { Tongue },
	Sparks: ParticleEmitter?,
	Height: number,
	Wind: number, -- hacia dónde tumba el fuego al correr
	Lit: boolean,
}

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local SIGHT, SPARK_SIGHT = 200, 60
local FLAME = 1.52 -- lo que mide una lengua de fuego de tamaño 1
-- Las lenguas de fuego: a qué parte del ancho del número (-1 y 1 son sus orillas), su tamaño y cuánto se abren.
local BIG = { { 0, 1.5, 0 }, { 0.5, 1.2, 0.14 }, { -0.5, 1.28, 0.14 }, { 1.05, 0.86, 0.34 }, { -1.05, 0.8, 0.34 } }
local SMALL = { { 0, 1.18, 0 }, { 0.52, 0.94, 0.12 }, { -0.52, 1, 0.12 }, { 1.05, 0.7, 0.32 }, { -1.05, 0.66, 0.32 } }
-- Oro, plata, cobre y, del 4 al 10, hierro.
local TIERS: { Tier } = {
	{ Metal = rgb(255, 222, 134), Ember = rgb(84, 24, 12), Size = 1.12, Tongues = BIG },
	{ Metal = rgb(230, 236, 244), Ember = rgb(84, 24, 12), Size = 1, Tongues = BIG },
	{ Metal = rgb(226, 146, 100), Ember = rgb(70, 20, 12), Size = 1, Tongues = BIG },
	{ Metal = rgb(34, 36, 44), Ember = rgb(150, 92, 30), Size = 0.88, Tongues = SMALL },
}

local numbers: { [Player]: Number } = {}
local failed: { [number]: boolean } = {}

local RankView = {}

local function build(rig: Rig, head: BasePart, rank: number): Number?
	local tier = TIERS[math.min(rank, #TIERS)]
	local folder = Instance.new("Folder")
	folder.Name = "Puesto"
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local digits: { { Model: Model, Width: number } } = {}
	local wide = 0
	for digit in string.gmatch(tostring(rank), "%d") do
		local source = Make.asset("Numeros", digit)
		if not source then
			return nil
		end
		local model = source:Clone()
		model:ScaleTo(tier.Size)
		local width = model:GetExtentsSize().X
		table.insert(digits, { Model = model, Width = width })
		wide += width
	end
	local gap = -0.1 -- los bordes se pisan un poco
	local x = (wide + gap * (#digits - 1)) / 2 -- de frente se mira hacia -Z: la primera cifra va en +X
	for _, digit in digits do
		local grip = digit.Model.PrimaryPart :: BasePart
		local place = CFrame.new(x - digit.Width / 2, 0, 0)
		x -= digit.Width + gap
		for _, item in digit.Model:GetDescendants() do
			if item:IsA("BasePart") and item ~= grip then
				local ember = item.Material == Enum.Material.Neon
				if item:IsA("UnionOperation") then
					item.UsePartColor = true
				end
				item.Color = if ember then tier.Ember else tier.Metal
				item.Material = if ember then item.Material else Enum.Material.SmoothPlastic -- el metal sale muy apagado
				item.Anchored = true
				item.CanCollide, item.CanQuery, item.CanTouch, item.CastShadow = false, false, false, false
				table.insert(parts, item)
				table.insert(offsets, place * grip.CFrame:Inverse() * item.CFrame)
			end
		end
	end
	for _, part in parts do
		part.Parent = folder
	end
	-- Arde por detrás, de lado a lado
	local tongues: { Tongue } = {}
	local flame = Make.asset("Numeros", "llama")
	if flame then
		for index, spec in tier.Tongues do
			local model = flame:Clone()
			model:ScaleTo(spec[2] * tier.Size)
			local grip = model.PrimaryPart :: BasePart
			local side = if index % 2 == 0 then 0 else math.pi -- unas miran a un lado y otras al otro
			for _, item in model:GetDescendants() do
				if item:IsA("BasePart") and item ~= grip then
					item.Anchored = true
					item.CanCollide, item.CanQuery, item.CanTouch, item.CastShadow = false, false, false, false
					table.insert(tongues, {
						Part = item,
						Rest = CFrame.Angles(0, side, 0) * grip.CFrame:Inverse() * item.CFrame,
						Foot = CFrame.new(spec[1] * wide / 2, -0.74 * tier.Size, 0.3 + index * 0.02),
						Lean = -spec[3] * math.sign(spec[1]),
						Phase = index * 1.9,
					})
					item.Parent = folder
				end
			end
			model:Destroy()
		end
	end
	local sparks: ParticleEmitter? = nil
	if rank <= 3 then
		local hearth =
			Make.part(folder, Vector3.new(wide * 0.8, 0.3, 0.2), CFrame.identity, tier.Metal, { Transparency = 1 })
		sparks = Fx.stream("Spark", hearth, 3, rgb(255, 176, 84))
		table.insert(parts, hearth)
		table.insert(offsets, CFrame.new(0, 0.5, 0.3))
	end
	for _, digit in digits do
		digit.Model:Destroy()
	end
	folder.Parent = Make.Folder
	return {
		Rank = rank,
		Folder = folder,
		Parts = parts,
		Offsets = offsets,
		Tongues = tongues,
		Sparks = sparks,
		Height = CrownView.rest(rig.Character, head, 1) + 0.95 * tier.Size,
		Wind = 0,
		Lit = true,
	}
end

local function drop(player: Player)
	local number = numbers[player]
	if number then
		numbers[player] = nil
		number.Folder:Destroy()
	end
end

-- Hasta dónde sube su llama más alta sobre la cabeza: su nombre va por encima (NameView).
function RankView.top(rank: number): number
	local tier = TIERS[math.min(rank, #TIERS)]
	return tier.Size * (0.21 + FLAME * tier.Tongues[1][2]) + 0.15
end

function RankView.start()
	table.insert(Rigs.Removed, function(rig: Rig)
		drop(rig.Player)
	end)
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	RunService:BindToRenderStep("Puestos", Enum.RenderPriority.Camera.Value + 5, function(dt)
		local now = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		table.clear(parts)
		table.clear(frames)
		for player, rig in Rigs.All do
			local rank = Locker.above(player)
			local head = rig.Character:FindFirstChild("Head")
			local number = numbers[player]
			if number and number.Rank ~= rank then
				drop(player)
				number = nil :: any
			end
			if not rank or failed[rank] or not head or not head:IsA("BasePart") then
				continue
			end
			local far = (head.Position - eye).Magnitude
			if far > SIGHT then
				continue
			end
			if not number then
				local made = build(rig, head, rank)
				if not made then
					failed[rank] = true -- le falta su modelo
					continue
				end
				numbers[player], number = made, made
			end
			local lit = far < SPARK_SIGHT
			if number.Sparks and number.Lit ~= lit then
				number.Lit = lit
				number.Sparks.Enabled = lit
			end
			-- De frente a la cámara, sin tumbarse con la cabeza, y meciéndose un poco
			local at = head.Position + UP * (number.Height + 0.07 * math.sin(now * 2 + player.UserId % 7))
			local to = Vector3.new(eye.X - at.X, 0, eye.Z - at.Z)
			local base = CFrame.lookAlong(at, if to.Magnitude > 0.1 then to else Vector3.zAxis)
				* CFrame.Angles(0, 0.16 * math.sin(now * 1.3 + player.UserId % 5), 0)
			for index, part in number.Parts do
				table.insert(parts, part)
				table.insert(frames, base * number.Offsets[index])
			end
			-- El fuego se queda atrás al correr
			local wind = math.clamp(base.RightVector:Dot(Rigs.velocity(rig)) * 0.028, -0.6, 0.6)
			number.Wind += (wind - number.Wind) * (1 - math.exp(-6 * dt))
			for _, tongue in number.Tongues do
				local t = now * 7 + tongue.Phase + player.UserId % 9
				local hop = 0.1 * math.sin(t) + 0.05 * math.sin(t * 1.93)
				local lean = tongue.Lean + number.Wind + 0.13 * math.sin(t * 0.71)
				table.insert(parts, tongue.Part)
				table.insert(
					frames,
					base * tongue.Foot * CFrame.new(0, hop, 0) * CFrame.Angles(0, 0, lean) * tongue.Rest
				)
			end
		end
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return RankView
