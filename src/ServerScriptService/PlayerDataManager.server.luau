--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)

local PlayerDataManager = {}

-- Active player session data: [player] = { eggs = 1, team = "FFA" | "Red" | "Blue", steals = 0 }
local playerData: { [Player]: { eggs: number, team: string, steals: number } } = {}

function PlayerDataManager.InitPlayer(player: Player)
	playerData[player] = {
		eggs = GameConfig.StartingEggsPerPlayer,
		team = "FFA",
		steals = 0,
	}

	-- Create leaderstats for client scoreboard
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local eggsStat = Instance.new("IntValue")
	eggsStat.Name = "Eggs"
	eggsStat.Value = GameConfig.StartingEggsPerPlayer
	eggsStat.Parent = leaderstats

	local teamStat = Instance.new("StringValue")
	teamStat.Name = "Team"
	teamStat.Value = "None"
	teamStat.Parent = leaderstats
end

function PlayerDataManager.RemovePlayer(player: Player)
	playerData[player] = nil
end

function PlayerDataManager.GetEggs(player: Player): number
	if playerData[player] then
		return playerData[player].eggs
	end
	return 0
end

function PlayerDataManager.SetEggs(player: Player, count: number)
	if playerData[player] then
		playerData[player].eggs = math.max(0, count)
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			local eggsStat = leaderstats:FindFirstChild("Eggs") :: IntValue
			if eggsStat then
				eggsStat.Value = playerData[player].eggs
			end
		end
	end
end

function PlayerDataManager.AddEggs(player: Player, amount: number)
	local current = PlayerDataManager.GetEggs(player)
	PlayerDataManager.SetEggs(player, current + amount)
end

function PlayerDataManager.RemoveEggs(player: Player, amount: number): number
	local current = PlayerDataManager.GetEggs(player)
	local actualRemoved = math.min(current, amount)
	PlayerDataManager.SetEggs(player, current - actualRemoved)
	return actualRemoved
end

function PlayerDataManager.GetTeam(player: Player): string
	if playerData[player] then
		return playerData[player].team
	end
	return "None"
end

function PlayerDataManager.SetTeam(player: Player, teamName: string)
	if playerData[player] then
		playerData[player].team = teamName
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			local teamStat = leaderstats:FindFirstChild("Team") :: StringValue
			if teamStat then
				teamStat.Value = teamName
			end
		end
	end
end

-- Assign team with max 5 players limit
function PlayerDataManager.AssignBalancedTeam(player: Player): string
	local redCount = 0
	local blueCount = 0

	for p, data in pairs(playerData) do
		if p ~= player then
			if data.team == "Red" then
				redCount += 1
			elseif data.team == "Blue" then
				blueCount += 1
			end
		end
	end

	local assignedTeam = "Red"
	if redCount >= GameConfig.Teams.Red.MaxPlayers and blueCount < GameConfig.Teams.Blue.MaxPlayers then
		assignedTeam = "Blue"
	elseif blueCount < redCount and blueCount < GameConfig.Teams.Blue.MaxPlayers then
		assignedTeam = "Blue"
	elseif redCount < GameConfig.Teams.Red.MaxPlayers then
		assignedTeam = "Red"
	else
		-- Both teams full (max 5 each = 10 total)
		assignedTeam = "Spectator"
	end

	PlayerDataManager.SetTeam(player, assignedTeam)
	return assignedTeam
end

function PlayerDataManager.ResetPlayerForRound(player: Player, mode: string)
	PlayerDataManager.SetEggs(player, GameConfig.StartingEggsPerPlayer)
	if mode == GameConfig.Modes.FFA then
		PlayerDataManager.SetTeam(player, "FFA")
	elseif mode == GameConfig.Modes.TEAM_5V5 then
		PlayerDataManager.AssignBalancedTeam(player)
	end
end

function PlayerDataManager.GetTeamEggTotal(teamName: string): number
	local total = 0
	for _, data in pairs(playerData) do
		if data.team == teamName then
			total += data.eggs
		end
	end
	return total
end

-- Event Listeners
Players.PlayerAdded:Connect(function(player)
	PlayerDataManager.InitPlayer(player)
end)

Players.PlayerRemoving:Connect(function(player)
	PlayerDataManager.RemovePlayer(player)
end)

-- Global exposure for other server scripts
_G.PlayerDataManager = PlayerDataManager

return PlayerDataManager
