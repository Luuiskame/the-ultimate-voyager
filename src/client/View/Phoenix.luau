--!strict
-- El Fénix, el poder de la espada de fuego. Va en cuatro tiempos:
--   1. Se levanta detrás de quien lo llama, con las alas abiertas. Como la luna violeta, cada cual lo ve justo detrás.
--   2. Baja las alas de golpe, sale volando y deja el suelo ardiendo.
--   3. Al final de su alcance da la vuelta en redondo.
--   4. Vuelve a la mano, se recoge y se mete en la espada.
--
-- El modelo sale de blender/taller/golpes.py. A quién le da lo mira View/WeaponView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local BossFx = require(script.Parent.BossFx)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)
local Glow = require(script.Parent.Glow)
local Kit = require(script.Parent.Auras.Kit)
local Make = require(script.Parent.Make)
local MonsterView = require(script.Parent.MonsterView)
local Slash = require(script.Parent.Slash)

local A, UP = CFrame.Angles, Vector3.yAxis
local rgb = Color3.fromRGB
local PARKED = CFrame.new(0, -4000, 0)
local DEEP, FLAME, GOLD = rgb(255, 62, 6), rgb(255, 122, 30), rgb(255, 210, 130)

local Phoenix = {}

Phoenix.WAIT = 0.16 -- desde que lo llama hasta que sale volando

local FAR, HIGH = 8, 7.5 -- a cuánto queda de quien lo llama, y a qué altura
local TUCK = 0.16 -- lo que tarda en meterse en la espada
local WIDE = 24 -- lo ancho que es su resplandor

local function smooth(t: number): number
	local k = math.clamp(t, 0, 1)
	return k * k * (3 - 2 * k)
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- El pájaro ----------------------------------------------------------------------------------------

type Bird = { Draft: Kit.Draft, Body: Kit.Piece, Back: Part, Halo: Beam, Light: PointLight, Trails: { Trail } }
local spare: { Bird } = {}

local function bird(): Bird
	local kept = table.remove(spare)
	if kept then
		return kept
	end
	local draft: Kit.Draft =
		{ Folder = Make.Folder, Parts = {}, Frames = {}, Lively = {}, Fine = {}, World = true, Scale = 1 }
	local body = Kit.piece(draft, "fenix", 1, "Golpes")
	local trails: { Trail } = {}
	-- Una estela de la punta de cada ala y otra de la cola
	local function streamer(bone: string, tip: Vector3, width: number, color: Color3, life: number)
		local index = table.find(body.Source.Bones, bone)
		if not index then
			return
		end
		local part, spot = draft.Parts[body.From + index], body.Source.Rests[index]:PointToObjectSpace(tip)
		local made = Instance.new("Trail")
		made.Attachment0 = Make.attachment(part, CFrame.new(spot - Vector3.xAxis * width / 2))
		made.Attachment1 = Make.attachment(part, CFrame.new(spot + Vector3.xAxis * width / 2))
		made.Color = ColorSequence.new(GOLD, color)
		made.Transparency = NumberSequence.new(0.1, 1)
		made.WidthScale = NumberSequence.new(1, 0.2)
		made.Texture, made.TextureMode = Glow.Soft, Enum.TextureMode.Stretch
		made.LightEmission, made.LightInfluence, made.Brightness = 1, 0, 2.2
		made.Lifetime, made.FaceCamera, made.Enabled = life, true, false
		made.Parent = part
		table.insert(trails, made)
	end
	streamer("ManoI", Vector3.new(-7.6, 0.1, 0.6), 1.5, DEEP, 0.34)
	streamer("ManoD", Vector3.new(7.6, 0.1, 0.6), 1.5, DEEP, 0.34)
	streamer("Cola2", Vector3.new(0, -0.3, 7.6), 2.4, DEEP, 0.5)
	local back = Make.part(Make.Folder, Vector3.one * 0.2, PARKED, GOLD, { Transparency = 1 })
	return {
		Draft = draft,
		Body = body,
		Back = back,
		Halo = Glow.halo(back, Vector3.zero, WIDE, DEEP, 0.15),
		Light = Make.light(back, FLAME, 28, 2.4),
		Trails = trails,
	}
end

local function streams(b: Bird, on: boolean)
	for _, trail in b.Trails do
		trail.Enabled = on
	end
end

local function drop(b: Bird)
	Kit.hide(b.Draft, b.Body)
	Workspace:BulkMoveTo(b.Draft.Parts, b.Draft.Frames, Enum.BulkMoveMode.FireCFrameChanged)
	b.Back.CFrame = PARKED
	b.Light.Enabled = false
	Glow.lit(b.Halo, 0)
	Glow.grow(b.Halo, WIDE)
	streams(b, false)
	table.insert(spare, b)
