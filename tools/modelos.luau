--!strict
-- Rehace en Roblox los modelos de blender/taller. Va dentro del lugar que crea `node tools/modelos.js`, y se ejecuta sin dar a
-- Play, en la barra de comandos: require(game.ServerStorage.Hacer)(). Después se guarda el lugar y esa herramienta los saca de ahí.
--
-- Cada sólido es un bloque al que se le cortan las caras que le sobran; los que comparten hueso y material se unen en una sola
-- pieza, que conserva el color de cada uno. Se trabaja a tamaño x8, porque los cortes muy pequeños salen mal, y al final se encoge.
local GeometryService = game:GetService("GeometryService")
local Workspace = game:GetService("Workspace")

local ESCALA = 8
local OPCIONES = {
	SplitApart = false,
	CollisionFidelity = Enum.CollisionFidelity.Box,
	RenderFidelity = Enum.RenderFidelity.Automatic,
}

local function marco(n: { number }): CFrame
	return CFrame.new(n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9], n[10], n[11], n[12])
end

-- Un bloque enorme pegado por fuera a esa cara, enfrente del centro de la pieza.
local function corte(giro: CFrame, centro: Vector3, plano: { number }, lado: number, color: Color3): Part
	local normal = Vector3.new(plano[1], plano[2], plano[3])
	local lejos = plano[4] * ESCALA - normal:Dot(centro) + lado / 2
	local arriba = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local pieza = Instance.new("Part")
	pieza.Size = Vector3.one * lado
	pieza.CFrame = giro * CFrame.lookAlong(centro + normal * lejos, normal, arriba)
	pieza.Color = color
	return pieza
end

local function solido(datos: any): BasePart
	local r = datos.r
	local giro = CFrame.new(0, 0, 0, r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9])
	local desde, hasta = Vector3.new(table.unpack(datos.lo)) * ESCALA, Vector3.new(table.unpack(datos.hi)) * ESCALA
	local bloque = Instance.new("Part")
	bloque.Size = hasta - desde
	bloque.CFrame = giro * CFrame.new((desde + hasta) / 2)
	bloque.Color = Color3.fromHex(datos.c)
	if #datos.p == 0 then
		return bloque
	end
	local cortes = {}
	local lado = bloque.Size.Magnitude * 2.5
	for _, plano in datos.p do
		table.insert(cortes, corte(giro, (desde + hasta) / 2, plano, lado, bloque.Color))
	end
	return GeometryService:SubtractAsync(bloque, cortes, OPCIONES)[1]
end

-- Une todas. Si alguna se resiste, se queda aparte: mejor una pieza de más que un hueco.
-- `dentro` = el sitio y el lado de un cubito que cabe en la primera. La unión se queda con el giro de la pieza por la que se
-- empieza: con ese cubo sin girar, sus medidas son las justas, y los retratos y los estantes la encuadran bien.
local function unir(piezas: { BasePart }, dentro: { number }): { BasePart }
	if #piezas == 1 then
		return piezas
	end
	local resto = table.clone(piezas)
	local primera = Instance.new("Part")
	primera.Size = Vector3.one * dentro[4] * ESCALA
	primera.Position = Vector3.new(dentro[1], dentro[2], dentro[3]) * ESCALA
	primera.Color = piezas[1].Color
	local bien, resultado = pcall(function()
		return GeometryService:UnionAsync(primera, resto, OPCIONES)[1]
	end)
	if bien and resultado then
		return { resultado }
	end
	local junta, sueltas = primera, {}
	for _, pieza in resto do
		local cabe, nueva = pcall(function()
			return GeometryService:UnionAsync(junta, { pieza }, OPCIONES)[1]
		end)
		if cabe and nueva then
			junta = nueva
		else
			table.insert(sueltas, pieza)
		end
	end
	table.insert(sueltas, 1, junta)
	return sueltas
end

