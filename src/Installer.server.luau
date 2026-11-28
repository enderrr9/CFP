local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")

local package = script.Parent
local shared = package:WaitForChild("Shared")
local client = package:WaitForChild("Client")
local interface = package:WaitForChild("Interface")

if ReplicatedStorage:FindFirstChild("CFP") then
	warn("CFP: ReplicatedStorage already has a CFP folder, using that one")
	shared:Destroy()
else
	shared.Name = "CFP"
	shared.Parent = ReplicatedStorage
end

local starterScripts = StarterPlayer:WaitForChild("StarterPlayerScripts")

local function giveToPlayer(player)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		for _, gui in StarterGui:GetChildren() do
			if gui:GetAttribute("CFPPart") and not playerGui:FindFirstChild(gui.Name) then
				gui:Clone().Parent = playerGui
			end
		end
	end
	local playerScripts = player:FindFirstChild("PlayerScripts")
	if playerScripts then
		for _, item in starterScripts:GetChildren() do
			if item:GetAttribute("CFPPart") and not playerScripts:FindFirstChild(item.Name) then
				item:Clone().Parent = playerScripts
			end
		end
	end
end

for _, gui in interface:GetChildren() do
	if StarterGui:FindFirstChild(gui.Name) then
		warn("CFP: StarterGui already has " .. gui.Name .. ", skipping it")
		gui:Destroy()
	else
		gui:SetAttribute("CFPPart", true)
		gui.Parent = StarterGui
	end
end

for _, item in client:GetChildren() do
	if starterScripts:FindFirstChild(item.Name) then
		warn("CFP: StarterPlayerScripts already has " .. item.Name .. ", skipping it")
		item:Destroy()
	else
		item:SetAttribute("CFPPart", true)
		item.Parent = starterScripts
	end
end

for _, player in Players:GetPlayers() do
	task.spawn(giveToPlayer, player)
end
