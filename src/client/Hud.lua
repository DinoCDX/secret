-- Client HUD: round bar, standings, upgrade panel, held-item panel, and the mounted-cannon overlay.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer
local Hud = {}

local COLORS = {
	panel = Color3.fromRGB(16, 16, 22),
	accent = Color3.fromRGB(255, 140, 60),
	text = Color3.fromRGB(245, 245, 250),
	muted = Color3.fromRGB(150, 150, 165),
	track = Color3.fromRGB(50, 50, 60),
	good = Color3.fromRGB(120, 230, 150),
}

local PHASE_TEXT = {
	Waiting = "WAITING FOR PLAYERS",
	Intermission = "NEXT ROUND",
	Round = "LIVE",
	RoundOver = "ROUND OVER",
}

local PHASE_COLOR = {
	Waiting = COLORS.muted,
	Intermission = COLORS.accent,
	Round = COLORS.good,
	RoundOver = COLORS.accent,
}

local STAT_ORDER = {}
for name in pairs(Config.UpgradeStats) do
	table.insert(STAT_ORDER, name)
end
table.sort(STAT_ORDER)

local MAX_ROWS = 8

local gui
local phaseLabel, timerLabel, messageLabel
local destructionLabel
local statRows = {}
local scoreRows = {}
local scoreboard, statsPanel, itemName, itemAmmo, cooldownBar, crosshair

local function panel(name, anchor, position, size)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = anchor
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = COLORS.panel
	frame.BackgroundTransparency = 0.12
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Transparency = 0.85
	stroke.Thickness = 1
	stroke.Parent = frame

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 195))
	gradient.Parent = frame

	return frame
end

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = props.pos
	l.Size = props.sz
	l.Font = props.font or Enum.Font.GothamMedium
	l.TextSize = props.textSize or 14
	l.TextColor3 = props.color or COLORS.text
	l.TextXAlignment = props.align or Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Text = props.text or ""
	l.Parent = parent
	return l
end

local function bar(parent, pos, size, color)
	local track = Instance.new("Frame")
	track.Position = pos
	track.Size = size
	track.BackgroundColor3 = COLORS.track
	track.BorderSizePixel = 0
	track.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 2)
	corner.Parent = track

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = track

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 2)
	fillCorner.Parent = fill

	return fill
end

local function buildTopBar()
	local top = panel("TopBar", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 14), UDim2.new(0, 380, 0, 78))
	phaseLabel = label(top, {
		pos = UDim2.new(0, 0, 0, 8), sz = UDim2.new(1, 0, 0, 16),
		font = Enum.Font.GothamBold, textSize = 13, color = COLORS.accent,
		align = Enum.TextXAlignment.Center,
	})
	timerLabel = label(top, {
		pos = UDim2.new(0, 0, 0, 22), sz = UDim2.new(1, 0, 0, 36),
		font = Enum.Font.GothamBlack, textSize = 30, align = Enum.TextXAlignment.Center,
	})
	messageLabel = label(top, {
		pos = UDim2.new(0, 0, 0, 56), sz = UDim2.new(1, 0, 0, 16),
		textSize = 13, color = COLORS.muted, align = Enum.TextXAlignment.Center,
	})
end

local function buildScoreboard()
	scoreboard = panel("Standings", Vector2.new(1, 0), UDim2.new(1, -14, 0, 14), UDim2.new(0, 230, 0, 40))
	label(scoreboard, {
		pos = UDim2.new(0, 12, 0, 8), sz = UDim2.new(1, -24, 0, 16),
		font = Enum.Font.GothamBold, textSize = 13, color = COLORS.accent, text = "STANDINGS",
	})
	for i = 1, MAX_ROWS do
		local y = 30 + (i - 1) * 18
		local name = label(scoreboard, { pos = UDim2.new(0, 12, 0, y), sz = UDim2.new(0.6, 0, 0, 16), textSize = 13 })
		local score = label(scoreboard, {
			pos = UDim2.new(0.5, 0, 0, y), sz = UDim2.new(0.5, -12, 0, 16),
			font = Enum.Font.GothamBold, textSize = 13, align = Enum.TextXAlignment.Right,
		})
		name.Visible = false
		score.Visible = false
		scoreRows[i] = { name = name, score = score }
	end
end

