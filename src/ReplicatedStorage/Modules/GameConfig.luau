--!strict
local GameConfig = {}

-- Game Modes
GameConfig.Modes = {
	FFA = "FreeForAll",
	TEAM_5V5 = "TeamBattle5v5",
}

-- Win Conditions & Settings
GameConfig.WinConditions = {
	[GameConfig.Modes.FFA] = {
		TargetEggs = 50,
		MaxTeamSize = 1,
		Description = "Free For All - First player to reach 50 eggs wins!",
	},
	[GameConfig.Modes.TEAM_5V5] = {
		TargetEggs = 100,
		MaxTeamSize = 5,
		Description = "Team Battle (5v5) - First team to collect 100 eggs wins!",
	},
}

-- Player Setup
GameConfig.StartingEggsPerPlayer = 1

-- Timing Settings
GameConfig.IntermissionTime = 15
GameConfig.VotingTime = 15
GameConfig.RoundTimeLimit = 600

-- Gameplay Mechanics
GameConfig.EggRespawnTime = 5
GameConfig.EggStealCooldown = 1.5

-- Teams (Max 5 players each)
GameConfig.Teams = {
	Red = {
		Name = "Red Team",
		Color = Color3.fromRGB(230, 50, 50),
		MaxPlayers = 5,
	},
	Blue = {
		Name = "Blue Team",
		Color = Color3.fromRGB(50, 120, 230),
		MaxPlayers = 5,
	},
}

return GameConfig