end

-- `arm` y `hand`: cuánto levanta cada tramo del ala. `sweep`: cuánto la echa hacia atrás.
local function pose(b: Bird, at: CFrame, arm: number, hand: number, sweep: number, age: number)
	local turns: { [string]: CFrame } = {}
	for _, side in { -1, 1 } do
		local letter = if side < 0 then "I" else "D"
		local whole = Kit.around(b.Body, "Brazo" .. letter, A(0, -side * sweep, side * arm))
		turns["Brazo" .. letter] = whole
		turns["Mano" .. letter] = whole * Kit.around(b.Body, "Mano" .. letter, A(0, -side * sweep * 1.3, side * hand))
	end
	for index = 1, 3 do
		local wave = math.sin(age * 9 - index * 0.8)
		turns["Cola" .. index] =
			Kit.around(b.Body, "Cola" .. index, A(-0.12 - wave * 0.13, math.sin(age * 6) * 0.08, 0))
	end
	turns.Cresta = Kit.around(b.Body, "Cresta", A(math.sin(age * 13) * 0.12, 0, 0))
	Kit.put(b.Draft, b.Body, at, turns)
	Workspace:BulkMoveTo(b.Draft.Parts, b.Draft.Frames, Enum.BulkMoveMode.FireCFrameChanged)
	b.Back.CFrame = CFrame.new(at.Position)
end

export type Flight = {
	From: Vector3,
	Heading: Vector3,
	Speed: number,
	Range: number,
	Radius: number,
	Carry: Vector3,
	Home: () -> Vector3?, -- a dónde vuelve (nil = quien lo lanzó ya no está)
	Touch: ((views: { MonsterView.View }, back: boolean) -> ())?, -- quién lo tiene encima en cada paso
}

