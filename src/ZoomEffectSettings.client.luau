local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = {
	Blur = true,
	BlurIntensity = 0.55,
	NearBlurIntensity = 0.3,
	FocusRadius = 3,
	FocusRadiusPerStud = 0.15,
	MaxFocusDistance = 400,
	FocusSmoothness = 12,

	Vignette = true,
	VignetteColor = Color3.fromRGB(0, 0, 0),
	VignetteTransparency = 0.15,

	Smoothness = 10,
}

local player = Players.LocalPlayer
local gui = script.Parent
local vignette = gui:WaitForChild("Vignette")

local remotes = ReplicatedStorage:WaitForChild("CFP", 10)
local syncModule = remotes and remotes:FindFirstChild("SettingsSync")
if syncModule then
	require(syncModule).bind("ZoomEffects", Settings, { "Blur", "Vignette" })
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local blend = 0
local focusDistance = 20
local depthOfField

local function getDepthOfField(camera)
	if depthOfField and depthOfField.Parent == camera then
		return depthOfField
	end
	if depthOfField then
		depthOfField:Destroy()
	end
	depthOfField = Instance.new("DepthOfFieldEffect")
	depthOfField.Name = "CFPZoomBlur"
	depthOfField.Enabled = false
	depthOfField.Parent = camera
	return depthOfField
end

local function damp(current, target, speed, dt)
	return current + (target - current) * (1 - math.exp(-speed * dt))
end

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	local zooming = player:GetAttribute("CFPZoom") == true
	blend = damp(blend, zooming and 1 or 0, Settings.Smoothness, dt)

	vignette.ImageColor3 = Settings.VignetteColor
	if Settings.Vignette then
		vignette.ImageTransparency = 1 - (1 - Settings.VignetteTransparency) * blend
	else
		vignette.ImageTransparency = 1
	end
	vignette.Visible = vignette.ImageTransparency < 0.995

	local effect = getDepthOfField(camera)
	if not Settings.Blur or blend < 0.01 then
		effect.Enabled = false
		return
	end

	rayParams.FilterDescendantsInstances = { player.Character }
	local origin = camera.CFrame.Position
	local hit = workspace:Raycast(origin, camera.CFrame.LookVector * Settings.MaxFocusDistance, rayParams)
	local target = hit and hit.Distance or Settings.MaxFocusDistance
	focusDistance = damp(focusDistance, target, Settings.FocusSmoothness, dt)

	effect.Enabled = true
	effect.FocusDistance = focusDistance
	effect.InFocusRadius = Settings.FocusRadius + focusDistance * Settings.FocusRadiusPerStud
	effect.FarIntensity = Settings.BlurIntensity * blend
	effect.NearIntensity = Settings.NearBlurIntensity * blend
end)
