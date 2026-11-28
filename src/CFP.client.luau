local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = {
	FieldOfView = 80,
	MouseSensitivity = 0.3,
	GamepadSensitivity = 240,
	TouchSensitivity = 0.4,
	LookSmoothness = 12,
	MaxPitch = 82,

	FreeLookKey = Enum.KeyCode.LeftAlt,
	FreeLookGamepadButton = Enum.KeyCode.ButtonR3,
	FreeLookToggle = false,
	FreeLookYawLimit = 135,
	FreeLookReturn = true,

	BodyTurnSpeed = 9,
	IdleLookRange = 70,
	ShowBody = true,
	HideHead = true,
	HideAccessories = true,
	KeepShadows = false,

	OffsetForward = 0.7,
	OffsetUp = 0,
	OffsetRight = 0,
	EyeHeightSmoothness = 16,
	FollowHead = true,
	HeadFollowSmoothness = 20,

	ControlWalkSpeed = true,
	WalkSpeed = 16,
	SpeedSmoothness = 8,

	SprintEnabled = true,
	SprintKey = Enum.KeyCode.LeftShift,
	SprintGamepadButton = Enum.KeyCode.ButtonL3,
	SprintToggle = false,
	SprintOnlyForward = true,
	SprintSpeed = 24,
	SprintFieldOfView = 8,

	CrouchEnabled = true,
	CrouchKey = Enum.KeyCode.C,
	CrouchAltKey = Enum.KeyCode.LeftControl,
	CrouchGamepadButton = Enum.KeyCode.ButtonB,
	CrouchToggle = false,
	CrouchSpeed = 8,
	CrouchCameraDrop = 1.4,
	CrouchSmoothness = 10,
	CrouchAnimationId = "",

	PeekEnabled = true,
	PeekLeftKey = Enum.KeyCode.Q,
	PeekRightKey = Enum.KeyCode.E,
	PeekLeftGamepadButton = Enum.KeyCode.DPadLeft,
	PeekRightGamepadButton = Enum.KeyCode.DPadRight,
	PeekToggle = false,
	PeekDistance = 1.1,
	PeekRoll = 12,
	PeekSmoothness = 9,

	ZoomEnabled = true,
	ZoomMouseButton = Enum.UserInputType.MouseButton2,
	ZoomGamepadButton = Enum.KeyCode.ButtonL2,
	ZoomToggle = false,
	ZoomFieldOfView = 45,
	ZoomSmoothness = 10,
	ZoomSlowsLook = true,

	WallPushback = true,
	WallClearance = 0.5,
	WallPushMax = 1,
	WallPushSmoothness = 16,

	LeanBody = true,
	LeanAngle = 14,
	LeanSmoothness = 9,

	ShakeFrequency = 16,
	ShakeAngle = 3,
	ShakeOffset = 0.12,
	LandingShake = 0.35,

	HeadTurn = true,
	HeadTurnMaxYaw = 70,
	HeadTurnMaxPitch = 60,
	HeadTurnSmoothness = 10,
	HeadSendRate = 15,

	BobScale = 1,
	SwayScale = 1,
	BobFrequency = 0.4,
	BobAmountY = 0.14,
	BobAmountX = 0.09,
	BobRoll = 0.5,
	StrafeTilt = 2.5,
	TurnSway = 1.2,
	TurnSwayMax = 3,
	RollSmoothness = 6,
	BreathingAmount = 0.2,
	BreathingSpeed = 1.4,
	LandingDip = 0.7,
	LandingStiffness = 140,
	LandingDamping = 15,
}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("CFP", 10)
local headRemote = remotes and remotes:FindFirstChild("Head")

local syncModule = remotes and remotes:FindFirstChild("SettingsSync")
if syncModule then
	require(syncModule).bind("CFP", Settings, {
		"MouseSensitivity",
		"LookSmoothness",
		"FieldOfView",
		"ZoomFieldOfView",
		"BobScale",
		"SwayScale",
		"KeepShadows",
		"WallPushback",
	})
end

local controls
task.spawn(function()
	local playerModule = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)
	if not playerModule then
		return
	end
	local ok, module = pcall(require, playerModule)
	if ok and module then
		controls = module:GetControls()
	end
end)

