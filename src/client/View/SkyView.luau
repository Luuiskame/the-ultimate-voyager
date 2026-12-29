--!strict
-- El cielo, según dónde y con quién. De fábrica está despejado (default.project.json); en el lobby y en las islas con
-- cielo propio (RouteConfig, Sky) es una tarde morada, se cierra en el tramo de las arañas (RouteConfig.Gloom), algunos
-- jefes traen su propia luz y, en la batalla final, manda el servidor (atributo Mood de State).
-- Es la niebla clásica de Lighting, no una Atmosphere: esa no se dibuja en todos los equipos, y con ella las islas
-- lejanas no se verían azules.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Weather = require(script.Parent.Weather)

local rgb = Color3.fromRGB
local player = Players.LocalPlayer

local BEAT = 0.1
local PACE = 0.3 -- cuánto cambia por segundo, como mucho: al saltar de isla no cambia de golpe

type Look = { [string]: any }

-- Cada ambiente, solo con lo que cambia.
local LOOKS: { [string]: Look } = {
	-- El lobby: una tarde morada, con las nubes lilas y los faroles encendidos
	Lobby = {
		Brightness = 2.7,
		Ambient = rgb(156, 150, 166),
		OutdoorAmbient = rgb(152, 148, 172),
		FogColor = rgb(122, 142, 186),
		FogEnd = 2800,
		Hour = 15.4,
		Cover = 0.78,
		Density = 0.62,
		Clouds = rgb(176, 168, 206),
	},
	-- Isla Brisa, cuando el Tragamares ya se ha tragado la luz del faro
	Penumbra = {
		Brightness = 1.9,
		Ambient = rgb(124, 120, 146),
		OutdoorAmbient = rgb(112, 110, 142),
		FogColor = rgb(84, 94, 136),
		FogEnd = 2400,
		Hour = 17.2,
		Cover = 0.84,
		Density = 0.7,
		Clouds = rgb(132, 124, 168),
	},
	Nublado = {
		Brightness = 1.8,
		Ambient = rgb(126, 126, 138),
		OutdoorAmbient = rgb(104, 110, 126),
		FogColor = rgb(104, 122, 142),
		FogEnd = 2500,
		Saturation = -0.12,
		Cover = 0.84,
		Density = 0.74,
		Clouds = rgb(170, 176, 190),
	},
	-- La Manta Eléctrica: se cierra el cielo para que se vean los rayos
	Electrico = {
		Brightness = 1.7,
		Ambient = rgb(112, 114, 142),
		OutdoorAmbient = rgb(96, 100, 132),
		FogColor = rgb(94, 102, 142),
		FogEnd = 2100,
		Cover = 0.9,
		Density = 0.82,
		Clouds = rgb(142, 146, 178),
	},
	-- El Farolero: solo se ve bien lo que alumbra su farol
	Abismo = {
		Brightness = 0.7,
		Ambient = rgb(74, 80, 104),
		OutdoorAmbient = rgb(58, 66, 92),
		FogColor = rgb(26, 34, 54),
		FogEnd = 700,
		Hour = 17.9,
		Saturation = -0.08,
		Cover = 0.94,
		Density = 0.9,
		Clouds = rgb(74, 80, 106),
	},
	-- Forjamares: el aire de una fragua
	Fragua = {
		Brightness = 2.1,
		Ambient = rgb(150, 122, 112),
		OutdoorAmbient = rgb(134, 100, 88),
		FogColor = rgb(158, 94, 66),
		FogEnd = 1700,
		Hour = 17.2,
		Cover = 0.86,
		Density = 0.78,
		Clouds = rgb(202, 132, 104),
	},
	-- La batalla del mar
	Tormenta = {
		Brightness = 1.05,
		Ambient = rgb(98, 104, 126),
		OutdoorAmbient = rgb(78, 86, 110),
		FogColor = rgb(60, 72, 92),
		FogEnd = 1500,
		Hour = 17.3,
		Saturation = -0.1,
		Cover = 0.97,
		Density = 0.94,
		Clouds = rgb(88, 94, 112),
	},
	-- La isla de Su Piojeza: el sol se está poniendo y sus hilos brillan
	Calma = {
		Brightness = 2.4,
		Ambient = rgb(162, 144, 156),
		OutdoorAmbient = rgb(148, 132, 150),
		FogColor = rgb(152, 114, 122),
		FogEnd = 2200,
		Hour = 17.65,
		Cover = 0.72,
		Density = 0.7,
		Clouds = rgb(222, 168, 160),
	},
	-- El final: se hace de noche mientras la luz sube al faro…
	Noche = {
		Brightness = 1,
		Ambient = rgb(92, 90, 120),
		OutdoorAmbient = rgb(78, 78, 110),
		FogColor = rgb(52, 54, 84),
		FogEnd = 2000,
		Hour = 18.25,
		Cover = 0.6,
		Density = 0.6,
		Clouds = rgb(112, 104, 140),
	},
	-- …y al prenderse, amanece
	Alba = {
		Brightness = 2.7,
		Ambient = rgb(156, 142, 140),
		OutdoorAmbient = rgb(140, 128, 132),
		FogColor = rgb(222, 172, 142),
		FogEnd = 2800,
		Hour = 6.7,
		Cover = 0.56,
		Density = 0.5,
		Clouds = rgb(255, 222, 200),
	},
}
-- Jefes con luz propia: la traen con su música.
local THEMES = { Manta = "Electrico", Farolero = "Abismo", Forjamares = "Fragua" }
local RATE: { [string]: number } = { Noche = 0.6, Alba = 0.7 }

