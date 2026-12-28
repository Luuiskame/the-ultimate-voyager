--!strict
-- Las escenas del Tragamares, en las que no se le puede hacer daño: al comienzo se traga la luz del faro y se hunde; al
-- vencerlo queda flotando panza arriba, y al final salta de alegría. En la batalla es un bicho más (Monsters/Bosses/Tragamares).
-- El servidor solo dice DÓNDE va; dibujarlo y animarlo es cosa del cliente (View/BossView).
--
-- Atributos en State:
--   BossMode = "Hidden" | "Leap" | "Sink" | "Beaten" | "Adrift" | "Wave"
--   BossAt (reloj del servidor) y BossTime (duración)
--   Leap: BossFrom, BossTo, BossApex, BossFriend (ya es amigo)     Sink: BossTo (dónde se hunde)
--   Beaten: BossTo (dónde flota) y BossFrom (hacia dónde huye Su Piojeza)     Adrift: BossTo
--   Wave: BossTo (dónde saluda) y BossFrom (a quién mira)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local State = require(script.Parent.State)

local Boss = {}
local token = 0

-- En la escena de la derrota: cuándo sale Su Piojeza de su boca y cuándo se va de un salto.
Boss.Cough = BossConfig.tragamares.Scene.Cough :: number
Boss.Flee = BossConfig.tragamares.Scene.Flee :: number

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
function Boss.leap(from: Vector3, to: Vector3, apex: number, duration: number, friend: boolean?): number
	token += 1
	State.set("BossFriend", friend)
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

-- Sale a flote panza arriba, tose y de su boca sale quien lo manejaba, que huye hacia `escape`. Él se queda ahí flotando.
function Boss.beaten(at: Vector3, escape: Vector3)
	token += 1
	State.set("BossTo", at)
	State.set("BossFrom", escape)
	play("Beaten", Boss.Flee)
end

-- Flotando en otro sitio, todavía mareado.
function Boss.adrift(at: Vector3)
	token += 1
	State.set("BossTo", at)
	play("Adrift", 0)
end

-- Ya amigo: asoma medio cuerpo y saluda con una aleta.
function Boss.wave(at: Vector3, watch: Vector3)
	token += 1
	State.set("BossTo", at)
	State.set("BossFrom", watch)
	play("Wave", 0)
end

return Boss
