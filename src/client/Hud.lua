-- HUD for every screen. All sizes scale from the screen, so phones, tablets, and monitors share one layout.
-- Touch players get FIRE and STANDINGS buttons. Keyboard players hold Tab. Gamepad players use R2 and Y.
-- The layout rebuilds when the screen size changes, and the last known round state is replayed onto it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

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

local state = { phase = "Waiting", message = "", seconds = 0, destruction = 0, multipliers = {} }
local refs = {}
local gui
local scale = 1
local onFire
local tabHeld = false
local panelToggled = false

-- Pixel helpers. Negative values keep their sign so right-side anchors still work.
local function px(n)
	if n == 0 then return 0 end
	local v = math.max(1, math.round(math.abs(n) * scale))
	return n < 0 and -v or v
end

local function sz(w, h)
	return UDim2.fromOffset(px(w), px(h))
end

local function ps(x, y)
	return UDim2.fromOffset(px(x), px(y))
end

local function fontPx(n)
	return math.max(10, px(n))
end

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

local function refreshPanel()
	if refs.detail then
		refs.detail.Visible = tabHeld or panelToggled
	end
end

local function refreshScores()
	local list = sortedPlayers()
	local shown = math.min(#list, MAX_ROWS)
	for i, row in ipairs(refs.scoreRows) do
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

local function applyState()
	if not refs.phase then return end

	refs.phase.Text = PHASE_TEXT[state.phase] or state.phase
	refs.phase.TextColor3 = state.phase == "Round" and Color3.fromRGB(160, 230, 170) or Theme.primary
	refs.timer.Text = (state.seconds and state.seconds > 0) and formatTime(state.seconds) or "--"
	refs.score.Text = string.format("%d pts", state.destruction)

	for name, row in pairs(refs.statRows) do
		local mult = state.multipliers[name] or 1
		row.value.Text = string.format("x%.2f", mult)
		row.fill.Size = UDim2.new(math.clamp((mult - 1) / Config.MaxUpgradeBonus, 0, 1), 0, 1, 0)
	end

	refs.summary.Visible = state.phase == "RoundOver"
	if refs.summary.Visible then
		refs.summaryWinner.Text = state.message
		local list = sortedPlayers()
		for i, line in ipairs(refs.summaryLines) do
			local p = list[i]
			line.Text = p and string.format("%d.  %s  -  %d pts", i, p.Name, destructionOf(p)) or ""
		end
	end

	refreshScores()
	refreshPanel()
end

local function buildStatus()
	local chip = Theme.Surface("Status", gui, {
		anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(12)), size = sz(200, 52),
	})
	refs.phase = Theme.Text(chip, {
		pos = UDim2.new(0, 0, 0, px(8)), size = UDim2.new(1, 0, 0, px(14)),
		font = Theme.fontBold, textSize = fontPx(11), color = Theme.primary, text = "WAITING",
	})
	refs.timer = Theme.Text(chip, {
		pos = UDim2.new(0, 0, 0, px(22)), size = UDim2.new(1, 0, 0, px(26)),
		font = Theme.fontBold, textSize = fontPx(18), text = "--",
	})
end

-- Portrait phones stack the score and standings under the status chip, so nothing overlaps.
local function buildScore(narrow)
	local chip = Theme.Surface("Score", gui, narrow and {
		anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(68)), size = sz(150, 36),
	} or {
		anchor = Vector2.new(1, 0), pos = UDim2.new(1, px(-12), 0, px(12)), size = sz(150, 40),
	})
	refs.score = Theme.Text(chip, {
		size = UDim2.new(1, -px(28), 1, 0), pos = UDim2.new(0, px(14), 0, 0),
		font = Theme.fontBold, textSize = fontPx(14), color = Theme.primary,
		align = Enum.TextXAlignment.Right, text = "0 pts",
	})
end

-- Standings toggle. Works with a finger, a mouse, or a gamepad Y button.
local function buildToggle(narrow)
	local button = Instance.new("TextButton")
	button.Name = "StandingsToggle"
	if narrow then
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Position = UDim2.new(0.5, 0, 0, px(110))
	else
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, px(-12), 0, px(60))
	end
	button.Size = sz(150, 36)
	button.BackgroundColor3 = Theme.surfaceContainerHigh
	button.BorderSizePixel = 0
	button.Font = Theme.fontBold
	button.TextSize = fontPx(12)
	button.TextColor3 = Theme.primary
	button.Text = UserInputService.TouchEnabled and "STANDINGS" or "STANDINGS  ·  TAB"
	button.Parent = gui
	Theme.Round(button, 999)
	button.Activated:Connect(function()
		panelToggled = not panelToggled
		refreshPanel()
	end)
end

