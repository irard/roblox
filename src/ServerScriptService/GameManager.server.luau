--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)

local RemoteEvents = ReplicatedStorage:FindFirstChild("RemoteEvents")
if not RemoteEvents then
	RemoteEvents = Instance.new("Folder")
	RemoteEvents.Name = "RemoteEvents"
	RemoteEvents.Parent = ReplicatedStorage
end

-- Create Remote Events & Functions for game state & mode voting
local gameStateEvent = RemoteEvents:FindFirstChild("GameStateChanged") :: RemoteEvent
if not gameStateEvent then
	gameStateEvent = Instance.new("RemoteEvent")
	gameStateEvent.Name = "GameStateChanged"
	gameStateEvent.Parent = RemoteEvents
end

local voteModeEvent = RemoteEvents:FindFirstChild("VoteMode") :: RemoteEvent
if not voteModeEvent then
	voteModeEvent = Instance.new("RemoteEvent")
	voteModeEvent.Name = "VoteMode"
	voteModeEvent.Parent = RemoteEvents
end

local gameWinnerEvent = RemoteEvents:FindFirstChild("GameWinner") :: RemoteEvent
if not gameWinnerEvent then
	gameWinnerEvent = Instance.new("RemoteEvent")
	gameWinnerEvent.Name = "GameWinner"
	gameWinnerEvent.Parent = RemoteEvents
end

local GameManager = {}

GameManager.States = {
	LOBBY = "Lobby",
	VOTING = "Voting",
	INTERMISSION = "Intermission",
	IN_GAME = "InGame",
	END_GAME = "EndGame",
}

local currentState = GameManager.States.LOBBY
local currentMode = GameConfig.Modes.FFA
local votes = {
	[GameConfig.Modes.FFA] = 0,
	[GameConfig.Modes.TEAM_5V5] = 0,
}
local playerVotes: { [Player]: string } = {}

function GameManager.GetState()
	return currentState
end

function GameManager.GetMode()
	return currentMode
end

function GameManager.CastVote(player: Player, mode: string)
	if currentState ~= GameManager.States.VOTING then return end
	if mode ~= GameConfig.Modes.FFA and mode ~= GameConfig.Modes.TEAM_5V5 then return end

	-- Remove previous vote if any
	local prevVote = playerVotes[player]
	if prevVote then
		votes[prevVote] = math.max(0, votes[prevVote] - 1)
	end

	playerVotes[player] = mode
	votes[mode] = (votes[mode] or 0) + 1
end

voteModeEvent.OnServerEvent:Connect(function(player, mode)
	if typeof(mode) == "string" then
		GameManager.CastVote(player, mode)
	end
end)

function GameManager.DetermineWinningMode(): string
	local ffaVotes = votes[GameConfig.Modes.FFA] or 0
	local teamVotes = votes[GameConfig.Modes.TEAM_5V5] or 0

	if teamVotes > ffaVotes then
		return GameConfig.Modes.TEAM_5V5
	else
		return GameConfig.Modes.FFA
	end
end

function GameManager.CheckWinCondition(): (boolean, string?, Player?)
	local PlayerDataManager = _G.PlayerDataManager
	if not PlayerDataManager then return false, nil, nil end

	local winRules = GameConfig.WinConditions[currentMode]
	local targetEggs = winRules.TargetEggs

	if currentMode == GameConfig.Modes.FFA then
		for _, player in ipairs(Players:GetPlayers()) do
			local eggCount = PlayerDataManager.GetEggs(player)
			if eggCount >= targetEggs then
				return true, player.Name, player
			end
		end
	elseif currentMode == GameConfig.Modes.TEAM_5V5 then
		local redTotal = PlayerDataManager.GetTeamEggTotal("Red")
		local blueTotal = PlayerDataManager.GetTeamEggTotal("Blue")

		if redTotal >= targetEggs then
			return true, "Red Team", nil
		elseif blueTotal >= targetEggs then
			return true, "Blue Team", nil
		end
	end

	return false, nil, nil
end

function GameManager.StartLoop()
	task.spawn(function()
		while true do
			-- LOBBY STATE: Wait for at least 1 player to join
			currentState = GameManager.States.LOBBY
			gameStateEvent:FireAllClients(currentState, "Waiting for players...", 0)
			while #Players:GetPlayers() < 1 do
				task.wait(1)
			end

			-- VOTING STATE: Players vote between FFA (50 eggs win target) and 5v5 Team Battle (100 eggs win target)
			currentState = GameManager.States.VOTING
			votes[GameConfig.Modes.FFA] = 0
			votes[GameConfig.Modes.TEAM_5V5] = 0
			playerVotes = {}

			for i = GameConfig.VotingTime, 1, -1 do
				gameStateEvent:FireAllClients(currentState, "Vote Mode! FFA vs 5v5 Team", i)
				task.wait(1)
			end

			currentMode = GameManager.DetermineWinningMode()

			-- INTERMISSION STATE: Prepare players and teams
			currentState = GameManager.States.INTERMISSION
			local PlayerDataManager = _G.PlayerDataManager
			for _, player in ipairs(Players:GetPlayers()) do
				if PlayerDataManager then
					PlayerDataManager.ResetPlayerForRound(player, currentMode)
				end
			end

			for i = GameConfig.IntermissionTime, 1, -1 do
				gameStateEvent:FireAllClients(currentState, "Preparing mode: " .. currentMode, i)
				task.wait(1)
			end

			-- IN_GAME STATE: Gameplay active
			currentState = GameManager.States.IN_GAME
			local roundTimeRemaining = GameConfig.RoundTimeLimit
			local winnerFound = false
			local winnerName: string? = nil

			while roundTimeRemaining > 0 and not winnerFound do
				local hasWon, winnerInfo = GameManager.CheckWinCondition()
				if hasWon then
					winnerFound = true
					winnerName = winnerInfo
					break
				end

				gameStateEvent:FireAllClients(currentState, "Mode: " .. currentMode, roundTimeRemaining)
				task.wait(1)
				roundTimeRemaining -= 1
			end

			-- END_GAME STATE: Announce winner and cleanup
			currentState = GameManager.States.END_GAME
			local winText = winnerName and (winnerName .. " Wins!") or "Time Up! Draw!"
			gameWinnerEvent:FireAllClients(winText, currentMode)
			gameStateEvent:FireAllClients(currentState, winText, 10)
			task.wait(10)
		end
	end)
end

-- Initialize Loop
task.defer(function()
	GameManager.StartLoop()
end)

_G.GameManager = GameManager

return GameManager
