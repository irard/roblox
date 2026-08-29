--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local RemoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local gameStateEvent = RemoteEvents:WaitForChild("GameStateChanged") :: RemoteEvent
local voteModeEvent = RemoteEvents:WaitForChild("VoteMode") :: RemoteEvent
local gameWinnerEvent = RemoteEvents:WaitForChild("GameWinner") :: RemoteEvent

-- Build ScreenGui programmatically for high compatibility
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ProtectYourEggGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Top Status Bar (Timer & State Info)
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(0.4, 0, 0.08, 0)
topBar.Position = UDim2.new(0.3, 0, 0.02, 0)
topBar.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
topBar.BorderSizePixel = 0
topBar.Parent = screenGui

local topBarCorner = Instance.new("UICorner")
topBarCorner.CornerRadius = UDim.new(0, 8)
topBarCorner.Parent = topBar

local statusText = Instance.new("TextLabel")
statusText.Name = "StatusText"
statusText.Size = UDim2.new(1, 0, 1, 0)
statusText.BackgroundTransparency = 1
statusText.TextColor3 = Color3.fromRGB(255, 255, 255)
statusText.TextSize = 20
statusText.Font = Enum.Font.GothamBold
statusText.Text = "Protect Your Egg - Waiting for game..."
statusText.Parent = topBar

-- HUD Card (Egg counter)
local eggHud = Instance.new("Frame")
eggHud.Name = "EggHud"
eggHud.Size = UDim2.new(0.2, 0, 0.12, 0)
eggHud.Position = UDim2.new(0.02, 0, 0.85, 0)
eggHud.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
eggHud.BorderSizePixel = 0
eggHud.Parent = screenGui

local eggHudCorner = Instance.new("UICorner")
eggHudCorner.CornerRadius = UDim.new(0, 10)
eggHudCorner.Parent = eggHud

local eggTitle = Instance.new("TextLabel")
eggTitle.Name = "EggTitle"
eggTitle.Size = UDim2.new(1, 0, 0.4, 0)
eggTitle.BackgroundTransparency = 1
eggTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
eggTitle.TextSize = 16
eggTitle.Font = Enum.Font.GothamBold
eggTitle.Text = "🥚 YOUR EGGS"
eggTitle.Parent = eggHud

local eggCounterLabel = Instance.new("TextLabel")
eggCounterLabel.Name = "EggCounterLabel"
eggCounterLabel.Size = UDim2.new(1, 0, 0.6, 0)
eggCounterLabel.Position = UDim2.new(0, 0, 0.4, 0)
eggCounterLabel.BackgroundTransparency = 1
eggCounterLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
eggCounterLabel.TextSize = 24
eggCounterLabel.Font = Enum.Font.GothamBlack
eggCounterLabel.Text = "1 Egg"
eggCounterLabel.Parent = eggHud

-- Voting Frame
local votingFrame = Instance.new("Frame")
votingFrame.Name = "VotingFrame"
votingFrame.Size = UDim2.new(0.5, 0, 0.35, 0)
votingFrame.Position = UDim2.new(0.25, 0, 0.3, 0)
votingFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
votingFrame.Visible = false
votingFrame.Parent = screenGui

local votingCorner = Instance.new("UICorner")
votingCorner.CornerRadius = UDim.new(0, 12)
votingCorner.Parent = votingFrame

local votingTitle = Instance.new("TextLabel")
votingTitle.Size = UDim2.new(1, 0, 0.25, 0)
votingTitle.BackgroundTransparency = 1
votingTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
votingTitle.TextSize = 22
votingTitle.Font = Enum.Font.GothamBold
votingTitle.Text = "VOTE GAME MODE"
votingTitle.Parent = votingFrame

local btnFFA = Instance.new("TextButton")
btnFFA.Name = "BtnFFA"
btnFFA.Size = UDim2.new(0.42, 0, 0.5, 0)
btnFFA.Position = UDim2.new(0.05, 0, 0.35, 0)
btnFFA.BackgroundColor3 = Color3.fromRGB(220, 120, 40)
btnFFA.TextColor3 = Color3.fromRGB(255, 255, 255)
btnFFA.Font = Enum.Font.GothamBold
btnFFA.TextSize = 18
btnFFA.Text = "Free For All\n(Target: 50 Eggs)"
btnFFA.Parent = votingFrame

