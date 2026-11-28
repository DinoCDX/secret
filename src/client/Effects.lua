-- Layered explosion visuals and camera shake. Purely cosmetic, so it lives on the client.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local camera = Workspace.CurrentCamera

local Effects = {}

-- Camera shake

local shakeStrength = 0
local shakeUntil = 0

RunService:BindToRenderStep("ExplosionShake", Enum.RenderPriority.Camera.Value + 1, function()
	local remaining = shakeUntil - os.clock()
	if remaining <= 0 then
		shakeStrength = 0
		return
	end
	local amount = shakeStrength * math.clamp(remaining * 2, 0, 1)
	camera.CFrame = camera.CFrame * CFrame.new(
		(math.random() - 0.5) * amount,
		(math.random() - 0.5) * amount,
		0
	)
end)

function Effects.Shake(strength, duration)
	shakeStrength = math.max(shakeStrength, strength)
	shakeUntil = math.max(shakeUntil, os.clock() + duration)
end

-- Helpers

local function makeSphere(position, color, material, transparency, startSize)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = material
	part.Color = color
	part.Transparency = transparency
	part.Size = Vector3.one * startSize
	part.Position = position
	part.Parent = Workspace
	Debris:AddItem(part, 3)
	return part
end

local function anchorAt(position)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position
	anchor.Parent = Workspace
	Debris:AddItem(anchor, 4)
	return anchor
end

local function tween(object, duration, goals, style, direction)
	TweenService:Create(
		object,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goals
	):Play()
end

local function sparks(position, count)
	local anchor = anchorAt(position)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 230, 140), Color3.fromRGB(255, 110, 30))
	emitter.LightEmission = 1
	emitter.Lifetime = NumberRange.new(0.4, 0.9)
	emitter.Speed = NumberRange.new(30, 75)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.7, 0)
	emitter.Acceleration = Vector3.new(0, -45, 0)
	emitter.Rate = 0
	emitter.Parent = anchor
	emitter:Emit(count)
end

local function smokePuff(position, count, radius)
	local anchor = anchorAt(position)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(90, 85, 80), Color3.fromRGB(45, 42, 40))
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.Lifetime = NumberRange.new(1.5, 2.8)
	emitter.Speed = NumberRange.new(radius * 0.4, radius * 0.9)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(radius * 0.3, radius * 0.9)
	emitter.Rate = 0
	emitter.Parent = anchor
	emitter:Emit(count)
end

-- Main entry point

function Effects.Explosion(position, radius)
	local r = math.max(radius, 4)

	-- White-hot flash core
	local flash = makeSphere(position, Color3.new(1, 1, 1), Enum.Material.Neon, 0, r * 0.5)
	tween(flash, 0.15, { Size = Vector3.one * r * 1.5, Transparency = 1 })

	-- Orange fireball
	local fire = makeSphere(position, Color3.fromRGB(255, 140, 40), Enum.Material.Neon, 0.1, r * 0.6)
	tween(fire, 0.6, { Size = Vector3.one * r * 2.2, Transparency = 1 })

	-- Dark smoke lagging behind the fire
	local smoke = makeSphere(position, Color3.fromRGB(60, 55, 50), Enum.Material.SmoothPlastic, 0.3, r * 0.8)
	tween(smoke, 1.2, { Size = Vector3.one * r * 2.6, Transparency = 1 }, Enum.EasingStyle.Sine)

	-- Ground shockwave ring
	local rayResult = Workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0))
	local groundPosition = rayResult and rayResult.Position or position
	local ring = Instance.new("Part")
	ring.Name = "ShockwaveRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 220, 160)
	ring.Transparency = 0.2
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.CFrame = CFrame.new(groundPosition + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = Workspace
	Debris:AddItem(ring, 1)
	tween(ring, 0.5, { Size = Vector3.new(0.3, r * 3, r * 3), Transparency = 1 })

	-- Light flash that fades out
	local anchor = anchorAt(position)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 170, 80)
	light.Brightness = 8
	light.Range = r * 4
	light.Parent = anchor
	tween(light, 0.5, { Brightness = 0 })

	sparks(position, 60)
	smokePuff(position, 20, r)

	-- Shake scales with how close the camera is
	local distance = (camera.CFrame.Position - position).Magnitude
	local influence = math.clamp(1 - distance / (r * 5), 0, 1)
	if influence > 0 then
		Effects.Shake(influence * 1.5, 0.5)
	end
end

return Effects
