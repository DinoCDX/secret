-- Minimal Material 3 style HUD. Always visible: round status pill, score pill, held-item pill, crosshair.
-- Hold Tab for upgrades and standings. The round summary card appears when a round ends.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(script.Parent.Theme)

local player = Players.LocalPlayer
local Hud = {}

local MAX_ROWS = 8
local PHASE_TEXT = {
	Waiting = "WAITING",
	Intermission = "NEXT ROUND",
	Round = "LIVE",
	RoundOver = "ROUND OVER",
}

local STAT_ORDER = {}
for name in pairs(Config.UpgradeStats) do
	table.insert(STAT_ORDER, name)
end
table.sort(STAT_ORDER)

local gui
local statusChip, phaseLabel, timerLabel
local scoreLabel
local itemChip, itemLabel, itemSub
local crosshair
local detail
local statRows, scoreRows = {}, {}
local summary, summaryWinner, summaryLines

local function formatTime(seconds)
	local s = math.floor(seconds)
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function destructionOf(p)
	local ls = p:FindFirstChild("leaderstats")
	local d = ls and ls:FindFirstChild("Destruction")
	return d and d.Value or 0
end

local function sortedPlayers()
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		return destructionOf(a) > destructionOf(b)
	end)
	return list
end

local function buildStatus()
	statusChip = Theme.Surface("Status", gui, {
		anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, 12), size = UDim2.new(0, 180, 0, 44),
	})
	phaseLabel = Theme.Text(statusChip, {
		pos = UDim2.new(0, 0, 0, 7), size = UDim2.new(1, 0, 0, 14),
		font = Theme.fontBold, textSize = 11, color = Theme.primary, text = "WAITING",
	})
	timerLabel = Theme.Text(statusChip, {
		pos = UDim2.new(0, 0, 0, 19), size = UDim2.new(1, 0, 0, 20),
		font = Theme.fontBold, textSize = 17, text = "--",
	})
end

local function buildScore()
	local chip = Theme.Surface("Score", gui, {
		anchor = Vector2.new(1, 0), pos = UDim2.new(1, -12, 0, 12), size = UDim2.new(0, 140, 0, 36),
	})
	scoreLabel = Theme.Text(chip, {
		size = UDim2.new(1, -28, 1, 0), pos = UDim2.new(0, 14, 0, 0),
		font = Theme.fontBold, textSize = 13, color = Theme.primary,
		align = Enum.TextXAlignment.Right, text = "0 pts",
	})
end

local function buildItemChip()
	itemChip = Theme.Surface("Item", gui, {
		anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -16), size = UDim2.new(0, 260, 0, 50),
		visible = false,
	})
	itemLabel = Theme.Text(itemChip, {
		pos = UDim2.new(0, 22, 0, 8), size = UDim2.new(1, -44, 0, 16),
		font = Theme.fontBold, textSize = 13, align = Enum.TextXAlignment.Left,
	})
	itemSub = Theme.Text(itemChip, {
		pos = UDim2.new(0, 22, 0, 26), size = UDim2.new(1, -44, 0, 14),
		textSize = 11, color = Theme.onSurfaceVariant, align = Enum.TextXAlignment.Left,
	})
end

local function buildCrosshair()
	crosshair = Instance.new("Frame")
	crosshair.Name = "Crosshair"
	crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshair.Position = UDim2.new(0.5, 0, 0.5, 0)
	crosshair.Size = UDim2.new(0, 10, 0, 10)
	crosshair.BackgroundTransparency = 1
	crosshair.Visible = false
	crosshair.Parent = gui
	Theme.Round(crosshair, 999)

	local ring = Instance.new("UIStroke")
	ring.Color = Color3.new(1, 1, 1)
	ring.Thickness = 2
	ring.Parent = crosshair
end

local function buildDetail()
	detail = Theme.Surface("Detail", gui, {
		anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 0.5, 0), size = UDim2.new(0, 540, 0, 320),
		color = Theme.surfaceContainerHigh, radius = 28, visible = false,
	})

	Theme.Text(detail, {
		pos = UDim2.new(0, 24, 0, 20), size = UDim2.new(0, 260, 0, 16),
		font = Theme.fontBold, textSize = 12, color = Theme.primary, align = Enum.TextXAlignment.Left, text = "UPGRADES",
	})
	Theme.Text(detail, {
		pos = UDim2.new(0, 290, 0, 20), size = UDim2.new(0, 226, 0, 16),
		font = Theme.fontBold, textSize = 12, color = Theme.primary, align = Enum.TextXAlignment.Left, text = "STANDINGS",
	})

	for i, name in ipairs(STAT_ORDER) do
		local y = 48 + (i - 1) * 32
		Theme.Text(detail, {
			pos = UDim2.new(0, 24, 0, y), size = UDim2.new(0, 150, 0, 14),
			textSize = 11, color = Theme.onSurfaceVariant, align = Enum.TextXAlignment.Left,
			text = Config.UpgradeStats[name].label,
		})
		local value = Theme.Text(detail, {
			pos = UDim2.new(0, 170, 0, y), size = UDim2.new(0, 86, 0, 14),
			font = Theme.fontBold, textSize = 11, align = Enum.TextXAlignment.Right, text = "x1.00",
		})
		local fill = Theme.Bar(detail, UDim2.new(0, 24, 0, y + 18), UDim2.new(0, 232, 0, 6), Theme.primary)
		statRows[name] = { value = value, fill = fill }
	end

	for i = 1, MAX_ROWS do
		local y = 48 + (i - 1) * 30
		local name = Theme.Text(detail, {
			pos = UDim2.new(0, 290, 0, y), size = UDim2.new(0, 160, 0, 16),
			textSize = 13, align = Enum.TextXAlignment.Left,
		})
		local score = Theme.Text(detail, {
			pos = UDim2.new(0, 450, 0, y), size = UDim2.new(0, 66, 0, 16),
			font = Theme.fontBold, textSize = 13, color = Theme.primary, align = Enum.TextXAlignment.Right,
		})
		name.Visible = false
		score.Visible = false
		scoreRows[i] = { name = name, score = score }
	end
