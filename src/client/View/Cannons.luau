--!strict
-- Los cañones de la batalla final, tres por banda. Los monta el último puerto y disparan solos cuando el Tragamares queda de
-- costado (server/Services/BoatDefenses). Aquí se giran hacia él en cuanto lo tienen a tiro, para que quien lleva el timón vea
-- que va bien, y vuelan las balas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local MonsterView = require(script.Parent.MonsterView)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local M = Enum.Material
local EIGHTH = math.pi / 4

type Piece = { Part: BasePart, Offset: CFrame }
type Gun = {
	Base: CFrame, -- en el barco, mirando hacia fuera
	Side: number,
	Mount: { Piece },
	Barrel: { Piece },
	Fuse: Part,
	Yaw: number,
	Pitch: number,
	Heat: number, -- 1 = lo tiene a tiro
	FiredAt: number,
}
export type Battery = { Gun }

local PIVOT = v3(0, 2.7, 0.2)
local MUZZLE = v3(0, 0, -6.4)
local IRON, DARK, BRASS = rgb(56, 58, 68), rgb(38, 40, 48), rgb(168, 124, 58)
local WOOD, TRIM = rgb(112, 74, 48), rgb(132, 48, 40)

local Cannons = {}

function Cannons.create(folder: Instance): Battery
	local battery: Battery = {}
	for _, slot in BoatConfig.CannonSlots do
		local side = math.sign(slot.X)
		local mount: { Piece }, barrel: { Piece } = {}, {}
		local function add(list: { Piece }, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material): Part
			local big = size.X * size.Y * size.Z > 8 -- son 96 piezas: solo dan sombra las grandes
			local part = Make.part(folder, size, CFrame.identity, color, { Material = material, Shadow = big })
			table.insert(list, { Part = part, Offset = offset })
			return part
		end
		-- Cureña de escalones, con sus cuatro ruedas en dos ejes
		for _, edge in { -1, 1 } do
			add(mount, v3(0.7, 1.7, 6), at(edge * 1.35, 1.45, 0.6), WOOD, M.WoodPlanks)
			add(mount, v3(0.7, 0.9, 2.6), at(edge * 1.35, 2.6, -0.6), TRIM, M.WoodPlanks)
		end
		add(mount, v3(2.4, 0.8, 5), at(0, 1.2, 0.7), WOOD, M.Wood)
		for _, along in { -1.5, 2.7 } do
			add(mount, v3(4.2, 1.3, 1.3), at(0, 0.65, along) * turn(EIGHTH, 0, 0), DARK, M.Wood)
		end
		-- Dos bloques cruzados, para que parezca redondo; más grueso por detrás
		for index = 0, 1 do
			local spin = turn(0, 0, index * EIGHTH)
			add(barrel, v3(2.5, 2.5, 4), at(0, 0, 1) * spin, IRON, M.Metal)
			add(barrel, v3(1.9, 1.9, 5.4), at(0, 0, -3.4) * spin, if index == 0 then IRON else DARK, M.Metal)
			add(barrel, v3(2.4, 2.4, 0.9), at(0, 0, -5.8) * spin, BRASS, M.Metal)
		end
		add(barrel, v3(1.1, 1.1, 1.3), at(0, 0, 3.4), BRASS, M.Metal)
		add(barrel, v3(1.2, 1.2, 0.2), at(0, 0, -6.3), rgb(16, 16, 20), M.SmoothPlastic)
		local fuse = add(barrel, v3(0.5, 0.7, 0.5), at(0, 1.5, 1.9), rgb(60, 40, 34), M.Neon)
		table.insert(battery, {
			Base = at(slot) * turn(0, -side * math.pi / 2, 0),
			Side = side,
			Mount = mount,
			Barrel = barrel,
			Fuse = fuse,
			Yaw = 0,
			Pitch = 0,
			Heat = 0,
			FiredAt = -10,
		})
	end
	return battery
end

-- El Tragamares, si se le puede dar.
local function prey(): MonsterView.View?
	for _, view in MonsterView.All do
		if
			view.Def.Behavior == "Leviathan"
			and view.Ready
			and view.Pose ~= Pose.Dive
			and view.Pose ~= Pose.Hidden
			and view.Pose ~= Pose.Under
		then
			return view
		end
	end
	return nil
end