local function modelo(nombre: string, datos: any): (Model, string)
	local model = Instance.new("Model")
	model.Name = nombre
	local mango = Instance.new("Part")
	mango.Name = "Mango"
	mango.Size = Vector3.one * 0.2
	mango.Transparency = 1
	mango.Anchored = true
	mango.CanCollide, mango.CanQuery, mango.CanTouch, mango.CastShadow = false, false, false, false
	mango.Parent = model
	model.PrimaryPart = mango
	for tipo, lista in { [""] = datos.puntos, Hueso_ = datos.huesos } do
		for punto, donde in lista do
			local attachment = Instance.new("Attachment")
			attachment.Name = tipo .. punto
			attachment.CFrame = marco(donde)
			attachment.Parent = mango
		end
	end

	local grupos: { [string]: { BasePart } } = {}
	local semillas: { [string]: { number } } = {}
	local orden = {}
	for _, dato in datos.solidos do
		local clave = dato.h .. "|" .. dato.m
		if not grupos[clave] then
			grupos[clave] = {}
			semillas[clave] = dato.i
			table.insert(orden, clave)
		end
		table.insert(grupos[clave], solido(dato))
	end
	local triangulos, numero = 0, 0
	for _, clave in orden do
		local hueso, material = table.unpack(string.split(clave, "|"))
		for _, pieza in unir(grupos[clave], semillas[clave]) do
			pieza.Name = if hueso ~= "" then hueso elseif material == "Neon" then "Brillo" else "Cuerpo"
			pieza.Material = (Enum.Material :: any)[material]
			pieza.Transparency = if material == "Glass" then 0.4 else 0
			pieza.Size /= ESCALA
			pieza.CFrame = pieza.CFrame.Rotation + pieza.Position / ESCALA
			pieza.Anchored = true
			pieza.CanCollide, pieza.CanQuery, pieza.CanTouch = false, false, false
			pieza.CastShadow = material ~= "Neon" and material ~= "Glass"
			if hueso ~= "" then
				pieza:SetAttribute("Hueso", hueso)
			end
			if pieza:IsA("PartOperation") then
				triangulos += pieza.TriangleCount
			else
				triangulos += 12
			end
			numero += 1
			pieza.Parent = model
		end
	end
	return model, `{numero} piezas, {triangulos} triángulos`
end

-- Un grupo por carpeta (MODELOS_Armas...), a la vista y en filas.
return function(): string
	local lista = (require :: any)(script.Parent.Lista)
	local claves: { string } = {}
	for clave in lista do
		table.insert(claves, clave)
	end
	table.sort(claves)
	for _, vieja in Workspace:GetChildren() do
		if string.sub(vieja.Name, 1, 8) == "MODELOS_" then
			vieja:Destroy()
		end
	end
	local informe = {}
	for indice, clave in claves do
		local grupo, nombre = table.unpack(string.split(clave, "/"))
		local bien, model: any, nota = pcall(modelo, nombre, lista[clave])
		if not bien then
			table.insert(informe, `{clave}: NO SALE, {model}`)
			continue
		end
		local carpeta = Workspace:FindFirstChild("MODELOS_" .. grupo)
		if not carpeta then
			carpeta = Instance.new("Folder")
			carpeta.Name = "MODELOS_" .. grupo
			carpeta.Parent = Workspace
		end
		table.insert(informe, `{clave}: {nota}`)
		model:PivotTo(
			CFrame.new((indice - 1) % 6 * 9, 40 - (indice - 1) // 6 * 5, 0) * CFrame.Angles(0, math.pi / 2, 0)
		)
		model.Parent = carpeta
		task.wait()
		-- Los cantos se redondean con el modelo ya puesto: antes no hace nada
		for _, pieza in if lista[clave].suave > 0 then model:GetDescendants() else {} do
			if pieza:IsA("PartOperation") then
				pieza.SmoothingAngle = lista[clave].suave
			end
		end
	end
	return table.concat(informe, "\n")
end
