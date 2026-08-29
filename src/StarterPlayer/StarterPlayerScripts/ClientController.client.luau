--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local RemoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local eggStolenEvent = RemoteEvents:WaitForChild("EggStolen") :: RemoteEvent
local eggPickedUpEvent = RemoteEvents:WaitForChild("EggPickedUp") :: RemoteEvent

-- Display banner notifications when eggs are stolen or picked up
local function showNotification(text: string, textColor: Color3)
	local screenGui = playerGui:FindFirstChild("ProtectYourEggGui") :: ScreenGui
	if not screenGui then return end

	local notifLabel = Instance.new("TextLabel")
	notifLabel.Name = "NotifLabel"
	notifLabel.Size = UDim2.new(0.4, 0, 0.05, 0)
	notifLabel.Position = UDim2.new(0.3, 0, 0.2, 0)
	notifLabel.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	notifLabel.BackgroundTransparency = 0.3
	notifLabel.TextColor3 = textColor
	notifLabel.TextSize = 18
	notifLabel.Font = Enum.Font.GothamBold
	notifLabel.Text = text
	notifLabel.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = notifLabel

	-- Tween fade out
	local tweenInfo = TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(notifLabel, tweenInfo, {
		Position = UDim2.new(0.3, 0, 0.15, 0),
		TextTransparency = 1,
		BackgroundTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		notifLabel:Destroy()
	end)
end

-- Egg theft client notification
eggStolenEvent.OnClientEvent:Connect(function(attackerName: string, targetName: string, amount: number)
	if attackerName == localPlayer.Name then
		showNotification("🥚 Stole " .. tostring(amount) .. " Egg from " .. targetName .. "!", Color3.fromRGB(80, 230, 80))
	elseif targetName == localPlayer.Name then
		showNotification("⚠️ " .. attackerName .. " stole " .. tostring(amount) .. " Egg from you!", Color3.fromRGB(230, 80, 80))
	end
end)

-- Egg pickup client notification
eggPickedUpEvent.OnClientEvent:Connect(function(pickerName: string, amount: number)
	if pickerName == localPlayer.Name then
		showNotification("✨ Picked up " .. tostring(amount) .. " Egg!", Color3.fromRGB(255, 215, 0))
	end
end)