local actions = {
	FreeLook = { Settings.FreeLookToggle, { Settings.FreeLookKey, Settings.FreeLookGamepadButton } },
	Sprint = { Settings.SprintToggle, { Settings.SprintKey, Settings.SprintGamepadButton } },
	Crouch = { Settings.CrouchToggle, { Settings.CrouchKey, Settings.CrouchAltKey, Settings.CrouchGamepadButton } },
	PeekLeft = { Settings.PeekToggle, { Settings.PeekLeftKey, Settings.PeekLeftGamepadButton } },
	PeekRight = { Settings.PeekToggle, { Settings.PeekRightKey, Settings.PeekRightGamepadButton } },
	Zoom = { Settings.ZoomToggle, { Settings.ZoomMouseButton, Settings.ZoomGamepadButton } },
}
local active = {}

local moveKeys = {
	{ Enum.KeyCode.W, Vector3.new(0, 0, -1) },
	{ Enum.KeyCode.Up, Vector3.new(0, 0, -1) },
	{ Enum.KeyCode.S, Vector3.new(0, 0, 1) },
	{ Enum.KeyCode.Down, Vector3.new(0, 0, 1) },
	{ Enum.KeyCode.A, Vector3.new(-1, 0, 0) },
	{ Enum.KeyCode.D, Vector3.new(1, 0, 0) },
}
local heldKeys = {}
local moveStick = Vector2.zero
local gamepadLook = Vector2.zero
local touchDelta = Vector2.zero

local targetYaw, targetPitch = 0, 0
local camYaw, camPitch = 0, 0
local lastCamYaw = 0
local bodyYaw = 0
local returning = false

local character, humanoid, root, head, align, neck, crouchTrack
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local eyeHeight = 1.5
local smoothEyeY
local smoothHeadOffset
local bobPhase, bobBlend = 0, 0
local roll = 0
local landOffset, landVelocity = 0, 0
local fallSpeed = 0
local sprintFov = Settings.FieldOfView
local zoomBlend, crouchBlend, peekBlend = 0, 0, 0
local crouching = false
local currentSpeed = Settings.WalkSpeed
local headYaw, headPitch = 0, 0
local sentYaw, sentPitch = 0, 0
local sentLean = 0
local sendTimer = 0
local wallPush = 0
local clock = 0
local shakes = {}
local parts = {}
local connections = {}
local refreshQueued = false
local neckBase = setmetatable({}, { __mode = "k" })
local otherHeads = setmetatable({}, { __mode = "k" })

local lockedStates = {
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Ragdoll] = true,
	[Enum.HumanoidStateType.FallingDown] = true,
	[Enum.HumanoidStateType.Physics] = true,
	[Enum.HumanoidStateType.PlatformStanding] = true,
	[Enum.HumanoidStateType.Dead] = true,
}

local function wrap(angle)
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

local function damp(current, target, speed, dt)
	return current + (target - current) * (1 - math.exp(-speed * dt))
end

local function yawOf(cf)
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function shake(strength, duration)
	strength = tonumber(strength) or 1
	duration = tonumber(duration) or 0.4
	if strength <= 0 or duration <= 0 then
		return
	end
	table.insert(shakes, { strength = strength, duration = duration, time = 0 })
end

if remotes then
	local shakeEvent = remotes:FindFirstChild("Shake")
	if shakeEvent then
		shakeEvent.Event:Connect(shake)
	end
	local shakeRemote = remotes:FindFirstChild("ShakeRemote")
	if shakeRemote then
		shakeRemote.OnClientEvent:Connect(shake)
	end
end

local function findJoint(model, names)
	for _, name in names do
		for _, object in model:GetDescendants() do
			if object.Name == name and (object:IsA("Motor6D") or object:IsA("AnimationConstraint")) then
				return object
			end
		end
	end
	return nil
end

local function findNeck(model)
	return findJoint(model, { "Neck" })
end

local function findWaist(model)
	return findJoint(model, { "Waist", "RootJoint" })
end

local function neckReady(joint)
	if not (joint and joint.Parent) then
		return false
	end
	if joint:IsA("Motor6D") then
		return joint.Part0 ~= nil and joint.Part1 ~= nil
	end
	return joint.Attachment0 ~= nil and joint.Attachment1 ~= nil and joint.Enabled
end

