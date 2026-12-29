-- Vitrina: enseña los modelos hechos por código a su tamaño real y sin dar a Play, para irlos retocando.
--
-- Se ejecuta en modo edición: pégalo en la barra de comandos de Studio (o pásalo por execute_luau, en Edit).
-- Usa el código que haya en Studio en ese momento, así que tras cada cambio basta con ejecutarlo otra vez.
-- Miran hacia -Z: para verlos de frente, pon la cámara por ese lado. Para quitarla: workspace.Vitrina:Destroy()
-- "Tragamares" o el Id de cualquier bicho de MonsterConfig. De entrada, todos los jefes; otros que probar: los Cachivaches
-- ("cangrejo", que es la nasa; "planta", "coquero", "tiburon", "piranha", "medusa", "arana", "aranita" y "gallina"), "tela", "piojito" o
-- "titereRoll" (una de las marionetas de Su Piojeza). Los jefes de la isla 7 en adelante se pueden ver
-- en cualquiera de sus posturas (PoseConfig) y, detrás, con otro aspecto (su `Look`): "forjamares:Stuck", "farolero:Gape:1".
local SHOW = {
	"pescador",
	"entrenador",
	"banista",
	"costurera",
	"diva",
	"viuda",
	"inquilino",
	"chasquido",
	"manta",
	"pulpini",
	"farolero:Gape:1", -- con el aspecto 0 está disfrazado de cofre
	"forjamares",
	"Tragamares",
	"piojeza",
}
local TIER = 4 -- nivel de los bichos (1 a 6): cambia sus colores y su tamaño. Los jefes solo tienen uno
local GAP = 16

local storage = game:GetService("ReplicatedStorage")
local scripts = game:GetService("StarterPlayer").StarterPlayerScripts
local services = { workspace, storage, scripts, game:GetService("SoundService") }
local kept = {}
for _, service in services do
	for _, child in service:GetChildren() do
		kept[child] = child.Name ~= "Vitrina"
	end
end

-- `require` recuerda la primera versión de cada módulo: por eso se cargan copias.
local shared = storage.Shared
local client = scripts.Client:Clone()
client.Parent = scripts
shared.Name = "SharedEnEspera"
local fresh = shared:Clone()
fresh.Name = "Shared"
fresh.Parent = storage

local stand = Instance.new("Folder")
stand.Name = "Vitrina"
stand.Archivable = false -- ni se guarda con el lugar ni se publica

local function parts(model)
	local list = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(list, item)
		end
	end
	return list
end

local function build(entry)
	local id, posture, look = entry:match("^(%w+):?(%w*):?(%d*)$")
	if id == "Tragamares" then
		return require(client.View.BossView).portrait()
	end
	local def = require(fresh.Config.MonsterConfig).Species[id]
	local tier = math.clamp(TIER, 1, #def.Variants)
	local scale = def.Variants[tier].Scale
	local puppet = require(client.View.MonsterModels).create(id, tier, scale)
	local skin = require(client.View.Bosses).Skins[id]
	local whole = CFrame.identity
	if skin then -- su propia animación lo coloca, como en el juego
		local poses = require(fresh.Config.PoseConfig)
		local frame = skin.Animate({
			Id = 1,
			Species = id,
			Def = def,
			Tier = tier,
			Scale = scale,
			Skin = skin,
			Puppet = puppet,
			Holder = Instance.new("Folder"),
			Pose = poses[if posture == "" then "Idle" else posture],
			Look = tonumber(look) or 0,
			Speed = 0,
			Base = CFrame.identity,
			Whole = CFrame.identity,
			Center = Vector3.zero,
			Shown = true,
		}, 1, 0, 4)
		whole = frame.Rotation + frame.Position * scale
	end
	for _, piece in puppet.Pieces do
		local bone = piece.Bone
		piece.Part.CFrame = (bone.World or whole * bone.Pivot * bone.Pose) * piece.Offset
		if piece.Part.Position.Y < -1000 then -- lo que ahora no lleva encima
			piece.Part:Destroy()
		end
	end
	return puppet.Model
end

local lines, x = {}, 0
local ok, problem = pcall(function()
	for _, id in SHOW do
		local model = build(id)
		model.Name = id
		model.Parent = stand
		local box, size = model:GetBoundingBox()
		local shift = Vector3.new(x + size.X / 2, size.Y / 2, 0) - box.Position * Vector3.new(1, 1, 0)
		for _, part in parts(model) do
			part.CFrame += shift
		end
		local measure = `{math.round(size.X)} × {math.round(size.Y)} × {math.round(size.Z)}`
		table.insert(lines, `{id}: centro en x = {math.round(x + size.X / 2)}, mide {measure}, {#parts(model)} piezas`)
		x += size.X + GAP
	end
	local person = Instance.new("Part") -- del tamaño de un jugador, para comparar
	person.Name = "Persona"
	person.Size = Vector3.new(4, 5.5, 1)
	person.Position = Vector3.new(-GAP / 2, 2.75, 0)
	person.Anchored = true
	person.Color = Color3.fromRGB(240, 200, 60)
	person.Parent = stand
end)

-- Fuera las copias, la vitrina anterior y lo que hayan creado los módulos al cargarse.
for _, service in services do
	for _, child in service:GetChildren() do
		if not kept[child] then
			child:Destroy()
		end
	end
end
shared.Name = "Shared"
stand.Parent = workspace
local report = if ok then table.concat(lines, "\n") else `No se pudo: {problem}`
print(report)
return report
