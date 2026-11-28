-- Upgrade reel: spins through stats and tiers, then lands on the rolled result.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local SlotMachine = {}

local player = Players.LocalPlayer
local gui, frame, scale, reelLabel, subLabel, stroke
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

local function ensureGui()
	if gui then return end

	gui = Instance.new("ScreenGui")
	gui.Name = "SlotMachine"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	frame = Instance.new("Frame")
	frame.Name = "Reel"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.35, 0)
	frame.Size = UDim2.new(0, 340, 0, 120)
	frame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	frame.BackgroundTransparency = 0.1
	frame.Visible = false
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = frame

	stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Parent = frame

	scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = frame

	reelLabel = Instance.new("TextLabel")
	reelLabel.Name = "Reel"
	reelLabel.BackgroundTransparency = 1
	reelLabel.Position = UDim2.new(0, 10, 0, 10)
	reelLabel.Size = UDim2.new(1, -20, 0, 60)
	reelLabel.Font = Enum.Font.GothamBlack
	reelLabel.TextScaled = true
	reelLabel.TextColor3 = Color3.new(1, 1, 1)
	reelLabel.Text = ""
	reelLabel.Parent = frame

	subLabel = Instance.new("TextLabel")
	subLabel.Name = "Sub"
	subLabel.BackgroundTransparency = 1
	subLabel.Position = UDim2.new(0, 10, 0, 76)
	subLabel.Size = UDim2.new(1, -20, 0, 30)
	subLabel.Font = Enum.Font.GothamBold
	subLabel.TextScaled = true
	subLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
	subLabel.Text = ""
	subLabel.Parent = frame
end

function SlotMachine.Play(statName, tierName, amount)
	ensureGui()

	while busy do
		task.wait(0.1)
	end
	busy = true

	frame.Visible = true
	scale.Scale = 0.6
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	-- Spin: rapid cycling that slows down
	local steps = 22
	for i = 1, steps do
		local stat = statNames[math.random(#statNames)]
		local tier = Config.Tiers[math.random(#Config.Tiers)]
		reelLabel.Text = Config.UpgradeStats[stat].label .. "  " .. string.upper(tier.name)
		reelLabel.TextColor3 = tier.color
		subLabel.Text = "ROLLING..."
		task.wait(0.03 + ((i / steps) ^ 2) * 0.25)
	end

	-- Land on the real result
	local tier = findTier(tierName)
	reelLabel.Text = string.format("%s +%d%%", Config.UpgradeStats[statName].label, math.floor(amount * 100 + 0.5))
	reelLabel.TextColor3 = tier.color
	subLabel.Text = string.upper(tier.name) .. " UPGRADE"
	stroke.Color = tier.color

	TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1.2 }):Play()
	task.wait(0.15)
	TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 1 }):Play()

	task.wait(1.6)

	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.6 }):Play()
	task.wait(0.25)
	frame.Visible = false

	busy = false
end

return SlotMachine
