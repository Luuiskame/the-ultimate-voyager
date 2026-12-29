--!strict
-- Retrato de quien habla o atiende, hecho con su propio modelo (View/NpcModels): cabeza y hombros, de medio lado.
-- Se dibuja una vez y no se mueve por dentro, así que no cuesta nada tenerlo en pantalla.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local StoryConfig = require(ReplicatedStorage.Shared.Config.StoryConfig)
local BossView = require(script.Parent.Parent.View.BossView)
local Bosses = require(script.Parent.Parent.View.Bosses)
local NpcModels = require(script.Parent.Parent.View.NpcModels)
local Kit = require(script.Parent.Kit)

local Portrait = {}

local FOV = 20

-- Los jefes que hablan, por su nombre.
local bosses: { [string]: string } = {}
for species in Bosses.Faces do
	local variants = MonsterConfig.Species[species].Variants
	bosses[variants[#variants].Name] = species
end

-- De qué jefe es ese nombre (nil = de ninguno).
function Portrait.boss(who: string): string?
	return bosses[who]
end

local function clear(frame: ViewportFrame)
	local before = frame:FindFirstChildOfClass("Model")
	if before then
		before:Destroy()
	end
end

-- Pone a alguien en el retrato. Sin modelo propio sale el vecino corriente.
function Portrait.set(frame: ViewportFrame, who: string)
	if frame:GetAttribute("Who") == who then
		return
	end
	frame:SetAttribute("Who", who)
	clear(frame)
	local camera = frame.CurrentCamera :: Camera
	local tan = math.tan(math.rad(FOV / 2))
	if who == StoryConfig.Villain then
		local model = BossView.portrait()
		model.Parent = frame
		-- De tres cuartos y desde abajo: que imponga.
		local focus = Vector3.new(0, 2, -32)
		local from = focus + CFrame.Angles(0, 0.62, 0) * Vector3.new(0, -14, -36 / tan)
		camera.CFrame = CFrame.lookAt(from, focus)
		return
	end
	if who == StoryConfig.Queen or who == StoryConfig.Shadow then
		local model = if who == StoryConfig.Queen then BossView.queen() else BossView.shadow()
		model.Parent = frame
		local focus = Vector3.new(0, 7.4, -1)
		local from = focus + CFrame.Angles(0, 0.4, 0) * Vector3.new(0, -1.5, -5.4 / tan)
		camera.CFrame = CFrame.lookAt(from, focus)
		return
	end
	local species = bosses[who]
	if species then
		BossView.bust(species).Parent = frame
		local face = Bosses.Faces[species]
		local from = face.At + CFrame.Angles(0, 0.42, 0) * Vector3.new(0, 0, -face.Size / 2 / tan)
		camera.CFrame = CFrame.lookAt(from, face.At)
		return
	end
	local rig = NpcModels.create(who)
	local limbs = NpcModels.pose(rig, CFrame.identity, 0, CFrame.identity, CFrame.identity, CFrame.identity)
	for _, piece in rig.Pieces do
		piece.Part.CFrame = limbs[piece.Limb] * piece.Offset
	end
	rig.Model.Parent = frame
	local focus = Vector3.new(0, 4.86, 0)
	local from = focus + CFrame.Angles(0, 0.36, 0) * Vector3.new(0, 0.5, -1.75 / tan)
	camera.CFrame = CFrame.lookAt(from, focus)
end

-- Retrato redondo: el marco (para colocarlo y darle color de fondo) y lo que enseña.
function Portrait.create(size: number, props: { [string]: any }): (Frame, ViewportFrame)
	local plate = Kit.make("Frame", {
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Kit.Colors.Ink,
		BorderSizePixel = 0,
	}, { Kit.corner(size), Kit.stroke(Kit.Colors.White, 1.5, 0.3) }) :: Frame
	local anyPlate: any = plate
	for name, value in props do
		if name ~= "Parent" then
			anyPlate[name] = value
		end
	end
	local frame = Instance.new("ViewportFrame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(176, 176, 186)
	frame.LightColor = Color3.fromRGB(255, 246, 226)
	frame.LightDirection = Vector3.new(0.6, -1, 1)
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = frame
	frame.CurrentCamera = camera
	Kit.corner(size).Parent = frame
	frame.Parent = plate
	if props.Parent then
		plate.Parent = props.Parent
	end
	return plate, frame
end

return Portrait
