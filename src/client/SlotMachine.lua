-- Upgrade reel: a banner that drops from the top of the screen with three reels
-- (stat, tier, amount) that spin and stop one after another. Sized from the screen, like the HUD.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(script.Parent.Theme)

local SlotMachine = {}

local player = Players.LocalPlayer
local ROWS = 18

local scale = 1
local ROW_H, REEL_W, BANNER_W, BANNER_H, HIDDEN_Y, SHOWN_Y

local gui, banner, reelHolder, subtitle, stroke, title
local builtScale = nil
local busy = false

local statNames = {}
for name in pairs(Config.UpgradeStats) do
	table.insert(statNames, name)
end
table.sort(statNames)

local function px(n)
	return math.max(1, math.round(n * scale))
end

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

local function statDef(name)
	return Config.UpgradeStats[name] or Config.HammerMods[name]
end

local function computeLayout()
	scale = Theme.Scale()
	ROW_H = px(54)
	REEL_W = px(120)
	local banner = 3 * REEL_W + px(40)
	local viewportX = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X or 1280
	BANNER_W = math.min(banner, viewportX - 24)
	BANNER_H = ROW_H + px(58)
	HIDDEN_Y = -BANNER_H - px(20)
	SHOWN_Y = px(14)
end

local function ensureGui()
	local currentScale = Theme.Scale()
	if gui and builtScale and math.abs(currentScale - builtScale) < 0.01 then return end
	if gui then gui:Destroy() end

	computeLayout()
	builtScale = scale

	gui = Instance.new("ScreenGui")
	gui.Name = "UpgradeReel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, HIDDEN_Y)
	banner.Size = UDim2.fromOffset(BANNER_W, BANNER_H)
	banner.BackgroundColor3 = Color3.fromRGB(32, 29, 38)
	banner.BackgroundTransparency = 0.05
	banner.BorderSizePixel = 0
	banner.Parent = gui
	Theme.Round(banner, px(28))

	stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(208, 188, 255)
	stroke.Parent = banner

	title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 0, 0, px(6))
	title.Size = UDim2.new(1, 0, 0, px(16))
	title.Font = Enum.Font.GothamBold
	title.TextSize = math.max(10, px(13))
	title.TextColor3 = Color3.fromRGB(208, 188, 255)
	title.Text = "DNA UPGRADE"
	title.Parent = banner

	reelHolder = Instance.new("Frame")
	reelHolder.BackgroundTransparency = 1
	reelHolder.Position = UDim2.new(0, 0, 0, px(26))
	reelHolder.Size = UDim2.new(1, 0, 0, ROW_H)
	reelHolder.Parent = banner

	subtitle = Instance.new("TextLabel")
	subtitle.BackgroundTransparency = 1
	subtitle.Position = UDim2.new(0, 0, 1, -px(24))
	subtitle.Size = UDim2.new(1, 0, 0, px(18))
	subtitle.Font = Enum.Font.GothamMedium
	subtitle.TextSize = math.max(10, px(13))
	subtitle.TextColor3 = Color3.fromRGB(200, 200, 210)
	subtitle.Text = ""
	subtitle.Parent = banner
end

-- Builds one reel: a clipped window with a vertical strip of rows. The last row is the result.
local function makeReel(index, texts, colors)
	local x = px(10) + (index - 1) * (REEL_W + px(10))

	local window = Instance.new("Frame")
	window.Position = UDim2.new(0, x, 0, 0)
	window.Size = UDim2.new(0, REEL_W, 0, ROW_H)
	window.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	window.ClipsDescendants = true
	window.BorderSizePixel = 0
	window.Parent = reelHolder
	Theme.Round(window, px(8))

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

	statTexts[ROWS] = statDef(statName).label
	tierTexts[ROWS] = string.upper(tier.name)
	tierColors[ROWS] = tier.color
	amountTexts[ROWS] = string.format("+%d%%", math.floor(amount * 100 + 0.5))

	local s1 = makeReel(1, statTexts, nil)
	local s2 = makeReel(2, tierTexts, tierColors)
	local s3 = makeReel(3, amountTexts, nil)

	TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, 0, 0, SHOWN_Y) }):Play()
	task.wait(0.4)

	spin(s1, 1.2)
	task.wait(0.25)
	spin(s2, 1.5)
	task.wait(0.25)
	spin(s3, 1.8)
	task.wait(1.9)

	stroke.Color = tier.color
	subtitle.Text = string.format("%s %s  |  %s upgrade", string.upper(tier.name), statDef(statName).label, string.upper(tier.name))
	subtitle.TextColor3 = tier.color

	task.wait(1.8)

	TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = UDim2.new(0.5, 0, 0, HIDDEN_Y) }):Play()
	task.wait(0.3)

	busy = false
end

return SlotMachine
