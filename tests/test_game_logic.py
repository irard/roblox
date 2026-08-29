import unittest
import os

class TestProtectYourEgg(unittest.TestCase):
    def test_project_structure(self):
        self.assertTrue(os.path.exists("default.project.json"), "default.project.json missing")
        self.assertTrue(os.path.exists("src/ReplicatedStorage/Modules/GameConfig.luau"), "GameConfig.luau missing")
        self.assertTrue(os.path.exists("src/ServerScriptService/PlayerDataManager.server.luau"), "PlayerDataManager missing")
        self.assertTrue(os.path.exists("src/ServerScriptService/EggManager.server.luau"), "EggManager missing")
        self.assertTrue(os.path.exists("src/ServerScriptService/GameManager.server.luau"), "GameManager missing")
        self.assertTrue(os.path.exists("src/StarterGui/EggGui.client.luau"), "EggGui missing")
        self.assertTrue(os.path.exists("src/StarterPlayer/StarterPlayerScripts/ClientController.client.luau"), "ClientController missing")

    def test_game_config_rules(self):
        with open("src/ReplicatedStorage/Modules/GameConfig.luau", "r") as f:
            content = f.read()

        # Verify win conditions match requirements
        self.assertIn("TargetEggs = 50", content, "FFA TargetEggs should be 50")
        self.assertIn("TargetEggs = 100", content, "5v5 TargetEggs should be 100")
        self.assertIn("MaxTeamSize = 5", content, "5v5 MaxTeamSize should be 5")
        self.assertIn("StartingEggsPerPlayer = 1", content, "Starting eggs per player should be 1")

    def test_player_data_manager_team_limits(self):
        with open("src/ServerScriptService/PlayerDataManager.server.luau", "r") as f:
            content = f.read()

        # Check team limit enforcement of 5 max
        self.assertIn("GameConfig.Teams.Red.MaxPlayers", content)
        self.assertIn("GameConfig.Teams.Blue.MaxPlayers", content)
        self.assertIn("StartingEggsPerPlayer", content)

    def test_game_manager_win_checks(self):
        with open("src/ServerScriptService/GameManager.server.luau", "r") as f:
            content = f.read()

        # Check win condition logic for FFA and 5v5 via GameConfig references
        self.assertIn("GameConfig.Modes.FFA", content)
        self.assertIn("GameConfig.Modes.TEAM_5V5", content)

    def test_egg_spawner_and_steal_hooks(self):
        with open("src/ServerScriptService/EggManager.server.luau", "r") as f:
            content = f.read()

        # Ensure periodic map egg spawner and player touch steal detection are implemented
        self.assertIn("StartMapEggSpawner", content)
        self.assertIn("StealEgg", content)

if __name__ == "__main__":
    unittest.main()
