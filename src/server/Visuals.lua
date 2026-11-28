-- Visual helpers: per-block color gradients and noise, optional texture overlays, and lighting.
local Lighting = game:GetService("Lighting")
local Config = require(game.ReplicatedStorage.Shared.Config)

local Visuals = {}
local rng = Random.new()

-- Picks a material and base color for one building
function Visuals.BuildingLook()
	local v = Config.Visuals
	local material = v.Materials[rng:NextInteger(1, #v.Materials)]
	local base = v.Palette[rng:NextInteger(1, #v.Palette)]
	return material, base
end

-- Darker at the bottom, lighter at the top, with a little noise per block
function Visuals.BlockColor(base, floor, floors)
	local v = Config.Visuals
	local t = floors > 1 and floor / (floors - 1) or 0
	local shade = 0.8 + 0.2 * t
	local noise = (rng:NextNumber() - 0.5) * 2 * v.ColorNoise

	return Color3.new(
		math.clamp(base.R * shade + noise, 0, 1),
		math.clamp(base.G * shade + noise, 0, 1),
		math.clamp(base.B * shade + noise, 0, 1)
	)
end

-- Adds a Texture overlay if an ID was configured. Does nothing when the ID is empty.
function Visuals.Overlay(part, textureId, face, studsPerTile, transparency)
	if not textureId or textureId == "" then return end

	local texture = Instance.new("Texture")
	texture.Texture = textureId
	texture.Face = face
	texture.StudsPerTileU = studsPerTile
	texture.StudsPerTileV = studsPerTile
	texture.Transparency = transparency
	texture.Parent = part
end

local function ensure(className)
	local existing = Lighting:FindFirstChildOfClass(className)
	if existing then return existing end
	local created = Instance.new(className)
	created.Parent = Lighting
	return created
end

function Visuals.SetupLighting()
	Lighting.Brightness = 2
	Lighting.ClockTime = 17.3
	Lighting.Ambient = Color3.fromRGB(60, 60, 70)
	Lighting.OutdoorAmbient = Color3.fromRGB(110, 115, 130)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = false

	local atmosphere = ensure("Atmosphere")
	atmosphere.Density = 0.32
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(199, 215, 235)
	atmosphere.Decay = Color3.fromRGB(106, 112, 130)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1.4

	local color = ensure("ColorCorrectionEffect")
	color.Contrast = 0.12
	color.Saturation = 0.15
	color.TintColor = Color3.fromRGB(255, 245, 235)

	local bloom = ensure("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 24
	bloom.Threshold = 0.95

	local sunRays = ensure("SunRaysEffect")
	sunRays.Intensity = 0.12
	sunRays.Spread = 0.8
end

return Visuals
