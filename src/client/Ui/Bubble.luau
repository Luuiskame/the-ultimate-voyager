--!strict
-- Bocadillo de lo que dice un jefe, sobre su cabeza. Uno a la vez: lo nuevo sustituye a lo anterior.
local Workspace = game:GetService("Workspace")

local Fx = require(script.Parent.Parent.View.Fx)
local Make = require(script.Parent.Parent.View.Make)
local Kit = require(script.Parent.Kit)

local Bubble = {}

local current = 0

-- `where` = dónde va en cada momento (nil: ya no hay a quién ponérselo).
function Bubble.say(where: () -> Vector3?, text: string)
	local start = where()
	if not start then
		return
	end
	current += 1
	local mine = current
	local holder = Make.part(Make.Folder, Vector3.one * 0.2, CFrame.new(start), Kit.Colors.Ink, { Transparency = 1 })
	local gui = Kit.make("BillboardGui", {
		Size = UDim2.fromOffset(640, 90),
		SizeOffset = Vector2.new(0, 0.5),
		LightInfluence = 0,
		AlwaysOnTop = true,
		MaxDistance = 240,
		Adornee = holder,
		Parent = holder,
	})
	local scale = Kit.make("UIScale", { Scale = 0.2 })
	local frame = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Kit.Colors.Ink,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Parent = gui,
	}, {
		Kit.make("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Kit.make("UIStroke", { Color = Kit.Colors.Line, Thickness = 1.5 }),
		Kit.padding(14, 8),
		scale,
	})
	Kit.make("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		FontFace = Kit.Font,
		Text = text,
		TextColor3 = Kit.Colors.White,
		TextSize = 20,
		TextWrapped = false,
		Parent = frame,
	})
	local goal = Kit.fit(0.78, 1.1)
	Kit.tween(scale, 0.22, { Scale = goal }, Enum.EasingStyle.Back)
	local age, life = 0, 1.7 + #text * 0.035
	Fx.run(function(dt)
		age += dt
		local spot = where()
		if age > life or not spot or mine ~= current then
			holder:Destroy()
			return true
		end
		-- Con el jefe encima, el bocadillo se saldría por arriba: se acerca a su cabeza.
		local camera = Workspace.CurrentCamera
		local near = if camera then math.clamp((camera.CFrame.Position - spot).Magnitude / 40, 0.55, 1) else 1
		holder.CFrame = CFrame.new(spot - Vector3.yAxis * (1 - near) * 6)
		return nil
	end)
end

return Bubble
