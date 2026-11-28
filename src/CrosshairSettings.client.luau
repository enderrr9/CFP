local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = {
	Enabled = true,
	Scale = 1,
	Offset = Vector2.new(0, 0),
	Rotation = 0,

	Color = Color3.fromRGB(255, 255, 255),
	Transparency = 0.05,

	ShowLines = true,
	ShowTop = true,
	ShowBottom = true,
	ShowLeft = true,
	ShowRight = true,
	Length = 4,
	Thickness = 2,
	Gap = 3,
	RoundedLines = true,

	ShowDot = true,
	DotSize = 2,
	DotColor = Color3.fromRGB(255, 255, 255),
	DotMatchesColor = true,
	DotTransparency = 0.05,
	RoundDot = true,

	Outline = true,
	OutlineColor = Color3.fromRGB(0, 0, 0),
	OutlineThickness = 1,
	OutlineTransparency = 0.45,

	DynamicSpread = true,
	SpreadWhenMoving = 3,
	SpreadInAir = 5,
	SpreadSmoothness = 12,

	FadeInFreeLook = true,
	FreeLookTransparency = 0.9,
	HideInMenu = true,
	FadeSmoothness = 10,
}

local player = Players.LocalPlayer
local gui = script.Parent
local holder = gui:WaitForChild("Holder")
local dot = holder:WaitForChild("Dot")
local lines = {
	{ frame = holder:WaitForChild("Top"), angle = 0, show = "ShowTop" },
	{ frame = holder:WaitForChild("Right"), angle = 90, show = "ShowRight" },
	{ frame = holder:WaitForChild("Bottom"), angle = 180, show = "ShowBottom" },
	{ frame = holder:WaitForChild("Left"), angle = 270, show = "ShowLeft" },
}

local spread = 0
local fade = 0

local function damp(current, target, speed, dt)
	return current + (target - current) * (1 - math.exp(-speed * dt))
end

local function style(frame, color, roundness)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	local stroke = frame:FindFirstChild("Outline")
	if stroke then
		stroke.Enabled = Settings.Outline
		stroke.Color = Settings.OutlineColor
		stroke.Thickness = Settings.OutlineThickness * Settings.Scale
	end
	local corner = frame:FindFirstChild("Corner")
	if corner then
		corner.CornerRadius = UDim.new(roundness, 0)
	end
end

local function applyStyle()
	for _, line in lines do
		style(line.frame, Settings.Color, Settings.RoundedLines and 0.5 or 0)
	end
	style(dot, Settings.DotMatchesColor and Settings.Color or Settings.DotColor, Settings.RoundDot and 0.5 or 0)
	holder.Position = UDim2.new(0.5, Settings.Offset.X, 0.5, Settings.Offset.Y)
	gui.Enabled = Settings.Enabled
end

local remotes = ReplicatedStorage:WaitForChild("CFP", 10)
local syncModule = remotes and remotes:FindFirstChild("SettingsSync")
if syncModule then
	require(syncModule).bind("Crosshair", Settings, {
		"Enabled",
		"Scale",
		"Gap",
		"Color",
		"ShowDot",
		"DynamicSpread",
		"Outline",
	}, applyStyle)
else
	applyStyle()
end

local function getSpreadTarget()
	if not Settings.DynamicSpread then
		return 0
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root) then
		return 0
	end
	if humanoid.FloorMaterial == Enum.Material.Air then
		return Settings.SpreadInAir
	end
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	return math.clamp(speed / 16, 0, 1.5) * Settings.SpreadWhenMoving
end

RunService.RenderStepped:Connect(function(dt)
	if not gui.Enabled then
		return
	end
	spread = damp(spread, getSpreadTarget(), Settings.SpreadSmoothness, dt)
	local fading = Settings.FadeInFreeLook and player:GetAttribute("CFPFreeLook") == true
	local hidden = Settings.HideInMenu and player:GetAttribute("CFPMenuOpen") == true
	local fadeTarget = 0
	if hidden then
		fadeTarget = 1.2
	elseif fading then
		fadeTarget = 1
	end
	fade = damp(fade, fadeTarget, Settings.FadeSmoothness, dt)
	local amount = math.min(fade, 1)
	local hiddenAmount = math.clamp(fade - 1, 0, 0.2) * 5

	local scale = Settings.Scale
	local length = Settings.Length * scale
	local thickness = Settings.Thickness * scale
	local distance = (Settings.Gap + spread) * scale + length / 2
	local fadedTransparency = Settings.FreeLookTransparency + (1 - Settings.FreeLookTransparency) * hiddenAmount
	local lineTransparency = Settings.Transparency + (fadedTransparency - Settings.Transparency) * amount
	local outlineTransparency = Settings.OutlineTransparency + (1 - Settings.OutlineTransparency) * amount

	for _, line in lines do
		local frame = line.frame
		frame.Visible = Settings.ShowLines and Settings[line.show]
		local angle = math.rad(line.angle + Settings.Rotation)
		frame.Size = UDim2.fromOffset(thickness, length)
		frame.Position = UDim2.fromOffset(math.sin(angle) * distance, -math.cos(angle) * distance)
		frame.Rotation = line.angle + Settings.Rotation
		frame.BackgroundTransparency = lineTransparency
		local stroke = frame:FindFirstChild("Outline")
		if stroke then
			stroke.Transparency = outlineTransparency
		end
	end

	dot.Visible = Settings.ShowDot
	dot.Size = UDim2.fromOffset(Settings.DotSize * scale, Settings.DotSize * scale)
	dot.Rotation = Settings.Rotation
	dot.BackgroundTransparency = Settings.DotTransparency + (fadedTransparency - Settings.DotTransparency) * amount
	local dotStroke = dot:FindFirstChild("Outline")
	if dotStroke then
		dotStroke.Transparency = outlineTransparency
	end
end)
