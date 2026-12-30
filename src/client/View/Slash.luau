--!strict
-- Los tajos de las armas cuerpo a cuerpo: medias lunas que persiguen al filo, líneas de corte y marcas en el suelo. Cada arma
-- corta con lo suyo: la espada morada, con rayos; el sable, con viento; el ancla, con agua y espuma; el hacha, con hielo del mar
-- hondo, y la espada de fuego, con llamas.
--
-- Solo es dibujo: a quién se le da lo mira View/WeaponView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Fx = require(script.Parent.Fx)
local Glow = require(script.Parent.Glow)
local Input = require(script.Parent.Parent.Controllers.Input)
local Make = require(script.Parent.Make)

local A, UP, TAU = CFrame.Angles, Vector3.yAxis, math.pi * 2
local rgb = Color3.fromRGB
local PARKED = CFrame.new(0, -4000, 0)

export type Style = {
	Layers: { Glow.Layer }, -- la primera es el resplandor: con el dedo no se dibuja, que cuesta
	Thick: number,
	Halo: Color3, -- el resplandor que la envuelve
	Line: Color3, -- las líneas de corte
	Kind: string, -- lo que salta de la punta (Fx.emit)
	Tint: Color3?,
	Chips: { Color3 }, -- trocitos del último golpe
}

local WHITE = rgb(255, 255, 255)

local Slash = {}

Slash.Styles = {
	espada = {
		Thick = 1.15,
		Layers = {
			{ Width = 0.66, Out = 0.07, Color = rgb(58, 8, 176), Clear = 0.5, Lit = 0.3 },
			{ Width = 0.46, Out = 0.03, Color = rgb(104, 28, 236), Clear = 0.2, Lit = 0.35 },
			{ Width = 0.25, Color = rgb(184, 104, 255), Clear = 0.08, Lit = 0.6 },
			{ Width = 0.1, Color = rgb(255, 236, 255), Clear = 0 },
		},
		Halo = rgb(116, 40, 240),
		Line = rgb(196, 130, 255),
		Kind = "Spark",
		Tint = rgb(190, 140, 255),
		Chips = { rgb(104, 44, 160), rgb(150, 96, 200), rgb(62, 22, 96) },
	},
	sable = {
		Thick = 0.8,
		Layers = {
			{ Width = 0.52, Out = 0.05, Color = rgb(12, 110, 128), Clear = 0.6, Lit = 0.3 },
			{ Width = 0.24, Out = 0.015, Color = rgb(92, 226, 218), Clear = 0.3, Lit = 0.5 },
			{ Width = 0.08, Color = WHITE, Clear = 0 },
			-- Rachas por dentro, como el viento en un dibujo
			{ Width = 0.06, Out = -0.3, Color = rgb(196, 255, 248), Clear = 0.25 },
			{ Width = 0.05, Out = -0.47, Color = rgb(150, 240, 234), Clear = 0.4 },
		},
		Halo = rgb(40, 190, 186),
		Line = rgb(170, 255, 246),
		Kind = "Spark",
		Tint = rgb(180, 255, 246),
		Chips = { rgb(150, 226, 216), rgb(222, 240, 232), rgb(92, 178, 172) },
	},
	ancla = {
		Thick = 1.15,
		Layers = {
			{ Width = 0.8, Out = 0.05, Color = rgb(6, 62, 98), Clear = 0.45, Lit = 0.1 },
			{ Width = 0.56, Out = 0.02, Color = rgb(20, 122, 158), Clear = 0.25, Lit = 0.2 },
			{ Width = 0.3, Color = rgb(96, 208, 220), Clear = 0.18, Lit = 0.4 },
			{
				Width = 0.3,
				Out = 0.1,
				Color = rgb(238, 252, 255),
				Clear = 0.05,
				Lit = 0.4,
				Texture = Glow.Cloud,
				Repeat = 2,
			},
			{ Width = 0.07, Color = WHITE, Clear = 0 },
		},
		Halo = rgb(30, 150, 180),
		Line = rgb(150, 236, 246),
		Kind = "Foam",
		Tint = rgb(140, 206, 220),
		Chips = { rgb(150, 225, 245), rgb(230, 250, 255), rgb(70, 170, 200) },
	},
	hacha = {
		Thick = 1.05,
		Layers = {
			{ Width = 0.64, Out = 0.06, Color = rgb(8, 44, 140), Clear = 0.5, Lit = 0.3 },
			{ Width = 0.44, Out = 0.025, Color = rgb(28, 110, 230), Clear = 0.22, Lit = 0.35 },
			{ Width = 0.24, Color = rgb(120, 206, 255), Clear = 0.1, Lit = 0.6 },
			{ Width = 0.09, Color = rgb(240, 252, 255), Clear = 0 },
		},
		Halo = rgb(36, 126, 240),
		Line = rgb(150, 218, 255),
		Kind = "Spark",
		Tint = rgb(150, 218, 255),
		Chips = { rgb(130, 200, 246), rgb(220, 242, 255), rgb(50, 120, 210) },
	},
	espadafuego = {
		Thick = 1,
		Layers = {
			{ Width = 0.95, Out = 0.24, Color = rgb(255, 92, 16), Clear = 0, Texture = Glow.Wisps, Repeat = 2 },
			{ Width = 0.46, Out = 0.03, Color = rgb(196, 34, 2), Clear = 0.2, Lit = 0.4 },
			{ Width = 0.27, Color = rgb(255, 128, 20), Clear = 0.06, Lit = 0.6 },
			{ Width = 0.1, Color = rgb(255, 244, 196), Clear = 0 },
		},
		Halo = rgb(240, 84, 14),
		Line = rgb(255, 176, 84),
		Kind = "Fire",
		Chips = { rgb(255, 150, 50), rgb(226, 74, 14), rgb(120, 30, 10) },
	},
} :: { [string]: Style }

