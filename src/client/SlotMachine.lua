-- Upgrade reel: a banner that drops from the top of the screen with three reels
-- (stat, tier, amount) that spin and stop one after another.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local SlotMachine = {}

local player = Players.LocalPlayer
local ROW_H = 54
local REEL_W = 120
local ROWS = 18
local BANNER_W = 3 * REEL_W + 40
local BANNER_H = ROW_H + 58
local HIDDEN_Y = -BANNER_H - 20
local SHOWN_Y = 14

local gui, banner, reelHolder, subtitle, stroke
local busy = false

local statNames = {}
for name in pairs(Config.UpgradeStats) do
	table.insert(statNames, name)
end
table.sort(statNames)

local function findTier(name)
	for _, tier in ipairs(Config.Tiers) do
		if tier.name == name then
			return tier
		end
	end
	return Config.Tiers[1]
end

local function randomTier()
	return Config.Tiers[math.random(#Config.Tiers)]
end

local function ensureGui()
	if gui then return end

	gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeReel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, HIDDEN_Y)
	banner.Size = UDim2.new(0, BANNER_W, 0, BANNER_H)
	banner.BackgroundColor3 = Color3.fromRGB(32, 29, 38)
	banner.BackgroundTransparency = 0.05
	banner.BorderSizePixel = 0
	banner.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 28)
	corner.Parent = banner

	stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(208, 188, 255)
	stroke.Parent = banner

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 0, 0, 6)
	title.Size = UDim2.new(1, 0, 0, 16)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextColor3 = Color3.fromRGB(208, 188, 255)
	title.Text = "DNA UPGRADE"
	title.Parent = banner

	reelHolder = Instance.new("Frame")
	reelHolder.BackgroundTransparency = 1
	reelHolder.Position = UDim2.new(0, 0, 0, 26)
	reelHolder.Size = UDim2.new(1, 0, 0, ROW_H)
	reelHolder.Parent = banner

	subtitle = Instance.new("TextLabel")
	subtitle.BackgroundTransparency = 1
	subtitle.Position = UDim2.new(0, 0, 1, -24)
	subtitle.Size = UDim2.new(1, 0, 0, 18)
	subtitle.Font = Enum.Font.GothamMedium
	subtitle.TextSize = 13
	subtitle.TextColor3 = Color3.fromRGB(200, 200, 210)
	subtitle.Text = ""
	subtitle.Parent = banner
end

-- Builds one reel: a clipped window with a vertical strip of rows. The last row is the result.
local function makeReel(index, texts, colors)
	local x = 10 + (index - 1) * (REEL_W + 10)

	local window = Instance.new("Frame")
	window.Position = UDim2.new(0, x, 0, 0)
	window.Size = UDim2.new(0, REEL_W, 0, ROW_H)
	window.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	window.ClipsDescendants = true
	window.BorderSizePixel = 0
	window.Parent = reelHolder

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = window

	local strip = Instance.new("Frame")
	strip.BackgroundTransparency = 1
	strip.Size = UDim2.new(1, 0, 0, ROW_H * ROWS)
	strip.Parent = window

	for k = 1, ROWS do
		local row = Instance.new("TextLabel")
		row.BackgroundTransparency = 1
		row.Position = UDim2.new(0, 0, 0, (k - 1) * ROW_H)
		row.Size = UDim2.new(1, 0, 0, ROW_H)
		row.Font = Enum.Font.GothamBlack
		row.TextScaled = true
		row.TextColor3 = colors and colors[k] or Color3.new(1, 1, 1)
		row.Text = texts[k]
		row.Parent = strip
	end

	return strip
end

local function spin(strip, duration)
	TweenService:Create(
		strip,
		TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0, 0, 0, -(ROWS - 1) * ROW_H) }
	):Play()
end

function SlotMachine.Play(statName, tierName, amount)
	ensureGui()

	while busy do
		task.wait(0.1)
	end
	busy = true

	reelHolder:ClearAllChildren()

	local tier = findTier(tierName)
	local statTexts, tierTexts, tierColors, amountTexts = {}, {}, {}, {}

	for k = 1, ROWS - 1 do
		local stat = statNames[math.random(#statNames)]
		local randomT = randomTier()
		statTexts[k] = Config.UpgradeStats[stat].label
		tierTexts[k] = string.upper(randomT.name)
		tierColors[k] = randomT.color
		amountTexts[k] = string.format("+%d%%", math.random(5, 90))
	end

	statTexts[ROWS] = (Config.UpgradeStats[statName] or Config.HammerMods[statName]).label
	tierTexts[ROWS] = string.upper(tier.name)
	tierColors[ROWS] = tier.color
	amountTexts[ROWS] = string.format("+%d%%", math.floor(amount * 100 + 0.5))

	local s1 = makeReel(1, statTexts, nil)
	local s2 = makeReel(2, tierTexts, tierColors)
	local s3 = makeReel(3, amountTexts, nil)

	-- Drop in from the top of the screen
	TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, 0, 0, SHOWN_Y) }):Play()
	task.wait(0.4)

	-- Reels stop one after another
	spin(s1, 1.2)
	task.wait(0.25)
	spin(s2, 1.5)
	task.wait(0.25)
	spin(s3, 1.8)
	task.wait(1.9)

	-- Result: colored outline and subtitle
	stroke.Color = tier.color
	subtitle.Text = string.format("%s %s  |  %s upgrade", string.upper(tier.name), (Config.UpgradeStats[statName] or Config.HammerMods[statName]).label, string.upper(tier.name))
	subtitle.TextColor3 = tier.color

	task.wait(1.8)

	TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = UDim2.new(0.5, 0, 0, HIDDEN_Y) }):Play()
	task.wait(0.3)

	busy = false
end

return SlotMachine
