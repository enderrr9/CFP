local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = {
	OpenKey = Enum.KeyCode.M,
	OpenGamepadButton = Enum.KeyCode.ButtonSelect,
	ShowGearButton = true,
	SliderColor = Color3.fromRGB(235, 235, 235),
	OnColor = Color3.fromRGB(70, 190, 110),
	OffColor = Color3.fromRGB(75, 75, 75),
	SaveDelay = 1.5,
	OpenTime = 0.15,
}

local player = Players.LocalPlayer
local gui = script.Parent
local panel = gui:WaitForChild("Panel")
local list = panel:WaitForChild("List")
local closeButton = panel:WaitForChild("Close")
local resetButton = panel:WaitForChild("Reset")
local gear = gui:WaitForChild("Gear")

local remotes = ReplicatedStorage:WaitForChild("CFP", 10)
local loadRemote = remotes and remotes:FindFirstChild("LoadSettings")
local saveRemote = remotes and remotes:FindFirstChild("SaveSettings")

local rows = {}
local open = false
local saveToken = 0
local dragging

local function setName(row)
	return "CFPSet_" .. row.target .. "_" .. row.key
end

local function currentValue(row)
	local value = player:GetAttribute(setName(row))
	if value == nil then
		value = player:GetAttribute("CFPDefault_" .. row.target .. "_" .. row.key)
	end
	if value == nil then
		value = row.default
	end
	return value
end

local function formatNumber(value, step)
	if step >= 1 then
		return tostring(math.round(value))
	end
	if step >= 0.1 then
		return string.format("%.1f", value)
	end
	return string.format("%.2f", value)
end

local function tween(object, time, goal)
	TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function refresh(row)
	local value = currentValue(row)
	if row.kind == "Slider" then
		if typeof(value) ~= "number" then
			value = row.min
		end
		local alpha = math.clamp((value - row.min) / (row.max - row.min), 0, 1)
		row.fill.Size = UDim2.fromScale(alpha, 1)
		row.fill.BackgroundColor3 = Settings.SliderColor
		row.knob.Position = UDim2.fromScale(alpha, 0.5)
		row.valueLabel.Text = formatNumber(value, row.step)
	elseif row.kind == "Toggle" then
		local on = value == true
		tween(row.switch, 0.15, { BackgroundColor3 = on and Settings.OnColor or Settings.OffColor })
		tween(row.switchKnob, 0.15, { Position = on and UDim2.new(1, -3, 0.5, 0) or UDim2.new(0, 3, 0.5, 0), AnchorPoint = on and Vector2.new(1, 0.5) or Vector2.new(0, 0.5) })
	elseif row.kind == "Color" then
		local hex = typeof(value) == "Color3" and value:ToHex() or ""
		for _, swatch in row.swatches do
			local stroke = swatch:FindFirstChild("Selected")
			if stroke then
				stroke.Enabled = swatch.BackgroundColor3:ToHex() == hex
			end
		end
	end
end

local function refreshAll()
	for _, row in rows do
		refresh(row)
	end
end

local function save()
	if not saveRemote then
		return
	end
	local data = {}
	for _, row in rows do
		local value = player:GetAttribute(setName(row))
		if value ~= nil then
			if typeof(value) == "Color3" then
				value = "#" .. value:ToHex()
			end
			data[row.target .. "_" .. row.key] = value
		end
	end
	saveRemote:FireServer(data)
end

local function queueSave()
	saveToken += 1
	local token = saveToken
	task.delay(Settings.SaveDelay, function()
		if token == saveToken then
			save()
		end
	end)
end

local function setValue(row, value)
	player:SetAttribute(setName(row), value)
	refresh(row)
	queueSave()
end

local function dragTo(row, x)
	local track = row.track
	local width = math.max(track.AbsoluteSize.X, 1)
	local alpha = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
	local value = row.min + (row.max - row.min) * alpha
	value = math.round(value / row.step) * row.step
	value = math.clamp(value, row.min, row.max)
	value = tonumber(string.format("%.4f", value))
	if value ~= currentValue(row) then
		setValue(row, value)
	end
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

for _, frame in list:GetChildren() do
	local kind = frame:GetAttribute("RowType")
	if kind then
		local row = {
			kind = kind,
			target = frame:GetAttribute("Target"),
			key = frame:GetAttribute("Key"),
			default = frame:GetAttribute("Default"),
		}
		if kind == "Slider" then
			row.min = frame:GetAttribute("Min")
			row.max = frame:GetAttribute("Max")
			row.step = frame:GetAttribute("Step")
			row.valueLabel = frame:WaitForChild("Value")
			row.track = frame:WaitForChild("Track")
			row.fill = row.track:WaitForChild("Fill")
			row.knob = row.track:WaitForChild("Knob")
			frame:WaitForChild("Hitbox").InputBegan:Connect(function(input)
				if isPress(input) then
					dragging = row
					dragTo(row, input.Position.X)
				end
			end)
		elseif kind == "Toggle" then
			row.switch = frame:WaitForChild("Switch")
			row.switchKnob = row.switch:WaitForChild("Knob")
			row.switch.Activated:Connect(function()
				setValue(row, not (currentValue(row) == true))
			end)
		elseif kind == "Color" then
			row.swatches = {}
			for _, swatch in frame:WaitForChild("Swatches"):GetChildren() do
				if swatch:IsA("GuiButton") then
					table.insert(row.swatches, swatch)
					swatch.Activated:Connect(function()
						setValue(row, swatch.BackgroundColor3)
					end)
				end
			end
		end
		table.insert(rows, row)
	end
end

UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		dragTo(dragging, input.Position.X)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if isPress(input) then
		dragging = nil
	end
end)

local function setOpen(value)
	open = value
	player:SetAttribute("CFPMenuOpen", value)
	dragging = nil
	if value then
		refreshAll()
		panel.Visible = true
		panel.GroupTransparency = 1
		tween(panel, Settings.OpenTime, { GroupTransparency = 0 })
	else
		tween(panel, Settings.OpenTime, { GroupTransparency = 1 })
		task.delay(Settings.OpenTime, function()
			if not open then
				panel.Visible = false
			end
		end)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Settings.OpenKey or input.KeyCode == Settings.OpenGamepadButton then
		setOpen(not open)
	end
end)

closeButton.Activated:Connect(function()
	setOpen(false)
end)

gear.Visible = Settings.ShowGearButton
gear.Activated:Connect(function()
	setOpen(not open)
end)

resetButton.Activated:Connect(function()
	for _, row in rows do
		player:SetAttribute(setName(row), nil)
	end
	refreshAll()
	queueSave()
end)

player.AttributeChanged:Connect(function(name)
	if string.sub(name, 1, 11) == "CFPDefault_" then
		refreshAll()
	end
end)

panel.Visible = false
player:SetAttribute("CFPMenuOpen", false)
refreshAll()

task.spawn(function()
	if not loadRemote then
		return
	end
	local ok, data = pcall(function()
		return loadRemote:InvokeServer()
	end)
	if not (ok and typeof(data) == "table") then
		return
	end
	for _, row in rows do
		local value = data[row.target .. "_" .. row.key]
		if typeof(value) == "string" and string.match(value, "^#%x%x%x%x%x%x$") then
			local okColor, color = pcall(Color3.fromHex, string.sub(value, 2))
			value = okColor and color or nil
		end
		if value ~= nil then
			player:SetAttribute(setName(row), value)
		end
	end
	refreshAll()
end)