-- Medias lunas --------------------------------------------------------------------------------------

type Blade = { Holder: Part, Shape: Glow.Crescent }
local spare: { [string]: { Blade } } = {}

local function holder(): Part
	return Make.part(Make.Folder, Vector3.one * 0.2, PARKED, WHITE, { Transparency = 1 })
end

local function take(id: string, wide: boolean): (Blade, string)
	local touch = Input.isTouch()
	local key = id .. (if wide then "O" else "C") .. (if touch then "t" else "")
	local blade = spare[key] and table.remove(spare[key])
	if not blade then
		local layers = Slash.Styles[id].Layers
		if touch then
			layers = table.move(layers, 2, #layers, 1, {})
		end
		local made = holder()
		blade = { Holder = made, Shape = Glow.crescent(made, 4, math.rad(if wide then 340 else 170), layers) }
	end
	return blade :: Blade, key
end

local function give(blade: Blade, key: string)
	blade.Holder.CFrame = PARKED
	for _, piece in blade.Shape.Beams do
		piece.Enabled = false
	end
	spare[key] = spare[key] or {}
	table.insert(spare[key], blade)
end

export type Cut = {
	Frame: () -> CFrame, -- desde el pecho, mirando hacia donde se pega
	Radius: number,
	Arc: number, -- en grados
	Tilt: number, -- con cuánto ladeo (con pi, de derecha a izquierda)
	Lean: number?, -- cuánto se levanta por delante: quien pega lo ve desde detrás, y tumbado del todo solo vería una raya
	Time: number,
	Power: number?, -- 1 = normal; el último golpe del combo, más
	Delay: number?,
}

-- La media luna nace donde empieza el gesto, corre detrás del filo, y la cola la alcanza: se queda en un hilo y se apaga.
function Slash.cut(id: string, cut: Cut)
	local style = Slash.Styles[id]
	local power = cut.Power or 1
	local half = math.rad(cut.Arc) / 2
	-- Los de vuelta entera se apagan donde están: si la cola los alcanzase, lo más gordo acabaría encima de la cámara
	local around = cut.Arc > 200
	local blade, key = take(id, around)
	local lay = A(0, 0, cut.Tilt) * A(cut.Lean or 0, 0, 0)
	local age, sparks = -(cut.Delay or 0), 0
	Fx.run(function(dt)
		age += dt
		if age < 0 then
			return nil
		end
		local t = math.min(age / cut.Time, 1)
		if t >= 1 then
			give(blade, key)
			return true
		end
		local lead = 1 - (1 - math.min(t * 2.1, 1)) ^ 2.4
		local tail = math.clamp((t - 0.34) / 0.66, 0, 1) ^ 1.5 * (if around then 0.4 else 0.94)
		local fat = math.min(t * 7, 1) * (1 - math.clamp((t - 0.42) / 0.58, 0, 1) ^ 1.3 * 0.9)
		local radius = cut.Radius * (0.9 + 0.13 * lead)
		local base = cut.Frame() * lay
		blade.Holder.CFrame = base
		local from, to = half * (tail * 2 - 1), half * (lead * 2 - 1)
		Glow.bend(blade.Shape, radius, from, math.max(to, from + 0.05), style.Thick * power * fat)
		local late = if around then 0.45 else 0.72
		local shine = 1 - math.clamp((t - late) / (1 - late), 0, 1)
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else base.Position + UP * 99
		Glow.show(blade.Shape, base, eye, shine)
		-- De la punta salta algo mientras corre, menos al pasar junto a la cámara: de cerca taparía la pantalla
		sparks += dt
		if t < 0.5 and sparks > 0.028 then
			sparks = 0
			local spot = base * (Vector3.new(math.sin(to), 0, -math.cos(to)) * radius)
			local size = (if power > 1 then 1 else 0.5) * (if style.Kind == "Foam" then 0.6 else 1)
			if (spot - eye).Magnitude > 9 then
				Fx.emit(style.Kind, spot, if style.Kind == "Spark" then 3 else 1, style.Tint, size)
			end
		end
		return nil
	end)
end

-- Líneas de corte -----------------------------------------------------------------------------------

type Line = { From: Attachment, To: Attachment, Glow: Beam, Core: Beam }
local lines: { Line } = {}
local rack: Part? = nil

-- Una línea afilada que aparece de golpe, entera, y se va estrechando.
function Slash.line(from: Vector3, to: Vector3, width: number, color: Color3, time: number, delay: number?)
	local line = table.remove(lines)
	if not line then
		local base = rack
		if not base then
			base = holder()
			rack = base
		end
		local spot = base :: Part
		local outer, core = Glow.streak(spot, UP, -UP, 1, color), Glow.streak(spot, UP, -UP, 1, WHITE)
		core.Attachment0, core.Attachment1 = outer.Attachment0, outer.Attachment1
		core.ZOffset = 0.1
		line = { From = outer.Attachment0, To = outer.Attachment1, Glow = outer, Core = core } :: Line
	end
	local shown = line :: Line
	shown.Glow.Color = ColorSequence.new(color)
	local age = -(delay or 0)
	Glow.lit(shown.Glow, 0)
	Glow.lit(shown.Core, 0)
	Fx.run(function(dt)
		age += dt
		if age < 0 then
			return nil
		end
		local t = age / time
		if t >= 1 then
			Glow.lit(shown.Glow, 0)
			Glow.lit(shown.Core, 0)
			table.insert(lines, shown)
			return true
		end
		local open = math.min(t * 6, 1)
		local middle = (from + to) / 2
		shown.From.WorldPosition, shown.To.WorldPosition = middle:Lerp(from, open), middle:Lerp(to, open)
		local fine = width * (1 - t) ^ 1.6
		shown.Glow.Width0, shown.Glow.Width1 = fine, fine
		shown.Core.Width0, shown.Core.Width1 = fine * 0.42, fine * 0.42
		Glow.lit(shown.Glow, 1 - t * 0.5)
		Glow.lit(shown.Core, 1)
		return nil
	end)
end

-- El corte que se ve en quien lo recibe: una línea que lo cruza, con el ladeo del tajo, y lo que salta.
function Slash.hit(id: string, at: Vector3, tilt: number, strong: boolean)
	local style = Slash.Styles[id]
	local camera = Workspace.CurrentCamera
	if not style or not camera then
		return
	end
	local side = camera.CFrame:VectorToWorldSpace(Vector3.new(math.cos(tilt), math.sin(tilt), 0))
	local reach = if strong then 7.5 else 4.6
	Slash.line(
		at - side * reach,
		at + side * reach,
		if strong then 2.6 else 1.7,
		style.Line,
		if strong then 0.3 else 0.22
	)
	local foam = style.Kind == "Foam"
	Fx.emit(if foam then "Spark" else style.Kind, at, if strong then 9 else 5, style.Tint, if strong then 1.5 else 1)
	if foam then
		Fx.emit("Foam", at, 2, style.Tint, 0.5) -- con más, de cerca lo taparía todo
	end
	if strong then
		Fx.bits(at, 6, { Colors = style.Chips, Glow = true, Speed = 26, Up = 22, Size = 0.5, Life = 0.6 })
	end
end

-- Muchos cortes a la vez a lo largo de un camino, un instante después de haberlo pasado.
function Slash.flurry(id: string, from: Vector3, to: Vector3, count: number, delay: number)
	local style = Slash.Styles[id]
	local along = to - from
	if along.Magnitude < 1 then
		return
	end
	local frame = CFrame.lookAlong(from, along.Unit)
	for index = 1, count do
		local k = (index - 0.4) / count
		local spin = (if index % 2 == 0 then 1 else -1) * (0.35 + math.random() * 0.8)
		local spot = frame * CFrame.new((math.random() - 0.5) * 3, (math.random() - 0.3) * 3, -k * along.Magnitude)
		local way = (spot * A(0, (math.random() - 0.5) * 0.9, spin)).RightVector
		local reach = 6 + math.random() * 4
		local wait = delay + index * 0.018
		Slash.line(spot.Position - way * reach, spot.Position + way * reach, 1.5, style.Line, 0.26, wait)
	end
end

-- La cicatriz ---------------------------------------------------------------------------------------
-- Una marca de luz en el suelo que se va abriendo detrás de algo que vuela.

type Scar = { Spots: { Attachment }, Glows: { Beam }, Cores: { Beam } }
local scars: { Scar } = {}
local NODES, GAP = 15, 8.5 -- con esto cubre todo el vuelo del Fénix

export type Trace = { Reach: (at: Vector3) -> (), Close: () -> () }

-- `each` recibe cada punto por el que pasa, con su normal. Sobre el barco o el agua no hay marca.
function Slash.scar(color: Color3, light: Color3, width: number, time: number, each: ((Vector3, Vector3) -> ())?): Trace
	local scar = table.remove(scars)
	if not scar then
		local base = holder()
		base.CFrame = CFrame.identity
		scar = { Spots = {}, Glows = {}, Cores = {} } :: Scar
		for index = 1, NODES do
			scar.Spots[index] = Make.attachment(base, CFrame.identity)
			if index > 1 then
				for level, list in { scar.Glows, scar.Cores } do
					local piece = Instance.new("Beam")
					piece.Attachment0, piece.Attachment1 = scar.Spots[index - 1], scar.Spots[index]
					piece.FaceCamera, piece.Segments, piece.LightInfluence = false, 1, 0
					piece.LightEmission = if level == 1 then 0.4 else 1
					piece.Transparency = NumberSequence.new(if level == 1 then 0.25 else 0)
					piece.ZOffset = level * 0.05
					piece.Enabled = false
					piece.Parent = base
					table.insert(list, piece)
				end
			end
		end
	end
	local shown = scar :: Scar
	for index, piece in shown.Glows do
		piece.Color, shown.Cores[index].Color = ColorSequence.new(color), ColorSequence.new(light)
	end
	local born: { number } = {}
	local last: Vector3? = nil
	local age, closed = 0, false
	local function thick(index: number): number
		local since = age - born[index]
		return math.min(since / 0.06, 1)
			* (1 - math.clamp(since / time, 0, 1) ^ 2)
			* (0.75 + 0.25 * (index * 7 % 3 - 1))
	end
	Fx.run(function(dt)
		age += dt
		local alive = not closed
		for index = 2, #born do
			local near, far = thick(index - 1), thick(index)
			local lit = near + far > 0.02
			alive = alive or lit
			local glow, core = shown.Glows[index - 1], shown.Cores[index - 1]
			glow.Enabled, core.Enabled = lit, lit
			glow.Width0, glow.Width1 = near * width, far * width
			core.Width0, core.Width1 = near * width * 0.3, far * width * 0.3
		end
		if not alive then
			for index, piece in shown.Glows do
				piece.Enabled, shown.Cores[index].Enabled = false, false
			end
			table.insert(scars, shown)
			return true
		end
		return nil
	end)
	return {
		Reach = function(at)
			if closed or #born >= NODES or (last and (at - last).Magnitude < GAP) then
				return
			end
			local hit = Workspace:Raycast(at + UP * 2, UP * -16, SimWorld.groundParams)
			if not hit or not hit.Instance.Anchored or hit.Material == Enum.Material.Water then
				return
			end
			local spot = hit.Position + hit.Normal * 0.12
			local before = last
			last = at
			table.insert(born, age)
			local side = (if before then at - before else Vector3.zAxis):Cross(hit.Normal)
			side = if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis
			local wobble = side * ((#born % 2 * 2 - 1) * width * 0.32)
			shown.Spots[#born].CFrame = CFrame.fromMatrix(spot + wobble, side:Cross(hit.Normal), side)
			if each then
				each(spot, hit.Normal)
			end
		end,
		Close = function()
			closed = true
		end,
	}
end

-- La grieta ----------------------------------------------------------------------------------------
-- El suelo se abre en estrella, del golpe hacia fuera, con luz dentro.

type Crack = { Spots: { { Attachment } }, Darks: { { Beam } }, Cores: { { Beam } } }
local cracks: { Crack } = {}
local RAYS, STEPS = 7, 5

local function newCrack(): Crack
	local base = holder()
	base.CFrame = CFrame.identity
	local made: Crack = { Spots = {}, Darks = {}, Cores = {} }
	for ray = 1, RAYS do
		local spots: { Attachment }, darks: { Beam }, cores: { Beam } = {}, {}, {}
		for step = 0, STEPS do
			table.insert(spots, Make.attachment(base, CFrame.identity))
			if step == 0 then
				continue
			end
			for level, list in { darks, cores } do
				local piece = Instance.new("Beam")
				piece.Attachment0, piece.Attachment1 = spots[step], spots[step + 1]
				piece.FaceCamera, piece.Segments, piece.LightInfluence = false, 1, 0
				piece.LightEmission = if level == 1 then 0 else 1
				piece.Transparency = NumberSequence.new(if level == 1 then 0.15 else 0)
				piece.ZOffset = level * 0.05
				piece.Enabled = false
				piece.Parent = base
				table.insert(list, piece)
			end
		end
		made.Spots[ray], made.Darks[ray], made.Cores[ray] = spots, darks, cores
	end
	return made
end

-- Devuelve dónde acaba cada brazo. En la cubierta o sobre el agua no hay grieta que abrir, solo esos puntos.
function Slash.crack(center: Vector3, radius: number, color: Color3, light: Color3, time: number): { Vector3 }
	local ends: { Vector3 } = {}
	local hit = Workspace:Raycast(center + UP * 2, UP * -8, SimWorld.groundParams)
	local solid = hit ~= nil and hit.Instance.Anchored and hit.Material ~= Enum.Material.Water
	local crack = if solid then table.remove(cracks) or newCrack() else nil
	local first = math.random() * TAU
	for ray = 1, RAYS do
		local reach = radius * (0.72 + 0.28 * (ray * 5 % 3) / 2)
		local angle = first + (ray + (math.random() - 0.5) * 0.4) / RAYS * TAU
		local at = center
		for step = 0, STEPS do
			-- Cada tramo se tuerce para un lado, unos más que otros
			local twist = (if step % 2 == ray % 2 then 1 else -1) * (0.1 + math.random() * 0.2)
			local bent = angle + (if step == 0 then 0 else twist)
			local out = Vector3.new(math.cos(bent), 0, math.sin(bent))
			local flat = center + out * reach * (step / STEPS) ^ 1.15
			local floor = if step > 0 and solid
				then Workspace:Raycast(flat + UP * 4, UP * -12, SimWorld.groundParams)
				else hit
			local normal = if floor then floor.Normal else UP
			at = (if floor then Vector3.new(flat.X, floor.Position.Y, flat.Z) else flat) + normal * 0.12
			if crack then
				local side = out:Cross(normal)
				side = if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis
				crack.Spots[ray][step + 1].CFrame = CFrame.fromMatrix(at, side:Cross(normal), side)
			end
		end
		table.insert(ends, at)
	end
	if not crack then
		return ends
	end
	local shown = crack :: Crack
	for ray = 1, RAYS do
		for step = 1, STEPS do
			shown.Darks[ray][step].Color = ColorSequence.new(color)
			shown.Cores[ray][step].Color = ColorSequence.new(light)
		end
	end
	local age = 0
	Fx.run(function(dt)
		age += dt
		local gone = math.clamp((age - time * 0.45) / (time * 0.55), 0, 1)
		local function thick(step: number): number
			local open = math.clamp((age - step * 0.02) / 0.07, 0, 1)
			local uneven = 0.8 + 0.4 * (step * 3 % 4) / 3
			return radius * 0.075 * uneven * (1 - step / STEPS * 0.9) * open * (1 - gone * gone)
		end
		for ray = 1, RAYS do
			for step = 1, STEPS do
				local near, far = thick(step - 1), thick(step)
				local dark, core = shown.Darks[ray][step], shown.Cores[ray][step]
				local lit = age < time and near + far > 0.02
				dark.Enabled, core.Enabled = lit, lit
				dark.Width0, dark.Width1 = near, far
				-- La luz se apaga antes que se cierra
				local glow = 0.46 * (1 - gone)
				core.Width0, core.Width1 = near * glow, far * glow
			end
		end
		if age >= time then
			table.insert(cracks, shown)
			return true
		end
		return nil
	end)
	return ends
end

-- El surtidor ---------------------------------------------------------------------------------------
-- Un chorro de agua y luz que sale por una grieta: sube de golpe, se despega del suelo y se deshace en gotas.

local SPOUT: { { Wide: number, Color: Color3, Clear: number } } = {
	{ Wide = 2.1, Color = rgb(16, 120, 156), Clear = 0.15 },
	{ Wide = 1.1, Color = rgb(96, 214, 228), Clear = 0 },
	{ Wide = 0.5, Color = rgb(226, 250, 255), Clear = 0 },
}
local spouts: { { Beam } } = {}

local function newSpout(): { Beam }
	local base = holder()
	base.CFrame = CFrame.identity
	local made: { Beam } = {}
	for level, layer in SPOUT do
		made[level] = Glow.streak(base, UP, -UP, 1, layer.Color, layer.Clear)
		made[level].ZOffset = level * 0.1
		Glow.lit(made[level], 0)
	end
	return made
end

function Slash.spout(from: Vector3, way: Vector3, length: number, width: number, time: number, delay: number?)
	local made = table.remove(spouts) or newSpout()
	local age = -(delay or 0)
	Fx.run(function(dt)
		age += dt
		if age < 0 then
			return nil
		end
		local up = 1 - (1 - math.min(age / (time * 0.4), 1)) ^ 3
		local off = math.clamp((age - time * 0.35) / (time * 0.65), 0, 1)
		local low, high = from + way * length * 0.8 * off * off, from + way * length * (up + 0.12 * off)
		local camera = Workspace.CurrentCamera
		-- La cámara puede pasar por encima al saltar: pegado a ella no tiene que verse
		local far = if camera then (camera.CFrame.Position - (low + high) / 2).Magnitude else 99
		local shown = (1 - off * off) * math.clamp((far - 6) / 6, 0, 1)
		for level, layer in SPOUT do
			local piece = made[level]
			local wide = width * layer.Wide * (1 - off * 0.55);
			(piece.Attachment0 :: Attachment).Position = low;
			(piece.Attachment1 :: Attachment).Position = high
			piece.Width0, piece.Width1 = wide, wide * 0.75
			Glow.lit(piece, if age < time then shown else 0)
		end
		if age - dt < time * 0.3 and age >= time * 0.3 then
			Fx.emit("Spark", high, 3, SPOUT[2].Color, 0.9)
		end
		if age >= time then
			table.insert(spouts, made)
			return true
		end
		return nil
	end)
end

return Slash
