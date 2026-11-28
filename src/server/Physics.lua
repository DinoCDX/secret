-- Collision groups. Debris never collides with players, so rubble can't trap or launch people
-- unexpectedly, but debris still hits the world and other debris.
local PhysicsService = game:GetService("PhysicsService")

local Physics = {}

local GROUP_DEBRIS = "Debris"
local GROUP_PLAYERS = "Players"

function Physics.Setup()
	for _, name in ipairs({ GROUP_DEBRIS, GROUP_PLAYERS }) do
		pcall(function()
			PhysicsService:RegisterCollisionGroup(name)
		end)
	end
	PhysicsService:CollisionGroupSetCollidable(GROUP_DEBRIS, GROUP_PLAYERS, false)
end

-- Puts every part of a character into the Players group, including parts added later (accessories, tools)
function Physics.AssignCharacter(character)
	local function assign(part)
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUP_PLAYERS
		end
	end

	for _, part in ipairs(character:GetDescendants()) do
		assign(part)
	end
	character.DescendantAdded:Connect(assign)
end

return Physics