local function turnJoint(joint, rotation)
	local isMotor = joint:IsA("Motor6D")
	local base = neckBase[joint]
	if not base then
		base = isMotor and joint.C0 or joint.Attachment0.CFrame
		neckBase[joint] = base
	end
	local turned = CFrame.new(base.Position) * rotation * base.Rotation
	if isMotor then
		joint.C0 = turned
	else
		joint.Attachment0.CFrame = turned
	end
end

local function applyNeck(joint, yaw, pitch)
	turnJoint(joint, CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0))
end

local function applyLean(joint, lean)
	turnJoint(joint, CFrame.Angles(0, 0, -lean * math.rad(Settings.LeanAngle)))
end

local function shouldHide(object)
	if not Settings.ShowBody then
		return true
	end
	if Settings.HideAccessories and object:FindFirstAncestorWhichIsA("Accoutrement") then
		return true
	end
	if Settings.HideHead and head and (object == head or object:IsDescendantOf(head)) then
		return true
	end
	return false
end

local function refreshParts()
	table.clear(parts)
	if not character then
		return
	end
	for _, object in character:GetDescendants() do
		if object:IsA("BasePart") or object:IsA("Decal") then
			table.insert(parts, { object, shouldHide(object) })
		end
	end
end

local function queueRefresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	task.delay(0.1, function()
		refreshQueued = false
		refreshParts()
	end)
end

local function partInView(part, camCFrame, tanX, tanY)
	local cf = part.CFrame
	local half = part.Size * 0.5 + Vector3.new(0.05, 0.05, 0.05)
	local inside = cf:PointToObjectSpace(camCFrame.Position)
	local margin = 0.35
	if math.abs(inside.X) <= half.X + margin and math.abs(inside.Y) <= half.Y + margin and math.abs(inside.Z) <= half.Z + margin then
		return true
	end
	local function visible(point)
		local p = camCFrame:PointToObjectSpace(point)
		if p.Z >= 0 then
			return false
		end
		local depth = -p.Z
		return math.abs(p.X) <= depth * tanX and math.abs(p.Y) <= depth * tanY
	end
	if visible(cf.Position) then
		return true
	end
	for _, face in { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis } do
		if visible(cf * (face * half)) then
			return true
		end
	end
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				if visible(cf * Vector3.new(x * half.X, y * half.Y, z * half.Z)) then
					return true
				end
			end
		end
	end
	return false
end

local function setActive(name, value)
	if active[name] == value then
		return
	end
	active[name] = value
	if name == "FreeLook" then
		player:SetAttribute("CFPFreeLook", value)
		if not value and Settings.FreeLookReturn then
			targetYaw += wrap(bodyYaw - targetYaw)
			returning = true
		end
	elseif name == "PeekLeft" and value then
		setActive("PeekRight", false)
	elseif name == "PeekRight" and value then
		setActive("PeekLeft", false)
	end
	if name == "Zoom" then
		player:SetAttribute("CFPZoom", value)
	end
end

local function releaseHolds()
	table.clear(heldKeys)
	for name, action in actions do
		if not action[1] then
			setActive(name, false)
		end
	end
end

local function matches(input, keys)
	for _, key in keys do
		if key == input.KeyCode or key == input.UserInputType then
			return true
		end
	end
	return false
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	heldKeys[input.KeyCode] = true
	for name, action in actions do
		if matches(input, action[2]) then
			if action[1] then
				setActive(name, not active[name])
			else
				setActive(name, true)
			end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	heldKeys[input.KeyCode] = nil
	for name, action in actions do
		if not action[1] and matches(input, action[2]) then
			setActive(name, false)
		end
	end
end)

UserInputService.TextBoxFocused:Connect(releaseHolds)
UserInputService.WindowFocusReleased:Connect(releaseHolds)

UserInputService.InputChanged:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Thumbstick1 then
		moveStick = Vector2.new(input.Position.X, input.Position.Y)
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
		gamepadLook = Vector2.new(input.Position.X, input.Position.Y)
	elseif input.UserInputType == Enum.UserInputType.Touch and not processed then
		touchDelta += Vector2.new(input.Delta.X, input.Delta.Y)
	end
end)

local function readMoveVector()
	if controls then
		return controls:GetMoveVector()
	end
	local vector = Vector3.zero
	for _, entry in moveKeys do
		if heldKeys[entry[1]] then
			vector += entry[2]
		end
	end
	if moveStick.Magnitude > 0.2 then
		vector += Vector3.new(moveStick.X, 0, -moveStick.Y)
	end
	if vector.Magnitude > 1 then
		vector = vector.Unit
	end
	return vector