end

local function buildSummary()
	summary = Theme.Surface("Summary", gui, {
		anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 0.5, -40), size = UDim2.new(0, 320, 0, 220),
		color = Theme.surfaceContainerHigh, radius = 28, visible = false,
	})
	Theme.Text(summary, {
		pos = UDim2.new(0, 0, 0, 22), size = UDim2.new(1, 0, 0, 16),
		font = Theme.fontBold, textSize = 12, color = Theme.primary, text = "ROUND OVER",
	})
	summaryWinner = Theme.Text(summary, {
		pos = UDim2.new(0, 20, 0, 46), size = UDim2.new(1, -40, 0, 28),
		font = Theme.fontBold, textSize = 20, text = "",
	})
	summaryLines = {}
	for i = 1, 3 do
		summaryLines[i] = Theme.Text(summary, {
			pos = UDim2.new(0, 30, 0, 96 + (i - 1) * 26), size = UDim2.new(1, -60, 0, 18),
			textSize = 13, color = Theme.onSurfaceVariant, align = Enum.TextXAlignment.Left,
		})
	end
end

local function showSummary(message)
	summaryWinner.Text = message or ""
	local list = sortedPlayers()
	for i, line in ipairs(summaryLines) do
		local p = list[i]
		line.Text = p and string.format("%d.  %s  -  %d pts", i, p.Name, destructionOf(p)) or ""
	end
	summary.Visible = true
end

local function refreshDetail()
	local list = sortedPlayers()
	local shown = math.min(#list, MAX_ROWS)
	for i, row in ipairs(scoreRows) do
		local p = list[i]
		local visible = p ~= nil and i <= shown
		row.name.Visible = visible
		row.score.Visible = visible
		if visible then
			row.name.Text = p.Name
			row.name.TextColor3 = p == player and Theme.primary or Theme.onSurface
			row.score.Text = tostring(destructionOf(p))
		end
	end
end

function Hud.Init()
	gui = Instance.new("ScreenGui")
	gui.Name = "DestructionHUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	buildStatus()
	buildScore()
	buildItemChip()
	buildCrosshair()
	buildDetail()
	buildSummary()

	Remotes.RoundUpdated.OnClientEvent:Connect(function(phase, message, seconds)
		phaseLabel.Text = PHASE_TEXT[phase] or phase
		phaseLabel.TextColor3 = phase == "Round" and Color3.fromRGB(160, 230, 170) or Theme.primary
		timerLabel.Text = (seconds and seconds > 0) and formatTime(seconds) or "--"

		if phase == "RoundOver" then
			showSummary(message)
		else
			summary.Visible = false
		end
	end)

	Remotes.StatsUpdated.OnClientEvent:Connect(function(data)
		scoreLabel.Text = string.format("%d pts", data.Destruction)
		for name, row in pairs(statRows) do
			local mult = data.Multipliers[name] or 1
			row.value.Text = string.format("x%.2f", mult)
			row.fill.Size = UDim2.new(math.clamp((mult - 1) / Config.MaxUpgradeBonus, 0, 1), 0, 1, 0)
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.Tab then
			detail.Visible = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Tab then
			detail.Visible = false
		end
	end)

	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")

		if player:GetAttribute("Mounted") then
			itemChip.Visible = true
			itemLabel.Text = "Cannon"
			itemSub.Text = "Aim with the mouse  ·  click to fire"
			crosshair.Visible = true
		elseif tool and tool:GetAttribute("ItemType") then
			itemChip.Visible = true
			crosshair.Visible = false
			itemLabel.Text = tool.Name
			local ammo = tool:GetAttribute("Ammo")
			local ready = (tool:GetAttribute("NextUse") or 0) <= os.clock()
			local status = ready and "Ready" or "Cooling down"
			itemSub.Text = ammo and (status .. "  ·  " .. ammo .. " left") or status
		else
			itemChip.Visible = false
			crosshair.Visible = false
		end
	end)

	task.spawn(function()
		while true do
			refreshDetail()
			task.wait(0.5)
		end
	end)
end

return Hud
