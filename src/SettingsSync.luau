local Players = game:GetService("Players")

local SettingsSync = {}

function SettingsSync.bind(target, settings, keys, onChanged)
	local player = Players.LocalPlayer
	local defaults = {}
	local prefix = "CFPSet_" .. target .. "_"

	for _, key in keys do
		defaults[key] = settings[key]
		player:SetAttribute("CFPDefault_" .. target .. "_" .. key, settings[key])
	end

	local function apply(key)
		local value = player:GetAttribute(prefix .. key)
		if value ~= nil and typeof(value) == typeof(defaults[key]) then
			settings[key] = value
		else
			settings[key] = defaults[key]
		end
	end

	for _, key in keys do
		apply(key)
	end

	player.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, #prefix) ~= prefix then
			return
		end
		local key = string.sub(name, #prefix + 1)
		if defaults[key] == nil then
			return
		end
		apply(key)
		if onChanged then
			onChanged(key)
		end
	end)

	if onChanged then
		onChanged(nil)
	end
end

return SettingsSync