local function buildItem()
	local chip = Theme.Surface("Item", gui, {
		anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, px(-20)), size = sz(300, 58), visible = false,
	})
	refs.itemChip = chip
	refs.itemName = Theme.Text(chip, {
		pos = UDim2.new(0, px(22), 0, px(9)), size = UDim2.new(1, -px(44), 0, px(16)),
		font = Theme.fontBold, textSize = fontPx(14), align = Enum.TextXAlignment.Left,
	})
	refs.itemSub = Theme.Text(chip, {
		pos = UDim2.new(0, px(22), 0, px(29)), size = UDim2.new(1, -px(44), 0, px(14)),
		textSize = fontPx(12), color = Theme.onSurfaceVariant, align = Enum.TextXAlignment.Left,
	})
end

-- FIRE / USE button for touch. Shows while mounted on a cannon or holding an item.
local function buildFire()
	local button = Instance.new("TextButton")
	button.Name = "Fire"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, px(-28), 1, px(-270)) -- clears the Roblox jump button in the bottom-right corner
	button.Size = sz(104, 104)
	button.BackgroundColor3 = Theme.primary
	button.BorderSizePixel = 0
	button.Font = Theme.fontBold
	button.TextSize = fontPx(18)
	button.TextColor3 = Color3.fromRGB(40, 20, 80)
	button.Text = "FIRE"
	button.Visible = false
	button.Parent = gui
	Theme.Round(button, 999)
	button.Activated:Connect(function()
		if onFire then onFire() end
	end)
	refs.fire = button
end

local function buildCrosshair()
	local crosshair = Instance.new("Frame")
	crosshair.Name = "Crosshair"
	crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshair.Position = UDim2.new(0.5, 0, 0.5, 0)
	crosshair.Size = sz(16, 16)
	crosshair.BackgroundTransparency = 1
	crosshair.Visible = false
	crosshair.Parent = gui
	Theme.Round(crosshair, 999)

	local ring = Instance.new("UIStroke")
	ring.Color = Color3.new(1, 1, 1)
	ring.Thickness = 2
	ring.Parent = crosshair
	refs.crosshair = crosshair
end

local function buildDetail(viewportX)
	local w = math.floor(math.min(px(560), viewportX - 24))
	local h = px(330)
	local panel = Theme.Surface("Detail", gui, {
		anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 0.5, 0), size = UDim2.fromOffset(w, h),
		color = Theme.surfaceContainerHigh, radius = px(28), visible = false,
	})

	local half = math.floor(w / 2)
	local colW = half - px(32)

	Theme.Text(panel, {
		pos = ps(20, 18), size = UDim2.fromOffset(colW, px(16)),
		font = Theme.fontBold, textSize = fontPx(12), color = Theme.primary,
		align = Enum.TextXAlignment.Left, text = "UPGRADES",
	})
	Theme.Text(panel, {
		pos = UDim2.fromOffset(half + px(12), px(18)), size = UDim2.fromOffset(colW, px(16)),
		font = Theme.fontBold, textSize = fontPx(12), color = Theme.primary,
		align = Enum.TextXAlignment.Left, text = "STANDINGS",
	})

	refs.statRows = {}
	for i, name in ipairs(STAT_ORDER) do
		local y = px(46) + (i - 1) * px(32)
		Theme.Text(panel, {
			pos = UDim2.fromOffset(px(20), y), size = UDim2.fromOffset(colW - px(56), px(14)),
			textSize = fontPx(11), color = Theme.onSurfaceVariant,
			align = Enum.TextXAlignment.Left, text = Config.UpgradeStats[name].label,
		})
		local value = Theme.Text(panel, {
			pos = UDim2.fromOffset(px(20) + colW - px(56), y), size = UDim2.fromOffset(px(56), px(14)),
			font = Theme.fontBold, textSize = fontPx(11), align = Enum.TextXAlignment.Right, text = "x1.00",
		})
		local fill = Theme.Bar(panel, UDim2.fromOffset(px(20), y + px(18)), UDim2.fromOffset(colW, px(6)), Theme.primary)
		refs.statRows[name] = { value = value, fill = fill }
	end

	refs.scoreRows = {}
	for i = 1, MAX_ROWS do
		local y = px(46) + (i - 1) * px(30)
		local nameLabel = Theme.Text(panel, {
			pos = UDim2.fromOffset(half + px(12), y), size = UDim2.fromOffset(colW - px(70), px(16)),
			textSize = fontPx(13), align = Enum.TextXAlignment.Left,
		})
		local scoreLabel = Theme.Text(panel, {
			pos = UDim2.fromOffset(w - px(20) - px(70), y), size = UDim2.fromOffset(px(70), px(16)),
			font = Theme.fontBold, textSize = fontPx(13), color = Theme.primary, align = Enum.TextXAlignment.Right,
		})
		nameLabel.Visible = false
		scoreLabel.Visible = false
		refs.scoreRows[i] = { name = nameLabel, score = scoreLabel }
	end

	refs.detail = panel
