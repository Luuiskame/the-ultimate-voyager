--!strict
-- El Tragamares. No se le puede hacer daño: aparece al comienzo, se traga la luz del faro, se hunde
-- hasta el fondo y se va del mapa. No vuelve hasta el final de la historia (que aún no existe).
-- El servidor solo dice DÓNDE va; dibujarlo y animarlo es cosa del cliente (View/BossView).
--
-- Atributos en State:
--   BossMode = "Hidden" | "Leap" | "Sink"
--   BossAt (reloj del servidor) y BossTime (duración)
--   Leap: BossFrom, BossTo, BossApex     Sink: BossTo (dónde se hunde)
local Workspace = game:GetService("Workspace")

local State = require(script.Parent.State)

local Boss = {}
local token = 0

function Boss.hide()
	token += 1
	State.set("BossMode", "Hidden")
end

local function play(mode: string, duration: number)
	State.set("BossTime", duration)
	State.set("BossAt", Workspace:GetServerTimeNow())
	State.set("BossMode", mode)
end

-- Salto gigante entre dos puntos. Devuelve cuándo estará en lo más alto (segundos).
function Boss.leap(from: Vector3, to: Vector3, apex: number, duration: number): number
	token += 1
	State.set("BossFrom", from)
	State.set("BossTo", to)
	State.set("BossApex", apex)
	play("Leap", duration)
	return duration / 2
end

-- Se asoma, levanta la cola y se va al fondo con la luz en la panza. Después ya no está en el mapa.
function Boss.sink(at: Vector3, duration: number)
	token += 1
	local mine = token
	State.set("BossTo", at)
	play("Sink", duration)
	task.delay(duration + 0.5, function()
		if token == mine then
			Boss.hide()
		end
	end)
end

return Boss
