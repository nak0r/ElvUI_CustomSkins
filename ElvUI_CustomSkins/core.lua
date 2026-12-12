local E, L, V, P, G = unpack(ElvUI)

local CustomSkins = E:NewModule("ElvUI_CustomSkins", "AceEvent-3.0")
CustomSkins.skins = CustomSkins.skins or {}
CustomSkins.activeOverrides = CustomSkins.activeOverrides or {}
E.CustomSkins = CustomSkins

local CUSTOM_SKIN_NAMES = {
	-- "ExampleAddonName",
	"MarketWatcher",
	"DressMe",
	"EnhancedStackSplit",
	"RaidBuffStatus",
	"AuctioneerFix",
	"MailOutbox",
}

-- Checkbox labels that differ from the option key
local SKIN_LABELS = {
	AuctioneerFix = "Auctioneer (fix)",
	MailOutbox = "Mail Outbox",
}

-- Custom skins that can only be toggled while one of ElvUI_AddOnSkins' own skins is on.
-- key = custom skin option, value = AddOnSkins option it depends on
local SKIN_REQUIRES = {
	AuctioneerFix = "AuctioneerSuite",
}

-- Extra tooltip text per custom skin
local SKIN_DESCS = {
	AuctioneerFix = "Replaces ElvUI_AddOnSkins' Auctioneer skin with a fixed version (no SetTemplate errors during scans). Only available while AddOnSkins' AuctioneerSuite skin is on.",
}

local function GetSkinsDB()
	if E.private then
		E.private.addOnSkins = E.private.addOnSkins or {}
		return E.private.addOnSkins
	end
	if E.db then
		E.db.addOnSkins = E.db.addOnSkins or {}
		return E.db.addOnSkins
	end
end

local function ShowReloadPopup()
	if E.StaticPopup_Show then
		for _, popupName in ipairs({ "CONFIG_RL", "PRIVATE_RL", "ELVUI_RL" }) do
			if E.PopupDialogs and E.PopupDialogs[popupName] then
				E:StaticPopup_Show(popupName)
				return
			end
		end
		E:StaticPopup_Show("CONFIG_RL")
		return
	end
	if StaticPopup_Show then
		StaticPopup_Show("CONFIG_RL")
	end
end

function CustomSkins:AddSkin(addonName, skinFunc, ...)
	if type(addonName) ~= "string" then return end

	self.skins[addonName] = {
		func = skinFunc,
		events = { ... },
		applied = false,
	}

	local db = GetSkinsDB()
	if db and db[addonName] == nil then
		db[addonName] = true
	end
end

-- Called by a skin file when it has replaced one of ElvUI_AddOnSkins' own skins and that replacement
-- has actually been applied this session. 'key' is the custom skin's option name (e.g. "AuctioneerFix"),
-- 'label' is the name shown in the note, 'replaces' the AddOnSkins option it stands in for.
function CustomSkins:SetOverrideActive(key, label, replaces)
	if type(key) ~= "string" then return end
	self.activeOverrides[key] = { label = label or key, replaces = replaces }
end

local function InjectCheckboxes()
	local optGroup = E.Options and E.Options.args and E.Options.args.addOnSkins
	local skinsGroup = optGroup and optGroup.args and optGroup.args.skins
	local targetArgs = skinsGroup and skinsGroup.args
	if not targetArgs then return end

	-- Remove stale ExampleAddonName entry if present
	if not CustomSkins.skins.ExampleAddonName then
		targetArgs.ExampleAddonName = nil
	end

	local baseOrder = 500
	targetArgs.ElvUI_CustomSkinsHeader = {
		type = "header",
		name = "|cff00b3ffElvUI_CustomSkins|r",
		order = baseOrder,
	}

	local sortedNames = {}
	for name in pairs(CustomSkins.skins) do
		sortedNames[#sortedNames + 1] = name
	end
	table.sort(sortedNames)

	for i, name in ipairs(sortedNames) do
		targetArgs[name] = {
			type = "toggle",
			name = SKIN_LABELS[name] or name,
			desc = SKIN_DESCS[name] or ("Toggle " .. name .. " skin (ElvUI_CustomSkins)."),
			order = baseOrder + i,
			disabled = function()
				local required = SKIN_REQUIRES[name]
				if not required then return false end
				local db = GetSkinsDB()
				return not (db and db[required])
			end,
			get = function(info)
				local db = GetSkinsDB()
				local key = info[#info]
				if db and db[key] ~= nil then
					return db[key]
				end
				return true
			end,
			set = function(info, value)
				local db = GetSkinsDB()
				local key = info[#info]
				if db then
					db[key] = value and true or false
				end
				ShowReloadPopup()
			end,
		}
	end

	-- Note for AddOnSkins skins that ElvUI_CustomSkins is replacing right now
	local overrideKeys = {}
	for key in pairs(CustomSkins.activeOverrides) do
		overrideKeys[#overrideKeys + 1] = key
	end
	table.sort(overrideKeys)

	if #overrideKeys > 0 then
		local lines = {}
		for _, key in ipairs(overrideKeys) do
			lines[#lines + 1] = string.format(
				"|cffffd100Note:|r |cff00b3ff%s|r is active and replaces ElvUI_AddOnSkins' own |cffffd100%s|r skin.",
				CustomSkins.activeOverrides[key].label, CustomSkins.activeOverrides[key].replaces or key)
		end
		targetArgs.ElvUI_CustomSkinsOverrideNote = {
			type = "description",
			name = table.concat(lines, "\n"),
			fontSize = "medium",
			width = "full",
			order = baseOrder + #sortedNames + 1,
		}
	else
		targetArgs.ElvUI_CustomSkinsOverrideNote = nil
	end
end

function CustomSkins:ADDON_LOADED(_, loadedAddon)
	if loadedAddon == "ElvUI_OptionsUI" then
		InjectCheckboxes()
	end
end

function CustomSkins:PLAYER_ENTERING_WORLD()
	InjectCheckboxes()
end

function CustomSkins:Initialize()
	if self._initialized then return end
	self._initialized = true

	self:RegisterEvent("ADDON_LOADED")
	self:RegisterEvent("PLAYER_ENTERING_WORLD")
	InjectCheckboxes()

	if E.ToggleOptionsUI and not self._hookedToggle then
		self._hookedToggle = true
		hooksecurefunc(E, "ToggleOptionsUI", InjectCheckboxes)
	end

	local AceConfigDialog = LibStub and LibStub("AceConfigDialog-3.0", true)
	if AceConfigDialog and AceConfigDialog.SelectGroup and not self._hookedSelectGroup then
		self._hookedSelectGroup = true
		hooksecurefunc(AceConfigDialog, "SelectGroup", function(_, appName)
			if appName == "ElvUI" then
				InjectCheckboxes()
			end
		end)
	end
end

E:RegisterModule(CustomSkins:GetName())

if E.initialized then
	CustomSkins:Initialize()
end

for _, addonName in ipairs(CUSTOM_SKIN_NAMES) do
	CustomSkins:AddSkin(addonName)
end