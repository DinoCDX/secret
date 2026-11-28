-- Mounted street cannons. Players walk up, mount with a prompt, and fire with clicks.
local Workspace = game:GetService("Workspace")
local Config = require(game.ReplicatedStorage.Shared.Config)
local Stats = require(script.Parent.Stats)
local Destruction = require(script.Parent.Destruction)

local Cannons = {}

local mountedBy = {}   -- player -> cannon model
local lastFire = {}    -- cannon model -> os.clock() of last shot

local function setPromptText(cannon, text)
	local base = cannon.PrimaryPart
	local prompt = base and base:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.ActionText = text
	end
end

-- Clears the mount without moving the character (used when the character is removed)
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
	if mountedBy[player] or cannon:GetAttribute("Operator") then return end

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

-- Called after each map build. Dismounts everyone from the old map and wires new prompts.
function Cannons.Setup(map)
	for player in pairs(mountedBy) do
		release(player)
	end
	mountedBy = {}
	lastFire = {}

	local folder = map:FindFirstChild("Cannons")
	if not folder then return end

	for _, cannon in ipairs(folder:GetChildren()) do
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
end

function Cannons.Fire(player, aim)
	local cannon = mountedBy[player]
	if not cannon or not cannon.Parent then return end

	local now = os.clock()
	if now - (lastFire[cannon] or 0) < Config.CannonCooldown then return end

	local barrel = cannon:FindFirstChild("Barrel")
	if not barrel then return end

	local muzzle = (barrel.CFrame * CFrame.new(0, 0, -3.2)).Position
	local offset = aim - muzzle
	if offset.Magnitude < 2 then return end
	local direction = offset.Unit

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
		Config.CannonBaseRadius * (1 + (blast - 1) * 0.5),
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
