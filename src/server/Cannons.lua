-- Street cannons. Mounted players aim with the mouse, the server rotates the turret and barrel,
-- and shots fire along the barrel. Turrets and barrels are breakable; a broken cannon can't be used.
local Workspace = game:GetService("Workspace")
local Config = require(game.ReplicatedStorage.Shared.Config)
local Stats = require(script.Parent.Stats)
local Destruction = require(script.Parent.Destruction)

local Cannons = {}

local mountedBy = {}   -- player -> cannon model
local lastFire = {}    -- cannon model -> os.clock()
local lastAim = {}     -- cannon model -> os.clock()
local AIM_INTERVAL = 0.08

local function isIntact(cannon)
	local turret = cannon:FindFirstChild("Turret")
	local barrel = cannon:FindFirstChild("Barrel")
	return turret ~= nil and barrel ~= nil and turret.Anchored and barrel.Anchored
end

-- Positions the turret (yaw) and barrel (pitch) around the cannon's pivot
local function setPose(cannon, yaw, pitch)
	local turret = cannon:FindFirstChild("Turret")
	local barrel = cannon:FindFirstChild("Barrel")
	if not turret or not barrel then return end

	local pivot = cannon:GetAttribute("Pivot")
	local turretCF = CFrame.new(pivot) * CFrame.Angles(0, yaw, 0)
	turret.CFrame = turretCF
	barrel.CFrame = turretCF * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -3)
end

-- Turns the barrel toward a world point, clamped to the elevation limits
local function aimAt(cannon, aim)
	local pivot = cannon:GetAttribute("Pivot")
	if not pivot then return end

	local d = aim - pivot
	local horizontal = Vector3.new(d.X, 0, d.Z)
	if horizontal.Magnitude < 0.5 then return end

	local yaw = math.atan2(-d.X, -d.Z)
	local pitch = math.clamp(
		math.atan2(d.Y, horizontal.Magnitude),
		math.rad(Config.CannonMinElevation),
		math.rad(Config.CannonMaxElevation)
	)
	setPose(cannon, yaw, pitch)
end

local function setPromptText(cannon, text)
	local base = cannon.PrimaryPart
	local prompt = base and base:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.ActionText = text
	end
end

local function release(player)
	local cannon = mountedBy[player]
	mountedBy[player] = nil
	player:SetAttribute("Mounted", nil)
	if cannon then
		cannon:SetAttribute("Operator", nil)
		setPromptText(cannon, "Mount cannon")
	end
end

local function dismount(player)
	local cannon = mountedBy[player]
	release(player)

	local character = player.Character
	if cannon and cannon.Parent and character then
		character:PivotTo(cannon:GetPivot() * CFrame.new(0, 0, 6))
	end
	Stats.ApplyCharacter(player)
end

local function mount(player, cannon)
	if mountedBy[player] or cannon:GetAttribute("Operator") or not isIntact(cannon) then return end

	mountedBy[player] = cannon
	cannon:SetAttribute("Operator", player.UserId)
	player:SetAttribute("Mounted", true)
	setPromptText(cannon, "Dismount")

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:UnequipTools()
	end
	if character then
		character:PivotTo(cannon:GetPivot() * CFrame.new(0, 3, 2))
	end
	Stats.ApplyCharacter(player)
end

-- Called after each map build. Dismounts everyone from the old map and wires prompts.
function Cannons.Setup(map)
	for player in pairs(mountedBy) do
		release(player)
	end
	mountedBy = {}
	lastFire = {}
	lastAim = {}

	local folder = map:FindFirstChild("Cannons")
	if not folder then return end

	local list = folder:GetChildren()
	for _, cannon in ipairs(list) do
		local base = cannon.PrimaryPart
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Mount cannon"
		prompt.ObjectText = "Street cannon"
		prompt.HoldDuration = 0.4
		prompt.MaxActivationDistance = 10
		prompt.Parent = base

		prompt.Triggered:Connect(function(player)
			if mountedBy[player] == cannon then
				dismount(player)
			else
				mount(player, cannon)
			end
		end)
	end

	-- Watch for cannons being destroyed while in use
	task.spawn(function()
		while map.Parent do
			task.wait(0.5)
			for _, cannon in ipairs(list) do
				if cannon.Parent and not isIntact(cannon) then
					local prompt = cannon.PrimaryPart and cannon.PrimaryPart:FindFirstChildOfClass("ProximityPrompt")
					if prompt then
						prompt.Enabled = false
					end
				end
			end
			for player, cannon in pairs(mountedBy) do
				if not isIntact(cannon) then
					dismount(player)
				end
			end
		end
	end)
end

-- Throttled aim updates from the client, so the turret visibly tracks the mouse for everyone
function Cannons.Aim(player, aim)
	local cannon = mountedBy[player]
	if not cannon or not isIntact(cannon) then return end

	local now = os.clock()
	if now - (lastAim[cannon] or 0) < AIM_INTERVAL then return end
	lastAim[cannon] = now

	aimAt(cannon, aim)
end

function Cannons.Fire(player, aim)
	local cannon = mountedBy[player]
	if not cannon or not isIntact(cannon) then return end

	local now = os.clock()
	if now - (lastFire[cannon] or 0) < Config.CannonCooldown / Stats.GetMultiplier(player, "Haste") then return end

	aimAt(cannon, aim)

	local barrel = cannon:FindFirstChild("Barrel")
	if not barrel then return end

	local muzzle = (barrel.CFrame * CFrame.new(0, 0, -3)).Position
	local direction = barrel.CFrame.LookVector

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { cannon }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	params.FilterDescendantsInstances = ignore

	local result = Workspace:Raycast(muzzle, direction * Config.CannonMaxRange, params)
	local impact = result and result.Position or (muzzle + direction * Config.CannonMaxRange)

	lastFire[cannon] = now

	local blast = Stats.GetMultiplier(player, "BlastPower")
	Destruction.Explode(
		impact,
		Config.CannonBaseRadius * Stats.GetMultiplier(player, "BlastRadius"),
		Config.CannonBaseDamage * blast,
		player,
		{ Kind = "Default" }
	)
end

function Cannons.Forget(player)
	if mountedBy[player] then
		release(player)
	end
end

return Cannons