end

local function buildSummary(viewportX)
	local w = math.floor(math.min(px(340), viewportX - 24))
	local card = Theme.Surface("Summary", gui, {
		anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 0.5, px(-40)), size = UDim2.fromOffset(w, px(220)),
		color = Theme.surfaceContainerHigh, radius = px(28), visible = false,
	})
	Theme.Text(card, {
		pos = ps(0, 22), size = UDim2.new(1, 0, 0, px(16)),
		font = Theme.fontBold, textSize = fontPx(12), color = Theme.primary, text = "ROUND OVER",
	})
	refs.summaryWinner = Theme.Text(card, {
		pos = ps(20, 46), size = UDim2.new(1, -px(40), 0, px(28)),
		font = Theme.fontBold, textSize = fontPx(18), text = "",
	})
	refs.summaryLines = {}
	for i = 1, 3 do
		refs.summaryLines[i] = Theme.Text(card, {
			pos = UDim2.fromOffset(px(30), px(96) + (i - 1) * px(26)), size = UDim2.new(1, -px(60), 0, px(18)),
			textSize = fontPx(13), color = Theme.onSurfaceVariant, align = Enum.TextXAlignment.Left,
		})
	end
	refs.summary = card
end

-- Keyboard hint, hidden on touch screens
local function buildHint()
	refs.hint = Theme.Text(gui, {
		pos = UDim2.new(0, px(12), 1, px(-12)), size = sz(340, 16),
		textSize = fontPx(11), color = Theme.onSurfaceVariant, align = Enum.TextXAlignment.Left,
		text = "Hold TAB for standings  ·  Click to fire",
	})
	refs.hint.AnchorPoint = Vector2.new(0, 1)
end

local function build()
	if gui then gui:Destroy() end
	scale = Theme.Scale()
	local viewport = Workspace.CurrentCamera.ViewportSize
	refs = {}

	gui = Instance.new("ScreenGui")
	gui.Name = "DestructionHUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	local narrow = viewport.X < viewport.Y or viewport.X < 640
	buildStatus()
	buildScore(narrow)
	buildToggle(narrow)
	buildItem()
	buildFire()
	buildCrosshair()
	buildDetail(viewport.X)
	buildSummary(viewport.X)
	buildHint()
	applyState()
end

function Hud.Init(fireFn)
	onFire = fireFn
	build()

	local queued = false
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if queued then return end
		queued = true
		task.delay(0.2, function()
			queued = false
			build()
		end)
	end)

	Remotes.RoundUpdated.OnClientEvent:Connect(function(phase, message, seconds)
		state.phase = phase
		state.message = message
		state.seconds = seconds
		applyState()
	end)

	Remotes.StatsUpdated.OnClientEvent:Connect(function(data)
		state.destruction = data.Destruction
		state.multipliers = data.Multipliers
		applyState()
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.Tab then
			tabHeld = true
			refreshPanel()
		elseif input.KeyCode == Enum.KeyCode.ButtonY then
			panelToggled = not panelToggled
			refreshPanel()
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			if onFire then onFire() end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Tab then
			tabHeld = false
			refreshPanel()
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not refs.itemChip then return end

		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		local mounted = player:GetAttribute("Mounted") == true
		local holding = tool ~= nil and tool:GetAttribute("ItemType") ~= nil
		local touch = UserInputService.TouchEnabled

		refs.itemChip.Visible = mounted or holding
		if mounted then
			refs.itemName.Text = "Cannon"
			refs.itemSub.Text = touch and "Aim with the screen center  ·  tap FIRE" or "Aim with the mouse  ·  click to fire"
		elseif holding then
			refs.itemName.Text = tool.Name
			local ammo = tool:GetAttribute("Ammo")
			local ready = (tool:GetAttribute("NextUse") or 0) <= os.clock()
			local status = ready and "Ready" or "Cooling down"
			refs.itemSub.Text = ammo and (status .. "  ·  " .. ammo .. " left") or status
		end

		refs.fire.Visible = touch and (mounted or holding)
		refs.fire.Text = mounted and "FIRE" or "USE"

		refs.crosshair.Visible = mounted
		if mounted then
			if UserInputService.MouseEnabled then
				local loc = UserInputService:GetMouseLocation()
				local inset = GuiService:GetGuiInset()
				refs.crosshair.Position = UDim2.fromOffset(loc.X, loc.Y - inset.Y)
			else
				refs.crosshair.Position = UDim2.new(0.5, 0, 0.5, 0)
			end
		end

		refs.hint.Visible = not touch
	end)

	task.spawn(function()
		while true do
			refreshScores()
			task.wait(0.5)
		end
	end)
end

return Hud