local function buildStatsPanel()
	statsPanel = panel("Upgrades", Vector2.new(0, 1), UDim2.new(0, 14, 1, -14), UDim2.new(0, 250, 0, 36 + #STAT_ORDER * 24))
	label(statsPanel, {
		pos = UDim2.new(0, 12, 0, 8), sz = UDim2.new(0, 120, 0, 16),
		font = Enum.Font.GothamBold, textSize = 13, color = COLORS.accent, text = "UPGRADES",
	})
	destructionLabel = label(statsPanel, {
		pos = UDim2.new(0, 120, 0, 8), sz = UDim2.new(1, -132, 0, 16),
		font = Enum.Font.GothamBold, textSize = 13, align = Enum.TextXAlignment.Right, text = "0",
	})

	for i, name in ipairs(STAT_ORDER) do
		local y = 30 + (i - 1) * 24
		label(statsPanel, {
			pos = UDim2.new(0, 12, 0, y), sz = UDim2.new(0.6, 0, 0, 14),
			textSize = 12, color = COLORS.muted, text = Config.UpgradeStats[name].label,
		})
		local value = label(statsPanel, {
			pos = UDim2.new(0.4, 0, 0, y), sz = UDim2.new(0.6, -12, 0, 14),
			font = Enum.Font.GothamBold, textSize = 12, align = Enum.TextXAlignment.Right, text = "x1.00",
		})
		local fill = bar(statsPanel, UDim2.new(0, 12, 0, y + 15), UDim2.new(1, -24, 0, 4), COLORS.accent)
		statRows[name] = { value = value, fill = fill }
	end
end

local function buildItemPanel()
	local item = panel("Item", Vector2.new(1, 1), UDim2.new(1, -14, 1, -14), UDim2.new(0, 230, 0, 62))
	itemName = label(item, {
		pos = UDim2.new(0, 12, 0, 8), sz = UDim2.new(1, -24, 0, 18),
		font = Enum.Font.GothamBold, textSize = 15,
	})
	itemAmmo = label(item, {
		pos = UDim2.new(0, 12, 0, 28), sz = UDim2.new(1, -24, 0, 14),
		textSize = 12, color = COLORS.muted,
	})
	cooldownBar = bar(item, UDim2.new(0, 12, 1, -10), UDim2.new(1, -24, 0, 4), COLORS.good)
end

local function buildCrosshair()
	crosshair = Instance.new("Frame")
	crosshair.Name = "Crosshair"
	crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshair.Position = UDim2.new(0.5, 0, 0.5, 0)
	crosshair.Size = UDim2.new(0, 14, 0, 14)
	crosshair.BackgroundTransparency = 1
	crosshair.Visible = false
	crosshair.Parent = gui

	local ring = Instance.new("UIStroke")
	ring.Color = Color3.new(1, 1, 1)
	ring.Thickness = 2
	ring.Parent = crosshair

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = crosshair
end

local function refreshScoreboard()
	local players = Players:GetPlayers()
	local function score(p)
		local ls = p:FindFirstChild("leaderstats")
		local d = ls and ls:FindFirstChild("Destruction")
		return d and d.Value or 0
	end
	table.sort(players, function(a, b)
		return score(a) > score(b)
	end)

	local shown = math.min(#players, MAX_ROWS)
	for i, row in ipairs(scoreRows) do
		local p = players[i]
		row.name.Visible = p ~= nil and i <= shown
		row.score.Visible = row.name.Visible
		if row.name.Visible then
			row.name.Text = p.Name
			row.name.TextColor3 = p == player and COLORS.accent or COLORS.text
			row.score.Text = tostring(score(p))
		end
	end
	scoreboard.Size = UDim2.new(0, 230, 0, 40 + shown * 18)
end

local function formatTime(seconds)
	local s = math.floor(seconds)
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

function Hud.Init()
	gui = Instance.new("ScreenGui")
	gui.Name = "DestructionHUD"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	buildTopBar()
	buildScoreboard()
	buildStatsPanel()
	buildItemPanel()
	buildCrosshair()

	Remotes.RoundUpdated.OnClientEvent:Connect(function(phase, message, seconds)
		phaseLabel.Text = PHASE_TEXT[phase] or phase
		phaseLabel.TextColor3 = PHASE_COLOR[phase] or COLORS.accent
		messageLabel.Text = message or ""
		timerLabel.Text = (seconds and seconds > 0) and formatTime(seconds) or ""
	end)

	Remotes.StatsUpdated.OnClientEvent:Connect(function(data)
		destructionLabel.Text = tostring(data.Destruction)
		for name, row in pairs(statRows) do
			local mult = data.Multipliers[name] or 1
			row.value.Text = string.format("x%.2f", mult)
			row.fill.Size = UDim2.new(math.clamp((mult - 1) / Config.MaxUpgradeBonus, 0, 1), 0, 1, 0)
		end
	end)

	-- Item and cannon panel. Runs every frame so cooldowns feel responsive.
	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")

		if player:GetAttribute("Mounted") then
			itemName.Text = "CANNON MOUNTED"
			itemAmmo.Text = "Aim with the mouse, click to fire"
			cooldownBar.Size = UDim2.new(1, 0, 1, 0)
			crosshair.Visible = true
		elseif tool and tool:GetAttribute("ItemType") then
			crosshair.Visible = false
			itemName.Text = tool.Name
			local ammo = tool:GetAttribute("Ammo")
			itemAmmo.Text = ammo and ("Ammo: " .. ammo) or "Unlimited"
			local remaining = math.max(0, (tool:GetAttribute("NextUse") or 0) - os.clock())
			cooldownBar.Size = UDim2.new(remaining > 0 and 0.25 or 1, 0, 1, 0)
			cooldownBar.BackgroundColor3 = remaining > 0 and COLORS.accent or COLORS.good
		else
			crosshair.Visible = false
			itemName.Text = "NO ITEM"
			itemAmmo.Text = "Find items around the city"
			cooldownBar.Size = UDim2.new(0, 0, 1, 0)
		end
	end)

	task.spawn(function()
		while true do
			refreshScoreboard()
			task.wait(0.5)
		end
	end)
end

return Hud