type Dial = { Key: string, Target: any, Name: string, Clear: any }
local dials: { Dial } = {}
local mix: { [string]: number } = {}

local SkyView = {}

local LIT = { Off = true, On = true } -- el faro de Isla Brisa todavía tiene su luz

-- Qué ambiente toca y con cuánta fuerza.
local function wanted(state: Instance): (string?, number)
	if player:GetAttribute("InVoyage") ~= true then
		return "Lobby", if state:GetAttribute("Role") == "Voyage" then 0 else 1
	end
	-- Quien se ha quedado sin vidas no tiene personaje: vale lo que esté mirando.
	local character = player.Character
	local root = character and character.PrimaryPart
	local here = if root then root.Position else Workspace.CurrentCamera.CFrame.Position
	local mood = state:GetAttribute("Mood")
	if type(mood) == "string" and LOOKS[mood] then
		return mood, 1
	end
	local theme = THEMES[state:GetAttribute("Music") :: string]
	if theme then
		return theme, 1
	end
	for _, stop in RouteConfig.Stops do
		if stop.Sky then
			local offset = (here - stop.Center) * Vector3.new(1, 0, 1)
			local near = 1 - math.clamp((offset.Magnitude - stop.Radius - 100) / 420, 0, 1)
			if near > 0 then
				local dark = stop.Kind == "Start" and not LIT[state:GetAttribute("Lighthouse") or "Off"]
				return if dark then "Penumbra" else stop.Sky, near
			end
		end
	end
	local gloom, z = RouteConfig.Gloom, here.Z
	local closing = math.clamp((z - gloom.From) / (gloom.To - gloom.From), 0, 1)
	local opening = math.clamp((z - gloom.Until) / (gloom.Clear - gloom.Until), 0, 1)
	return "Nublado", closing - opening
end

local function apply()
	for _, dial in dials do
		local clear = dial.Clear
		if typeof(clear) == "Color3" then
			local r, g, b = clear.R, clear.G, clear.B
			for name, weight in mix do
				local color: Color3? = LOOKS[name][dial.Key]
				if color then
					r += (color.R - clear.R) * weight
					g += (color.G - clear.G) * weight
					b += (color.B - clear.B) * weight
				end
			end
			dial.Target[dial.Name] = Color3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1))
		else
			local value = clear
			for name, weight in mix do
				local other = LOOKS[name][dial.Key]
				if other then
					value += (other - clear) * weight
				end
			end
			dial.Target[dial.Name] = value
		end
	end
end

function SkyView.start()
	local state = ReplicatedStorage:WaitForChild("State")
	local function add(key: string, target: Instance?, name: string?)
		if target then
			local any: any = target
			table.insert(dials, { Key = key, Target = any, Name = name or key, Clear = any[name or key] })
		end
	end
	for _, name in { "Brightness", "Ambient", "OutdoorAmbient", "FogColor", "FogEnd" } do
		add(name, Lighting)
	end
	add("Hour", Lighting, "ClockTime")
	add("Saturation", Lighting:FindFirstChildOfClass("ColorCorrectionEffect"))
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	add("Cover", clouds)
	add("Density", clouds)
	add("Clouds", clouds, "Color")
	-- El primer cielo se pone de golpe: que nadie lo vea cambiar al llegar.
	local first, weight = wanted(state)
	if first and weight > 0 then
		mix[first] = weight
		apply()
	end

	-- Y el del primer sitio del viaje, también: al arrancar todavía no se sabe cuál es.
	local settled = false
	task.spawn(function()
		while true do
			local name, amount = wanted(state)
			local step = (if name then RATE[name] or PACE else PACE) * BEAT
			if not settled and name and player:GetAttribute("InVoyage") == true then
				settled, step = true, 1
			end
			local changed = false
			for look in LOOKS do
				local now, goal = mix[look] or 0, if look == name then amount else 0
				if now ~= goal then
					local value = now + math.clamp(goal - now, -step, step)
					mix[look] = if value > 0 then value else nil
					changed = true
				end
			end
			if changed then
				apply()
				Weather.storm((mix.Tormenta or 0) > 0.4)
			end
			task.wait(BEAT)
		end
	end)
end

return SkyView
