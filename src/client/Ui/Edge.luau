--!strict
-- Dónde se pinta en pantalla la señal de algo que está en el mundo: encima, si se ve; si no, en el borde, señalando hacia allá.
-- Lo usan la flecha del objetivo (Ui/AimUi) y las caras de los compañeros (Ui/MateUi).
local Workspace = game:GetService("Workspace")

local Kit = require(script.Parent.Kit)

export type Spot = {
	Place: Vector2, -- dónde va la señal, desde la esquina de `screen`
	Way: Vector2, -- hacia dónde queda, si no se ve
	Inside: boolean, -- ¿se ve?
}

local Edge = {}

function Edge.find(screen: ScreenGui, point: Vector3): Spot
	-- En un teléfono con muesca, esta pantalla empieza antes que la que mide la cámara.
	local camera = Workspace.CurrentCamera
	local origin, size, view = screen.AbsolutePosition, screen.AbsoluteSize, camera.ViewportSize
	local spot = camera:WorldToScreenPoint(point)
	local x, y = spot.X - origin.X, spot.Y - origin.Y
	local margin = Vector2.new((size.X - view.X) / 2 + view.X * 0.08, size.Y * 0.14)
	if spot.Z > 0 and x > margin.X and x < size.X - margin.X and y > margin.Y and y < size.Y - margin.Y then
		return { Place = Vector2.new(x, y), Way = Vector2.zero, Inside = true }
	end
	local center = size / 2
	local offset = Vector2.new(x, y) - center
	if spot.Z <= 0 then
		offset = -offset
		if math.abs(offset.Y) < size.Y * 0.3 then
			offset = Vector2.new(offset.X, size.Y * 0.4)
		end
	end
	local way = if offset.Magnitude > 1 then offset.Unit else Vector2.new(0, 1)
	-- Por abajo se queda más arriba: ahí están la vida, las armas y los botones.
	local limit = center - Vector2.new(margin.X, if way.Y > 0 then size.Y * 0.28 else margin.Y)
	local reach = math.min(limit.X / math.max(math.abs(way.X), 0.001), limit.Y / math.max(math.abs(way.Y), 0.001))
	return { Place = center + way * reach, Way = way, Inside = false }
end

-- La aparta de los paneles y botones que pisaría (Kit.Solid). `side`, `above` y `below` = lo que ocupa alrededor de su centro.
function Edge.dodge(screen: ScreenGui, spot: Vector2, side: number, above: number, below: number): Vector2
	local x, y = spot.X, spot.Y
	for _ = 1, 5 do
		local moved = false
		for panel, way in Kit.Solid do
			local corner = panel.AbsolutePosition - screen.AbsolutePosition
			local far = corner + panel.AbsoluteSize
			local across = x > corner.X - side and x < far.X + side
			if panel.Visible and across and y > corner.Y - below and y < far.Y + above then
				moved = true
				if way == "Derecha" then
					x = far.X + side
				elseif way == "Izquierda" then
					x = corner.X - side
				elseif way == "Encima" then
					y = corner.Y - below
				else
					y = far.Y + above
				end
			end
		end
		if not moved then
			break
		end
	end
	return Vector2.new(x, y)
end

return Edge