local btnFFACorner = Instance.new("UICorner")
btnFFACorner.CornerRadius = UDim.new(0, 8)
btnFFACorner.Parent = btnFFA

local btn5v5 = Instance.new("TextButton")
btn5v5.Name = "Btn5v5"
btn5v5.Size = UDim2.new(0.42, 0, 0.5, 0)
btn5v5.Position = UDim2.new(0.53, 0, 0.35, 0)
btn5v5.BackgroundColor3 = Color3.fromRGB(40, 120, 220)
btn5v5.TextColor3 = Color3.fromRGB(255, 255, 255)
btn5v5.Font = Enum.Font.GothamBold
btn5v5.TextSize = 18
btn5v5.Text = "Team Battle (5v5)\n(Target: 100 Eggs)"
btn5v5.Parent = votingFrame

local btn5v5Corner = Instance.new("UICorner")
btn5v5Corner.CornerRadius = UDim.new(0, 8)
btn5v5Corner.Parent = btn5v5

-- Button Click Handlers
btnFFA.MouseButton1Click:Connect(function()
	voteModeEvent:FireServer(GameConfig.Modes.FFA)
	votingFrame.Visible = false
end)

btn5v5.MouseButton1Click:Connect(function()
	voteModeEvent:FireServer(GameConfig.Modes.TEAM_5V5)
	votingFrame.Visible = false
end)

-- Victory Announcement Frame
local winnerFrame = Instance.new("Frame")
winnerFrame.Name = "WinnerFrame"
winnerFrame.Size = UDim2.new(0.6, 0, 0.25, 0)
winnerFrame.Position = UDim2.new(0.2, 0, 0.35, 0)
winnerFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
winnerFrame.Visible = false
winnerFrame.Parent = screenGui

local winnerCorner = Instance.new("UICorner")
winnerCorner.CornerRadius = UDim.new(0, 12)
winnerCorner.Parent = winnerFrame

local winnerText = Instance.new("TextLabel")
winnerText.Size = UDim2.new(1, 0, 1, 0)
winnerText.BackgroundTransparency = 1
winnerText.TextColor3 = Color3.fromRGB(255, 215, 0)
winnerText.TextSize = 32
winnerText.Font = Enum.Font.GothamBlack
winnerText.Text = "WINNER!"
winnerText.Parent = winnerFrame

-- Listen to Game State updates
gameStateEvent.OnClientEvent:Connect(function(state: string, message: string, timer: number)
	statusText.Text = message .. (timer > 0 and (" (" .. tostring(timer) .. "s)") or "")

	if state == "Voting" then
		votingFrame.Visible = true
		winnerFrame.Visible = false
	else
		votingFrame.Visible = false
	end

	if state ~= "EndGame" then
		winnerFrame.Visible = false
	end
end)

-- Listen to leaderstats updates to update Egg HUD counter
local function setupLeaderstats()
	local leaderstats = player:WaitForChild("leaderstats", 10)
	if leaderstats then
		local eggsStat = leaderstats:WaitForChild("Eggs", 5) :: IntValue
		local teamStat = leaderstats:WaitForChild("Team", 5) :: StringValue

		if eggsStat then
			eggsStat.Changed:Connect(function(newVal)
				eggCounterLabel.Text = tostring(newVal) .. " Eggs"
			end)
			eggCounterLabel.Text = tostring(eggsStat.Value) .. " Eggs"
		end

		if teamStat then
			teamStat.Changed:Connect(function(newTeam)
				if newTeam == "FFA" or newTeam == "None" then
					eggTitle.Text = "🥚 YOUR EGGS"
				else
					eggTitle.Text = "🥚 YOUR EGGS (" .. newTeam .. " Team)"
				end
			end)
		end
	end
end

task.spawn(setupLeaderstats)

gameWinnerEvent.OnClientEvent:Connect(function(winMessage: string, mode: string)
	winnerText.Text = winMessage
	winnerFrame.Visible = true
end)