end

local function canStand()
	return workspace:Raycast(root.Position, Vector3.new(0, eyeHeight + 1, 0), rayParams) == nil
end

local function onCharacter(newCharacter)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)

	character = newCharacter
	humanoid = newCharacter:WaitForChild("Humanoid")
	root = newCharacter:WaitForChild("HumanoidRootPart")
	head = newCharacter:WaitForChild("Head", 5)
	neck = findNeck(newCharacter)
	rayParams.FilterDescendantsInstances = { newCharacter }

	humanoid.AutoRotate = false
	if head then
		eyeHeight = root.CFrame:PointToObjectSpace(head.Position).Y
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "CFPAttachment"
	attachment.Parent = root

	align = Instance.new("AlignOrientation")
	align.Name = "CFPAlign"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.RigidityEnabled = true
	align.MaxTorque = math.huge
	align.Parent = root

	crouchTrack = nil
	if Settings.CrouchAnimationId ~= "" then
		local animator = humanoid:WaitForChild("Animator", 5)
		if animator then
			local animation = Instance.new("Animation")
			animation.AnimationId = Settings.CrouchAnimationId
			local ok, track = pcall(function()
				return animator:LoadAnimation(animation)
			end)
			if ok and track then
				track.Priority = Enum.AnimationPriority.Action
				track.Looped = true
				crouchTrack = track
			end
		end
	end

	bodyYaw = yawOf(root.CFrame)
	targetYaw, camYaw, lastCamYaw = bodyYaw, bodyYaw, bodyYaw
	targetPitch, camPitch = 0, 0
	smoothEyeY = nil
	smoothHeadOffset = nil
	landOffset, landVelocity, fallSpeed = 0, 0, 0
	crouching = false
	crouchBlend, peekBlend, zoomBlend = 0, 0, 0
	headYaw, headPitch = 0, 0
	currentSpeed = Settings.WalkSpeed
	table.clear(shakes)
	for name in actions do
		setActive(name, false)
	end
	returning = false

	table.insert(connections, humanoid.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Landed then
			local strength = math.clamp(fallSpeed / 60, 0, 1.2)
			landVelocity -= strength * Settings.LandingDip * 16
			shake(strength * Settings.LandingShake, 0.3)
			fallSpeed = 0
		end
	end))
	table.insert(connections, newCharacter.DescendantAdded:Connect(queueRefresh))
	table.insert(connections, newCharacter.DescendantRemoving:Connect(queueRefresh))
	refreshParts()
end

local function updateOthers(dt)
	if not (Settings.HeadTurn or Settings.LeanBody) then
		return
	end
	for _, other in Players:GetPlayers() do
		local otherCharacter = other ~= player and other.Character
		if otherCharacter then
			local data = otherHeads[otherCharacter]
			if not data then
				data = { yaw = 0, pitch = 0 }
				otherHeads[otherCharacter] = data
			end
			if not (data.neck and data.neck.Parent) then
				data.neck = findNeck(otherCharacter)
			end
			if Settings.HeadTurn and neckReady(data.neck) then
				data.yaw = damp(data.yaw, otherCharacter:GetAttribute("CFPHeadYaw") or 0, Settings.HeadTurnSmoothness, dt)
				data.pitch = damp(data.pitch, otherCharacter:GetAttribute("CFPHeadPitch") or 0, Settings.HeadTurnSmoothness, dt)
				applyNeck(data.neck, data.yaw, data.pitch)
			end
			if Settings.LeanBody then
				if not (data.waist and data.waist.Parent) then
					data.waist = findWaist(otherCharacter)
				end
				if neckReady(data.waist) then
					data.lean = damp(data.lean or 0, otherCharacter:GetAttribute("CFPLean") or 0, Settings.LeanSmoothness, dt)
					applyLean(data.waist, data.lean)
				end
			end
		end
	end
end

