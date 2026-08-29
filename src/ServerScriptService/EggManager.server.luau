--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)

local EggManager = {}

-- Create RemoteEvents for replication and client feedback
local RemoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
if not RemoteEvents then
	RemoteEvents = Instance.new("Folder")
	RemoteEvents.Name = "RemoteEvents"
	RemoteEvents.Parent = ReplicatedStorage
end

local eggStolenEvent = RemoteEvents:FindFirstChild("EggStolen") :: RemoteEvent
if not eggStolenEvent then
	eggStolenEvent = Instance.new("RemoteEvent")
	eggStolenEvent.Name = "EggStolen"
	eggStolenEvent.Parent = RemoteEvents
end

local eggPickedUpEvent = RemoteEvents:FindFirstChild("EggPickedUp") :: RemoteEvent
if not eggPickedUpEvent then
	eggPickedUpEvent = Instance.new("RemoteEvent")
	eggPickedUpEvent.Name = "EggPickedUp"
	eggPickedUpEvent.Parent = RemoteEvents
end

-- Egg physical creation
function EggManager.CreateEggPart(position: Vector3, ownerTeam: string?): Part
	local egg = Instance.new("Part")
	egg.Name = "Egg"
	egg.Shape = Enum.PartType.Ball
	egg.Size = Vector3.new(2, 2.5, 2)
	egg.Material = Enum.Material.SmoothPlastic
	egg.Position = position
	egg.Anchored = false
	egg.CanCollide = true

	if ownerTeam == "Red" then
		egg.Color = Color3.fromRGB(255, 100, 100)
	elseif ownerTeam == "Blue" then
		egg.Color = Color3.fromRGB(100, 100, 255)
	else
		egg.Color = Color3.fromRGB(255, 225, 120) -- Gold/Yellow for neutral/FFA
	end

	-- Add selection box for visual polish
	local selection = Instance.new("SelectionBox")
	selection.Adornee = egg
	selection.Color3 = egg.Color
	selection.Parent = egg

	egg.Parent = Workspace
	return egg
end

local lastStealTimes: { [Player]: number } = {}

-- Handle egg stealing when a player hits/touches another player
function EggManager.StealEgg(attacker: Player, target: Player): boolean
	local PlayerDataManager = _G.PlayerDataManager
	if not PlayerDataManager then return false end

	local currentTime = os.clock()
	local lastTime = lastStealTimes[attacker] or 0
	if currentTime - lastTime < (GameConfig.EggStealCooldown or 1.5) then
		return false
	end

	local attackerTeam = PlayerDataManager.GetTeam(attacker)
	local targetTeam = PlayerDataManager.GetTeam(target)

	-- Cannot steal from same team in 5v5 mode
	if attackerTeam ~= "FFA" and attackerTeam == targetTeam then
		return false
	end

	local targetEggCount = PlayerDataManager.GetEggs(target)
	if targetEggCount <= 0 then
		return false
	end

	-- Steal 1 egg from target and give to attacker
	local removed = PlayerDataManager.RemoveEggs(target, 1)
	if removed > 0 then
		lastStealTimes[attacker] = currentTime
		PlayerDataManager.AddEggs(attacker, removed)

		-- Notify clients for audio/visual theft alert
		eggStolenEvent:FireAllClients(attacker.Name, target.Name, removed)
		return true
	end

	return false
end

-- Handle egg drop on player defeat
function EggManager.DropEggsOnDeath(player: Player)
	local PlayerDataManager = _G.PlayerDataManager
	if not PlayerDataManager then return end

	local character = player.Character
	if not character then return end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	if not root then return end

	local currentEggs = PlayerDataManager.GetEggs(player)
	if currentEggs > 0 then
		local dropCount = math.max(1, math.floor(currentEggs / 2))
		PlayerDataManager.RemoveEggs(player, dropCount)

		for i = 1, dropCount do
			local offset = Vector3.new(math.random(-4, 4), 3, math.random(-4, 4))
			local eggPart = EggManager.CreateEggPart(root.Position + offset, PlayerDataManager.GetTeam(player))

			-- Pickup touch detection for dropped eggs
			local touchedConn: RBXScriptConnection? = nil
			touchedConn = eggPart.Touched:Connect(function(hit)
				local hitChar = hit.Parent
				if not hitChar then return end
				local picker = Players:GetPlayerFromCharacter(hitChar)
				if picker then
					PlayerDataManager.AddEggs(picker, 1)
					eggPickedUpEvent:FireAllClients(picker.Name, 1)
					if touchedConn then touchedConn:Disconnect() end
					eggPart:Destroy()
				end
			end)

			-- Despawn uncollected dropped eggs after 30 sec
			task.delay(30, function()
				if eggPart and eggPart.Parent then
					if touchedConn then touchedConn:Disconnect() end
					eggPart:Destroy()
				end
			end)
		end
	end
end

-- Spawn map eggs periodically on arena pedestals
local activeSpawners = false
function EggManager.StartMapEggSpawner()
	if activeSpawners then return end
	activeSpawners = true

	task.spawn(function()
		local spawnPoints = {
			Vector3.new(0, 5, 0),
			Vector3.new(20, 5, 20),
			Vector3.new(-20, 5, 20),
			Vector3.new(20, 5, -20),
			Vector3.new(-20, 5, -20),
		}

		while activeSpawners do
			task.wait(GameConfig.EggRespawnTime or 5)
			for _, pos in ipairs(spawnPoints) do
				local offsetPos = pos + Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))
				local eggPart = EggManager.CreateEggPart(offsetPos, nil)

				local touchedConn: RBXScriptConnection? = nil
				touchedConn = eggPart.Touched:Connect(function(hit)
					local hitChar = hit.Parent
					if not hitChar then return end
					local picker = Players:GetPlayerFromCharacter(hitChar)
					if picker then
						local PlayerDataManager = _G.PlayerDataManager
						if PlayerDataManager then
							PlayerDataManager.AddEggs(picker, 1)
							eggPickedUpEvent:FireAllClients(picker.Name, 1)
						end
						if touchedConn then touchedConn:Disconnect() end
						eggPart:Destroy()
					end
				end)

				-- Cleanup uncollected map eggs after 20s
				task.delay(20, function()
					if eggPart and eggPart.Parent then
						if touchedConn then touchedConn:Disconnect() end
						eggPart:Destroy()
					end
				end)
			end
		end
	end)
end

-- Connect character setup, steal tool & touch detection
function EggManager.SetupPlayerCharacter(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		local root = character:WaitForChild("HumanoidRootPart") :: BasePart

		humanoid.Died:Connect(function()
			EggManager.DropEggsOnDeath(player)
		end)

		-- Touch detection on character body to trigger steal when tagging an enemy
		root.Touched:Connect(function(hit)
			local targetChar = hit.Parent
			if not targetChar then return end
			local targetPlayer = Players:GetPlayerFromCharacter(targetChar)
			if targetPlayer and targetPlayer ~= player then
				EggManager.StealEgg(player, targetPlayer)
			end
		end)
	end)
end

Players.PlayerAdded:Connect(function(player)
	EggManager.SetupPlayerCharacter(player)
end)

-- Start arena egg spawning loop
EggManager.StartMapEggSpawner()

_G.EggManager = EggManager

return EggManager