function Cannons.step(battery: Battery, frame: CFrame, now: number, dt: number, push: ({ Piece }, CFrame) -> ())
	local target = prey()
	local rules = BoatConfig.Cannon
	local arc = math.rad(rules.Arc)
	local ease = 1 - math.exp(-7 * dt)
	for _, gun in battery do
		local base = frame * gun.Base
		local yaw, pitch, hot = 0, 0.04, 0
		if target then
			local offset = base:PointToObjectSpace(target.Center)
			local swing = math.atan2(-offset.X, -offset.Z)
			if offset.Z < -8 and offset.Magnitude < rules.Range and math.abs(swing) < arc * 1.15 then
				yaw = math.clamp(swing, -0.62, 0.62)
				pitch = math.clamp(math.atan2(offset.Y - 2, -offset.Z), -0.12, 0.42)
				hot = 1
			end
		end
		gun.Yaw += (yaw - gun.Yaw) * ease
		gun.Pitch += (pitch - gun.Pitch) * ease
		gun.Heat += (hot - gun.Heat) * ease
		local since = now - gun.FiredAt
		-- La mecha chisporrotea mientras lo tiene en el punto de mira
		local spark = gun.Heat > 0.5 and since > 0.4
		gun.Fuse.Color = if spark and math.floor(now * 12) % 2 == 0 then rgb(224, 128, 36) else rgb(78, 44, 32)
		local kick = if since < 0.05 then since / 0.05 else math.clamp(1 - (since - 0.05) / 0.9, 0, 1) ^ 2
		local stand = base * at(0, 0, kick * 2.4) * turn(0, gun.Yaw * 0.6, 0)
		push(gun.Mount, stand)
		push(gun.Barrel, stand * at(PIVOT) * turn(gun.Pitch + kick * 0.16, gun.Yaw * 0.4, 0))
	end
end

-- Dónde le da: en la parte de su cuerpo que quede más a mano.
local function impact(view: MonsterView.View, from: Vector3): Vector3
	local best, gap = view.Center, math.huge
	for _, sphere in view.Spheres do
		local offset = from - sphere.At
		local far = offset.Magnitude - sphere.Radius
		if far < gap then
			best, gap = sphere.At + offset.Unit * sphere.Radius * 0.85, far
		end
	end
	return best
end

-- Lo tiene un piojito mordiendo la mecha: hace "clic" y poco más. Devuelve dónde.
function Cannons.jam(battery: Battery, frame: CFrame, slot: number): Vector3?
	local gun = battery[slot]
	if not gun then
		return nil
	end
	local spot = (frame * gun.Base * at(PIVOT)).Position + UP * 2
	Fx.emit("Smoke", spot, 5, rgb(96, 92, 100), 1.1)
	Audio.play("Interruptor", spot, 0.8, 0.7)
	return spot
end

function Cannons.fire(battery: Battery, frame: CFrame, slot: number, id: number, flight: number)
	local gun = battery[slot]
	if not gun then
		return
	end
	gun.FiredAt = os.clock()
	local barrel = frame * gun.Base * turn(0, gun.Yaw, 0) * at(PIVOT) * turn(gun.Pitch, 0, 0)
	local muzzle = barrel * at(MUZZLE)
	local from = muzzle.Position
	local way = muzzle.LookVector
	Fx.flash(muzzle, 5, rgb(255, 196, 92))
	for puff = 1, 3 do
		Fx.emit("Smoke", from + way * puff * 2.4, 5, rgb(206, 204, 204), 2.4 + puff * 0.7)
	end
	Fx.emit("Fire", from + way * 2, 6, nil, 1.6)
	Audio.play("Canonazo", from)
	if slot % 3 == 1 then
		Audio.play("CanonGrave", from) -- uno por andanada, para que retumbe
	end
	CameraController.shakeFrom(from, 0.34, 130)

	local ball = Fx.take(Enum.PartType.Ball, DARK, M.Metal, 0)
	ball.Size = Vector3.one * 2.8
	local goal = from + way * 120
	local age, smoke = 0, 0
	Fx.run(function(dt)
		age += dt
		local view = MonsterView.All[id]
		if view and view.Ready then
			goal = impact(view, from)
		end
		local t = math.min(age / math.max(flight, 0.05), 1)
		local here = from:Lerp(goal, t) + UP * math.sin(t * math.pi) * (goal - from).Magnitude * 0.05
		if t < 1 then
			ball.CFrame = at(here)
			smoke -= dt
			if smoke <= 0 then
				smoke = 0.02
				Fx.emit("Smoke", here, 1, rgb(170, 170, 176), 0.9)
			end
			return nil
		end
		Fx.give(ball)
		Fx.explosion(goal, 11, "Blast")
		Fx.bits(
			goal,
			8,
			{ Colors = { rgb(84, 66, 114), rgb(60, 49, 84) }, Speed = 40, Up = 30, Size = 1.8, Life = 0.9 }
		)
		if view and view.Ready then
			MonsterView.react(view, (goal - from).Unit, 40)
		end
		return true
	end)
end

return Cannons