-- Lo levanta detrás de quien lo llama. Lo que devuelve lo echa a volar.
function Phoenix.rise(root: BasePart, own: boolean): (flight: Flight) -> ()
	local b = bird()
	local from = root.Position
	Audio.play("LlamaGrande", from, 1, 1.05)
	Audio.play("Magia", from, 0.5, 1.2)
	Fx.emit("Fire", from - UP * 2, 10, nil, 1.5)
	if own then
		BossFx.wash(rgb(255, 214, 184), 0.2, -0.12, true)
		CameraController.punch(-7)
	end
	b.Light.Enabled = true

	local flight: Flight? = nil
	local age, since, travelled, bank, fire = 0, 0, 0, 0, 0
	local turned: number?, landed: number? = nil, nil -- cuándo dio la vuelta y cuándo volvió
	local position, heading = from, Vector3.zAxis
	local rising, last = CFrame.new(from), CFrame.new(from)
	local scar: Slash.Trace? = nil

	Fx.run(function(dt)
		dt = math.min(dt, 1 / 20)
		age += dt
		local flying = flight
		if not flying then
			if age > 0.8 or not root.Parent then
				drop(b)
				return true
			end
			-- Asoma por el suelo, de espaldas a quien mira y casi de pie, mientras abre las alas
			local camera = Workspace.CurrentCamera
			local eye = if camera then camera.CFrame.Position else from + Vector3.zAxis * 9
			local away = flat(root.Position - eye)
			away = if away.Magnitude > 0.5 then away.Unit else flat(root.CFrame.LookVector).Unit
			local open = smooth(age / 0.13)
			rising = CFrame.lookAlong(root.Position + away * FAR + UP * (HIGH * open - 5 * (1 - open)), away)
				* A(1.02, 0, 0)
			Kit.clear(b.Draft, b.Body, 0.75 * (1 - open))
			Glow.lit(b.Halo, open)
			pose(b, rising, 1.25 - 0.8 * open, 0.9 - 0.7 * open, 0, age)
			return nil
		end

		if landed then
			-- Se recoge y entra en la espada
			local gone = (age - landed) / TUCK
			if gone >= 1 then
				drop(b)
				return true
			end
			local home = flying.Home() or position
			local at = CFrame.lookAlong(position:Lerp(home, smooth(gone)), heading)
			Kit.clear(b.Draft, b.Body, smooth(gone))
			Glow.grow(b.Halo, WIDE * (1 - 0.7 * gone))
			Glow.lit(b.Halo, 1 - gone * gone)
			pose(b, at, 1.25, 1.1, 0.5, age)
			return nil
		end

		since += dt
		local ended = false
		if not turned then
			local step = (heading * flying.Speed + flying.Carry) * dt
			local hit = Workspace:Raycast(position, step + heading * 2, SimWorld.groundParams)
			if hit and hit.Normal.Y > 0.5 then
				-- Suelo: lo recorre por encima.
				local along = heading - hit.Normal * heading:Dot(hit.Normal)
				heading = if along.Magnitude > 0.05 then along.Unit else heading
				position = hit.Position + hit.Normal * 2.4
			end
			position += step
			travelled += flying.Speed * dt
			if scar then
				scar.Reach(position)
			end
			if travelled >= flying.Range or (hit and hit.Normal.Y <= 0.5) then
				turned = since
				if scar then
					scar.Close()
				end
				Audio.play("Llamarada", position, 0.8, 1.1)
				Fx.emit("Fire", position, 12, nil, 2)
				Fx.ring(
					position,
					2,
					13,
					FLAME,
					0.35,
					1.6,
					CFrame.lookAlong(Vector3.zero, heading) * A(math.pi / 2, 0, 0)
				)
			end
		else
			local goal = flying.Home()
			local late = since - turned
			local offset = if goal then goal - position else Vector3.zero
			local speed = flying.Speed * (1 + late * 0.6)
			if offset.Magnitude <= math.max(4, speed * dt * 1.5) or late > 3 then
				ended = true
			else
				-- Gira en redondo, cada vez más cerrado: así siempre acaba llegando.
				local want = offset.Unit
				local angle = math.acos(math.clamp(heading:Dot(want), -1, 1))
				local axis = heading:Cross(want)
				axis = if axis.Magnitude > 0.02 then axis.Unit else UP
				local turn = math.min(angle, (5 + late * 14) * dt)
				heading = CFrame.fromAxisAngle(axis, turn):VectorToWorldSpace(heading).Unit
				bank += (math.clamp(turn / dt * 0.16, 0, 1) * math.sign(axis.Y) - bank) * math.min(dt * 10, 1)
				position += heading * speed * dt
			end
		end
		if flying.Touch then
			local near = MonsterView.inRadius(position, flying.Radius * 0.8)
			if #near > 0 then
				flying.Touch(near, turned ~= nil)
			end
		end
		if ended then
			landed = age
			streams(b, false)
			Fx.emit("Fire", position, 10, nil, 1.5)
			Fx.emit("Spark", position, 12, GOLD, 1.5)
			-- El destello de la hoja al recibirlo
			Slash.line(position - UP * 4, position + UP * 8, 2.2, FLAME, 0.26)
			Fx.ring(position - UP * 2.4, 1.5, 9, FLAME, 0.32, 1.2)
			Audio.play("LlamaGrande", position, 0.6, 1.4)
			if own then
				CameraController.punch(4)
			end
			return nil
		end

		fire += dt
		if fire > 0.025 then
			fire = 0
			Fx.emit("Fire", position - heading * 2.5, 2, nil, 1.5)
			Fx.emit("Flame", last * Vector3.new((math.random() - 0.5) * 13, 0, 1.5), 2, nil, 2)
		end
		-- De donde se levantó a su camino, sin saltos
		local way = CFrame.lookAlong(position, heading) * A(0, 0, bank)
		last = rising:Lerp(way, smooth(since / 0.24))
		local beat = math.pi / 2 + since * 11
		-- Llegando a la mano va recogiendo las alas: así no pasa por delante de la cámara con ellas abiertas
		local home = if turned then flying.Home() else nil
		local tuck = if home then 1 - math.clamp(((home - position).Magnitude - 5) / 16, 0, 1) else 0
		Glow.lit(b.Halo, 0.9)
		pose(
			b,
			last,
			0.12 + math.sin(beat) * 0.42 * (1 - tuck) + tuck * 1.05,
			0.1 + math.sin(beat - 0.9) * 0.4 * (1 - tuck) + tuck * 0.9,
			0.1 + tuck * 0.4,
			age
		)
		return nil
	end)
	return function(given)
		if flight or not root.Parent then
			return
		end
		flight = given
		position, heading = given.From, given.Heading
		Kit.clear(b.Draft, b.Body, 0)
		streams(b, true)
		-- Por donde pasa, el suelo se queda ardiendo
		scar = Slash.scar(rgb(255, 66, 4), GOLD, 2.6, 1.3, function(spot, normal)
			Fx.emit("Fire", spot + normal * 0.8, 3, nil, 1.3)
			task.delay(0.16, function()
				Fx.emit("Flame", spot + normal * 0.6, 5, nil, 2.2)
			end)
		end)
	end
end

return Phoenix
