-- Turns a character into a ragdoll by swapping Motor6Ds for BallSocketConstraints,
-- then restores it after a duration. Server-owned so exploiters can't fight it.
local Players = game:GetService("Players")
local Config = require(game.ReplicatedStorage.Shared.Config)

local Ragdoll = {}

-- Returns true if the ragdoll was applied
function Ragdoll.Apply(character, duration)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return false end
	if character:GetAttribute("Ragdolled") then return false end
	if os.clock() < (character:GetAttribute("RagdollReadyAt") or 0) then return false end

	local owner = Players:GetPlayerFromCharacter(character)
	local root = character:FindFirstChild("HumanoidRootPart")

	character:SetAttribute("Ragdolled", true)
	humanoid.AutoRotate = false
	humanoid.PlatformStand = true

	-- Take physics ownership away from the client so ragdolls can't be faked
	if root then
		pcall(function() root:SetNetworkOwner(nil) end)
	end

	local joints = {}
	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") and motor.Part0 and motor.Part1 then
			local a0 = Instance.new("Attachment")
			a0.CFrame = motor.C0
			a0.Parent = motor.Part0

			local a1 = Instance.new("Attachment")
			a1.CFrame = motor.C1
			a1.Parent = motor.Part1

			local socket = Instance.new("BallSocketConstraint")
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.Parent = motor.Part0

			motor.Enabled = false
			table.insert(joints, { motor = motor, socket = socket, a0 = a0, a1 = a1 })
		end
	end

	task.delay(duration, function()
		for _, joint in ipairs(joints) do
			if joint.motor.Parent then
				joint.motor.Enabled = true
			end
			joint.socket:Destroy()
			joint.a0:Destroy()
			joint.a1:Destroy()
		end

		character:SetAttribute("Ragdolled", nil)
		character:SetAttribute("RagdollReadyAt", os.clock() + Config.RagdollCooldown)

		if humanoid.Parent and humanoid.Health > 0 then
			humanoid.PlatformStand = false
			humanoid.AutoRotate = true
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end

		if root and root.Parent then
			pcall(function() root:SetNetworkOwner(owner) end)
		end
	end)

	return true
end

return Ragdoll