local function update(dt)
	dt = math.min(dt, 1 / 20)
	updateOthers(dt)
	if not (character and humanoid and root and root.Parent) then
		return
	end
	clock += dt

	camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local menuOpen = player:GetAttribute("CFPMenuOpen") == true
	if menuOpen then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	end

	zoomBlend = damp(zoomBlend, (Settings.ZoomEnabled and active.Zoom) and 1 or 0, Settings.ZoomSmoothness, dt)
	local lookScale = 1
	if Settings.ZoomSlowsLook then
		lookScale = math.min(1, math.tan(math.rad(camera.FieldOfView) / 2) / math.tan(math.rad(Settings.FieldOfView) / 2))
	end

	local mouseDelta = menuOpen and Vector2.zero or UserInputService:GetMouseDelta()
	local mouseScale = math.rad(Settings.MouseSensitivity) * lookScale
	local touchScale = math.rad(Settings.TouchSensitivity) * lookScale
	local yawInput = -mouseDelta.X * mouseScale - touchDelta.X * touchScale
	local pitchInput = -mouseDelta.Y * mouseScale - touchDelta.Y * touchScale
	touchDelta = Vector2.zero
	if gamepadLook.Magnitude > 0.15 then
		local gamepadScale = math.rad(Settings.GamepadSensitivity) * dt * lookScale
		yawInput -= gamepadLook.X * gamepadScale
		pitchInput += gamepadLook.Y * gamepadScale
	end

	local maxPitch = math.rad(Settings.MaxPitch)
	targetYaw += yawInput
	targetPitch = math.clamp(targetPitch + pitchInput, -maxPitch, maxPitch)

	local freeLook = active.FreeLook == true
	local state = humanoid:GetState()
	local locked = lockedStates[state] or humanoid.Sit
	if locked then
		local delta = wrap(yawOf(root.CFrame) - bodyYaw)
		bodyYaw += delta
		if humanoid.Sit then
			targetYaw += delta
			camYaw += delta
			lastCamYaw += delta
		end
	end

	if freeLook then
		local limit = math.rad(Settings.FreeLookYawLimit)
		local relative = wrap(targetYaw - yawInput - bodyYaw) + yawInput
		targetYaw += math.clamp(relative, -limit, limit) - relative
	end

	camYaw = damp(camYaw, targetYaw, Settings.LookSmoothness, dt)
	camPitch = damp(camPitch, targetPitch, Settings.LookSmoothness, dt)

	local moveVector = readMoveVector()
	local moving = moveVector.Magnitude > 0.05

	if locked then
		align.Enabled = false
	else
		if not freeLook then
			local diff = wrap(camYaw - bodyYaw)
			local turnAlpha = 1 - math.exp(-Settings.BodyTurnSpeed * dt)
			if returning and (moving or yawInput ~= 0 or math.abs(diff) < math.rad(1)) then
				returning = false
			end
			if returning then
				diff = 0
			elseif moving then
				bodyYaw += diff * turnAlpha
			else
				local range = math.rad(Settings.IdleLookRange)
				if math.abs(diff) > range then
					bodyYaw += (diff - math.sign(diff) * range) * turnAlpha
				end
			end
		end
		align.Enabled = humanoid.Health > 0
		align.CFrame = CFrame.Angles(0, bodyYaw, 0)
	end

	if moving and not humanoid.Sit then
		local reference = freeLook and bodyYaw or camYaw
		humanoid:Move(CFrame.Angles(0, reference, 0):VectorToWorldSpace(moveVector), false)
	end

	if Settings.CrouchEnabled and active.Crouch then
		crouching = true
	elseif crouching and canStand() then
		crouching = false
	end
	crouchBlend = damp(crouchBlend, crouching and 1 or 0, Settings.CrouchSmoothness, dt)
	if crouchTrack then
		if crouching and not crouchTrack.IsPlaying then
			crouchTrack:Play(0.2)
		elseif not crouching and crouchTrack.IsPlaying then
			crouchTrack:Stop(0.2)
		end
		if crouchTrack.IsPlaying then
			crouchTrack:AdjustSpeed(moving and 1 or 0)
		end
	end

	local sprinting = Settings.SprintEnabled
		and active.Sprint
		and moving
		and not crouching
		and not active.Zoom
		and (not Settings.SprintOnlyForward or moveVector.Z < -0.3)
	player:SetAttribute("CFPSprint", sprinting == true)
	player:SetAttribute("CFPCrouch", crouching)
	local peekState = 0
	if Settings.PeekEnabled and not locked then
		peekState = (active.PeekRight and 1 or 0) - (active.PeekLeft and 1 or 0)
	end
	player:SetAttribute("CFPPeek", peekState)
	local speedTarget = Settings.WalkSpeed
	if crouching then
		speedTarget = Settings.CrouchSpeed
	elseif sprinting then
		speedTarget = Settings.SprintSpeed
	end
	currentSpeed = damp(currentSpeed, speedTarget, Settings.SpeedSmoothness, dt)
	if Settings.ControlWalkSpeed and humanoid.Health > 0 then
		humanoid.WalkSpeed = currentSpeed
	end

	local velocity = root.AssemblyLinearVelocity
	local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
	local speed = flatVelocity.Magnitude
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	if not grounded then
		fallSpeed = math.max(fallSpeed, -velocity.Y)
	end

	if Settings.HeadTurn then
		local yawTarget, pitchTarget = 0, 0
		if humanoid.Health > 0 then
			local maxHeadYaw = math.rad(Settings.HeadTurnMaxYaw)
			local maxHeadPitch = math.rad(Settings.HeadTurnMaxPitch)
			yawTarget = math.clamp(wrap(camYaw - bodyYaw), -maxHeadYaw, maxHeadYaw)
			pitchTarget = math.clamp(camPitch, -maxHeadPitch, maxHeadPitch)
		end
		headYaw = damp(headYaw, yawTarget, Settings.HeadTurnSmoothness, dt)
		headPitch = damp(headPitch, pitchTarget, Settings.HeadTurnSmoothness, dt)
		if neckReady(neck) then
			applyNeck(neck, headYaw, 0)
		end
	end

	local leanState = Settings.LeanBody and peekState or 0
	sendTimer += dt
	if headRemote and sendTimer >= 1 / Settings.HeadSendRate then
		if math.abs(headYaw - sentYaw) > 0.01 or math.abs(headPitch - sentPitch) > 0.01 or leanState ~= sentLean then
			sendTimer = 0
			sentYaw, sentPitch, sentLean = headYaw, headPitch, leanState
			headRemote:FireServer(math.round(headYaw * 1000) / 1000, math.round(headPitch * 1000) / 1000, leanState)
		end
	end

	local rootPosition = root.Position
	smoothEyeY = smoothEyeY or rootPosition.Y
	smoothEyeY = math.clamp(damp(smoothEyeY, rootPosition.Y, Settings.EyeHeightSmoothness, dt), rootPosition.Y - 0.6, rootPosition.Y + 0.6)

	local headOffset = Vector3.new(0, eyeHeight, 0)
	if head and head.Parent and (Settings.FollowHead or humanoid.Health <= 0) then
		headOffset = head.Position - rootPosition
	end
	if smoothHeadOffset then
		smoothHeadOffset = smoothHeadOffset:Lerp(headOffset, 1 - math.exp(-Settings.HeadFollowSmoothness * dt))
	else
		smoothHeadOffset = headOffset
	end
	local crouchDrop = Settings.CrouchCameraDrop
	if crouchTrack and Settings.FollowHead then
		crouchDrop = 0
	end
	local base = Vector3.new(rootPosition.X, smoothEyeY, rootPosition.Z) + smoothHeadOffset - Vector3.new(0, crouchBlend * crouchDrop, 0)

	bobBlend = damp(bobBlend, grounded and math.clamp(speed / 16, 0, 1.5) or 0, 8, dt)
	bobPhase += speed * dt * Settings.BobFrequency
	local wave = math.sin(bobPhase)
	local bobAmount = bobBlend * Settings.BobScale
	local bobY = (wave * wave - 0.5) * Settings.BobAmountY * bobAmount
	local bobX = wave * Settings.BobAmountX * bobAmount
	local bobRoll = wave * math.rad(Settings.BobRoll) * bobAmount

	local yawCFrame = CFrame.Angles(0, camYaw, 0)
	local localVelocity = yawCFrame:VectorToObjectSpace(flatVelocity)
	local tilt = -math.clamp(localVelocity.X / 16, -1.5, 1.5) * math.rad(Settings.StrafeTilt)
	local yawSpeed = (camYaw - lastCamYaw) / dt
	lastCamYaw = camYaw
	local swayMax = math.rad(Settings.TurnSwayMax)
	local sway = math.clamp(math.rad(yawSpeed * Settings.TurnSway), -swayMax, swayMax)
	roll = damp(roll, (tilt + sway) * Settings.SwayScale, Settings.RollSmoothness, dt)

	local peekTarget = 0
	if Settings.PeekEnabled and not locked then
		peekTarget = (active.PeekRight and 1 or 0) - (active.PeekLeft and 1 or 0)
	end
	peekBlend = damp(peekBlend, peekTarget, Settings.PeekSmoothness, dt)
	local peekSide = peekBlend * Settings.PeekDistance
	if math.abs(peekSide) > 0.01 then
		local direction = yawCFrame.RightVector * (peekSide + math.sign(peekSide) * 0.4)
		local hit = workspace:Raycast(base, direction, rayParams)
		if hit then
			peekSide = math.sign(peekSide) * math.min(math.abs(peekSide), math.max(0, hit.Distance - 0.4))
		end
	end
	local peekRoll = -peekBlend * math.rad(Settings.PeekRoll)

	landVelocity += (-Settings.LandingStiffness * landOffset - Settings.LandingDamping * landVelocity) * dt
	landOffset += landVelocity * dt

	local trauma = 0
	for index = #shakes, 1, -1 do
		local entry = shakes[index]
		entry.time += dt
		if entry.time >= entry.duration then
			table.remove(shakes, index)
		else
			local fade = 1 - entry.time / entry.duration
			trauma += entry.strength * fade * fade
		end
	end
	trauma = math.min(trauma, 3)
	local shakeRotation = CFrame.identity
	local shakeOffset = Vector3.zero
	if trauma > 0 then
		local t = clock * Settings.ShakeFrequency
		local angle = math.rad(Settings.ShakeAngle) * trauma * 2
		shakeRotation = CFrame.Angles(math.noise(t, 1.3) * angle, math.noise(t, 7.1) * angle, math.noise(t, 13.7) * angle)
		shakeOffset = Vector3.new(math.noise(t, 21.9), math.noise(t, 31.3), 0) * Settings.ShakeOffset * trauma * 2
	end

	local breathe = math.sin(clock * Settings.BreathingSpeed) * math.rad(Settings.BreathingAmount) * math.max(0, 1 - bobBlend)

	local sprintAmount = math.clamp((speed - Settings.WalkSpeed) / math.max(Settings.SprintSpeed - Settings.WalkSpeed, 1), 0, 1)
	sprintFov = damp(sprintFov, Settings.FieldOfView + sprintAmount * Settings.SprintFieldOfView, 5, dt)
	camera.FieldOfView = sprintFov + (Settings.ZoomFieldOfView - sprintFov) * zoomBlend

	local localOffset = Vector3.new(
		Settings.OffsetRight + bobX + peekSide,
		Settings.OffsetUp + bobY + landOffset,
		-Settings.OffsetForward
	) + shakeOffset
	local position = base + yawCFrame:VectorToWorldSpace(localOffset)
	local rotation = yawCFrame
		* CFrame.Angles(camPitch + breathe, 0, 0)
		* CFrame.Angles(0, 0, roll + bobRoll + peekRoll)
		* shakeRotation

	local pushTarget = 0
	if Settings.WallPushback then
		local look = rotation.LookVector
		local reach = Settings.OffsetForward + Settings.WallClearance
		local hit = workspace:Spherecast(base, 0.2, look * reach, rayParams)
		if hit then
			pushTarget = math.clamp(reach - hit.Distance, 0, Settings.WallPushMax)
		end
	end
	local pushSpeed = pushTarget > wallPush and Settings.WallPushSmoothness * 2.5 or Settings.WallPushSmoothness
	wallPush = damp(wallPush, pushTarget, pushSpeed, dt)
	position -= rotation.LookVector * wallPush

	local cameraCFrame = CFrame.new(position) * rotation
	camera.CFrame = cameraCFrame
	camera.Focus = CFrame.new(position)

	local tanY = math.tan(math.rad(camera.FieldOfView) / 2) * 1.15
	local viewport = camera.ViewportSize
	local tanX = tanY * (viewport.X / math.max(viewport.Y, 1))
	for _, entry in parts do
		local object = entry[1]
		if object.Parent then
			local value = 0
			if entry[2] then
				value = 1
				if Settings.KeepShadows then
					local part = object:IsA("BasePart") and object or object.Parent
					if part:IsA("BasePart") and not partInView(part, cameraCFrame, tanX, tanY) then
						value = 0
					end
				end
			end
			object.LocalTransparencyModifier = value
		end
	end
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

RunService:BindToRenderStep("CFP", Enum.RenderPriority.Camera.Value + 1, update)
