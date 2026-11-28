local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Settings = {
	Enabled = true,
	Position = UDim2.new(0, 24, 1, -24),
	AnchorPoint = Vector2.new(0, 1),
	Size = 44,
	Spacing = 8,
	IconScale = 0.66,

	IconColor = Color3.fromRGB(232, 230, 225),
	IconTransparency = 0,
	BackgroundColor = Color3.fromRGB(13, 13, 12),
	BackgroundTransparency = 0.3,
	OutlineColor = Color3.fromRGB(255, 176, 46),
	OutlineTransparency = 1,
	OutlineThickness = 1,
	Roundness = 3,

	ShowInactive = false,
	InactiveTransparency = 0.8,
	FadeSmoothness = 14,
	PopScale = 0.75,

	ShowFreeLook = true,
	ShowSprint = true,
	ShowCrouch = true,
	ShowPeekLeft = true,
	ShowPeekRight = true,
	ShowZoom = true,
}

local player = Players.LocalPlayer
local gui = script.Parent
local holder = gui:WaitForChild("Holder")

local indicators = {
	{ name = "FreeLook", show = "ShowFreeLook", active = function() return player:GetAttribute("CFPFreeLook") == true end },
	{ name = "Sprint", show = "ShowSprint", active = function() return player:GetAttribute("CFPSprint") == true end },
	{ name = "Crouch", show = "ShowCrouch", active = function() return player:GetAttribute("CFPCrouch") == true end },
	{ name = "PeekLeft", show = "ShowPeekLeft", active = function() return player:GetAttribute("CFPPeek") == -1 end },
	{ name = "PeekRight", show = "ShowPeekRight", active = function() return player:GetAttribute("CFPPeek") == 1 end },
	{ name = "Zoom", show = "ShowZoom", active = function() return player:GetAttribute("CFPZoom") == true end },
}

local function damp(current, target, speed, dt)
	return current + (target - current) * (1 - math.exp(-speed * dt))
end

local remotes = game:GetService("ReplicatedStorage"):WaitForChild("CFP", 10)
local syncModule = remotes and remotes:FindFirstChild("SettingsSync")
if syncModule then
	require(syncModule).bind("Indicators", Settings, { "Enabled" }, function()
		gui.Enabled = Settings.Enabled
	end)
end

gui.Enabled = Settings.Enabled
holder.Position = Settings.Position
holder.AnchorPoint = Settings.AnchorPoint
local layout = holder:FindFirstChildOfClass("UIListLayout")
if layout then
	layout.Padding = UDim.new(0, Settings.Spacing)
end

for order, indicator in indicators do
	local frame = holder:WaitForChild(indicator.name)
	indicator.frame = frame
	indicator.icon = frame:WaitForChild("Icon")
	indicator.stroke = frame:FindFirstChild("Outline")
	indicator.scale = frame:FindFirstChild("Scale")
	indicator.blend = 0
	frame.LayoutOrder = order
	frame.Size = UDim2.fromOffset(Settings.Size, Settings.Size)
	frame.BackgroundColor3 = Settings.BackgroundColor
	indicator.icon.Size = UDim2.fromScale(Settings.IconScale, Settings.IconScale)
	indicator.icon.ImageColor3 = Settings.IconColor
	local corner = frame:FindFirstChild("Corner")
	if corner then
		corner.CornerRadius = UDim.new(0, Settings.Roundness)
	end
	if indicator.stroke then
		indicator.stroke.Color = Settings.OutlineColor
		indicator.stroke.Thickness = Settings.OutlineThickness
	end
end

RunService.RenderStepped:Connect(function(dt)
	for _, indicator in indicators do
		local allowed = Settings[indicator.show]
		local on = allowed and indicator.active()
		indicator.blend = damp(indicator.blend, on and 1 or 0, Settings.FadeSmoothness, dt)
		local blend = indicator.blend
		local frame = indicator.frame
		local visibleAmount = blend
		if Settings.ShowInactive and allowed then
			visibleAmount = (1 - Settings.InactiveTransparency) + Settings.InactiveTransparency * blend
		end
		frame.Visible = allowed and (Settings.ShowInactive or blend > 0.01)
		local fade = 1 - visibleAmount
		frame.BackgroundTransparency = Settings.BackgroundTransparency + (1 - Settings.BackgroundTransparency) * fade
		indicator.icon.ImageTransparency = Settings.IconTransparency + (1 - Settings.IconTransparency) * fade
		if indicator.stroke then
			indicator.stroke.Transparency = Settings.OutlineTransparency + (1 - Settings.OutlineTransparency) * fade
		end
		if indicator.scale then
			indicator.scale.Scale = Settings.PopScale + (1 - Settings.PopScale) * blend
		end
	end
end)
