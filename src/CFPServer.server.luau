local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local remotes = ReplicatedStorage:WaitForChild("CFP")
local headRemote = remotes:WaitForChild("Head")
local loadRemote = remotes:WaitForChild("LoadSettings")
local saveRemote = remotes:WaitForChild("SaveSettings")

local MaxYaw = math.rad(90)
local MaxPitch = math.rad(80)
local MinHeadInterval = 1 / 30
local MinSaveInterval = 1
local AutosaveInterval = 60
local MaxSettings = 64

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("CFPSettings_v1")
end)
if not storeOk then
	store = nil
	warn("CFP settings will not save: " .. tostring(store))
end

local function studioBlocked(err)
	if RunService:IsStudio() and string.find(tostring(err), "API", 1, true) then
		store = nil
		warn("CFP settings do not save in Studio until Game Settings > Security > Enable Studio Access to API Services is on. They save normally in the live game.")
		return true
	end
	return false
end

local lastHead = {}
local lastSave = {}
local cache = {}
local loaded = {}
local dirty = {}

headRemote.OnServerEvent:Connect(function(player, yaw, pitch, lean)
	if typeof(yaw) ~= "number" or typeof(pitch) ~= "number" then
		return
	end
	if yaw ~= yaw or pitch ~= pitch then
		return
	end
	if typeof(lean) ~= "number" or lean ~= lean then
		lean = 0
	end
	local now = os.clock()
	if lastHead[player] and now - lastHead[player] < MinHeadInterval then
		return
	end
	lastHead[player] = now
	local character = player.Character
	if not character then
		return
	end
	character:SetAttribute("CFPHeadYaw", math.clamp(yaw, -MaxYaw, MaxYaw))
	character:SetAttribute("CFPHeadPitch", math.clamp(pitch, -MaxPitch, MaxPitch))
	character:SetAttribute("CFPLean", math.clamp(lean, -1, 1))
end)

local function sanitize(data)
	if typeof(data) ~= "table" then
		return nil
	end
	local clean = {}
	local count = 0
	for key, value in data do
		if count >= MaxSettings then
			break
		end
		if typeof(key) == "string" and #key <= 48 and string.match(key, "^[%w_]+$") then
			local kind = typeof(value)
			if kind == "number" and value == value and math.abs(value) < 10000 then
				clean[key] = value
				count += 1
			elseif kind == "boolean" then
				clean[key] = value
				count += 1
			elseif kind == "string" and string.match(value, "^#%x%x%x%x%x%x$") then
				clean[key] = value
				count += 1
			end
		end
	end
	return clean
end

local function save(player)
	if not (store and dirty[player] and cache[player]) then
		return
	end
	dirty[player] = nil
	local data = cache[player]
	local ok, err = pcall(function()
		store:UpdateAsync("u" .. player.UserId, function(old)
			local version = 0
			if typeof(old) == "table" and typeof(old.version) == "number" then
				version = old.version
			end
			return { version = version + 1, settings = data }
		end)
	end)
	if not ok and not studioBlocked(err) then
		dirty[player] = true
		warn("CFP settings save failed for " .. player.Name .. ": " .. tostring(err))
	end
end

local function load(player)
	local data = {}
	if store then
		local ok, result = pcall(function()
			return store:GetAsync("u" .. player.UserId)
		end)
		if ok then
			if typeof(result) == "table" then
				data = sanitize(result.settings) or {}
			end
		elseif not studioBlocked(result) then
			warn("CFP settings load failed for " .. player.Name .. ": " .. tostring(result))
		end
	end
	cache[player] = data
	loaded[player] = true
end

loadRemote.OnServerInvoke = function(player)
	local started = os.clock()
	while not loaded[player] and os.clock() - started < 15 and player.Parent do
		task.wait(0.1)
	end
	return cache[player] or {}
end

saveRemote.OnServerEvent:Connect(function(player, data)
	if not loaded[player] then
		return
	end
	local now = os.clock()
	if lastSave[player] and now - lastSave[player] < MinSaveInterval then
		return
	end
	lastSave[player] = now
	local clean = sanitize(data)
	if clean then
		cache[player] = clean
		dirty[player] = true
	end
end)

Players.PlayerAdded:Connect(load)
for _, player in Players:GetPlayers() do
	task.spawn(load, player)
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	lastHead[player] = nil
	lastSave[player] = nil
	cache[player] = nil
	loaded[player] = nil
	dirty[player] = nil
end)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		task.spawn(save, player)
	end
	task.wait(2)
end)

task.spawn(function()
	while true do
		task.wait(AutosaveInterval)
		for _, player in Players:GetPlayers() do
			save(player)
		end
	end
end)
