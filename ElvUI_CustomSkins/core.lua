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
	"RaidRollFix",
	"SkilletFix",
}

-- Checkbox labels that differ from the option key
local SKIN_LABELS = {
	AuctioneerFix = "Auctioneer (fix)",
	MailOutbox = "Mail Outbox",
	RaidRollFix = "Raid Roll (fix)",
	SkilletFix = "Skillet (fix)",
}

-- Custom skins that can only be toggled while one of ElvUI_AddOnSkins' own skins is on.
-- key = custom skin option, value = AddOnSkins option it depends on
local SKIN_REQUIRES = {
	AuctioneerFix = "AuctioneerSuite",
	RaidRollFix = "RaidRoll",
	SkilletFix = "Skillet",
}

-- Extra tooltip text per custom skin
local SKIN_DESCS = {
	AuctioneerFix = "Replaces ElvUI_AddOnSkins' Auctioneer skin with a fixed version (no SetTemplate errors during scans). Only available while AddOnSkins' AuctioneerSuite skin is on.",
	RaidRollFix = "Replaces ElvUI_AddOnSkins' RaidRoll skin with a fixed version (no RR_NAME_FRAME error at login, no Loot Tracker errors from buttons on empty slots). Always used with RaidRollRevised, which ElvUI_AddOnSkins' original skin can't handle. Only available while AddOnSkins' RaidRoll skin is on.",
	SkilletFix = "Fixes ElvUI_AddOnSkins' Skillet window skin (Waterfall-1.0 library) so it no longer errors with \"attempt to call method 'Point'\" when the window opens or resizes. Only available while AddOnSkins' Skillet skin is on.",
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
-- 'forcedNote' (optional): set when the fix runs even though its checkbox is unchecked, with the reason.
function CustomSkins:SetOverrideActive(key, label, replaces, forcedNote)
	if type(key) ~= "string" then return end
	self.activeOverrides[key] = { label = label or key, replaces = replaces, forcedNote = forcedNote }
end

-- ---------------------------------------------------------------------------
-- Per-skin settings ("Settings for" in the ElvUI_CustomSkins section)
-- ---------------------------------------------------------------------------
-- Skin files describe their options with CustomSkins:RegisterSettings(key, def) and read them with
-- CustomSkins:Get(key, optionKey) / CustomSkins:GetBorder(key) when they skin. Each option's default is the
-- skin file's own constant, so the settings at the top of each skin file are still the fallback.
-- Saved per character in ElvUI's private settings (same place as the skin checkboxes):
--   E.private.elvuiCustomSkins.border = { mode = "elvui"|"class"|"custom", color = { r, g, b } }   (All these CustomSkins)
--   E.private.elvuiCustomSkins.skins[key] = { borderMode = "inherit"|..., borderColor = {...}, <option> = value }
CustomSkins.settingsDefs = CustomSkins.settingsDefs or {}
CustomSkins.liveHandlers = CustomSkins.liveHandlers or {}
CustomSkins.selectedSettings = CustomSkins.selectedSettings or "ALL"

local SHARED_BORDER_COLOR = { 0.7, 0.7, 0.7 } -- "All these CustomSkins" custom colour until one is picked
local ALL = "ALL"

local function NormalizeMode(mode)
	mode = string.lower(tostring(mode or "elvui"))
	if mode == "class" or mode == "elvui" or mode == "custom" then return mode end
	return "custom"
end

local function GetSettingsDB(create)
	local priv = E.private
	if not priv then return end
	if not priv.elvuiCustomSkins then
		if not create then return end
		priv.elvuiCustomSkins = {}
	end
	local db = priv.elvuiCustomSkins
	db.border = db.border or {}
	db.skins = db.skins or {}
	return db
end

local function GetSkinDB(key, create)
	local db = GetSettingsDB(create)
	if not db then return end
	if not db.skins[key] and create then db.skins[key] = {} end
	return db.skins[key]
end

local function CopyColor(c)
	if type(c) ~= "table" then return c end
	return { c[1], c[2], c[3], c[4] }
end

-- def = { label = "DressMe", addon = "DressMe", border = { mode = BORDER_MODE, r =, g =, b = } (optional),
--         options = { { key =, type = "range"|"toggle"|"color"|"select", name =, desc =, default =,
--                       min =, max =, step =, isPercent =, values =, hasAlpha =,
--                       displayDefault = function() end,  -- what the menu shows while default is nil
--                       live = true,                      -- applied by the skin's live handler, no reload
--                       get = function() end, set = function(value) end }, ... } }
function CustomSkins:RegisterSettings(key, def)
	if type(key) ~= "string" or type(def) ~= "table" then return end
	def.key = key
	def.label = def.label or key
	def.options = def.options or {}
	def.byKey = {}
	for _, opt in ipairs(def.options) do
		def.byKey[opt.key] = opt
	end
	if def.border then
		local m = string.lower(tostring(def.border.mode or "elvui"))
		-- A skin file still on the stock "elvui" follows "All these CustomSkins"; one edited to another mode keeps it
		def.border.defaultMode = (m == "elvui") and "inherit" or NormalizeMode(m)
		def.border.color = { def.border.r or 0.7, def.border.g or 0.7, def.border.b or 0.7 }
	end
	self.settingsDefs[key] = def
end

-- fn(optionKey, value) is called after an option marked live = true changes; return true when applied
function CustomSkins:SetLiveHandler(key, fn)
	self.liveHandlers[key] = fn
end

function CustomSkins:Get(key, optKey)
	local sdb = GetSkinDB(key)
	local v = sdb and sdb[optKey]
	if v ~= nil then return CopyColor(v) end
	local def = self.settingsDefs[key]
	local opt = def and def.byKey[optKey]
	if opt then return CopyColor(opt.default) end
end

function CustomSkins:Set(key, optKey, value)
	local sdb = GetSkinDB(key, true)
	if sdb then sdb[optKey] = CopyColor(value) end
end

-- Returns mode ("elvui"|"class"|"custom") and the custom colour r, g, b for a skin
function CustomSkins:GetBorder(key)
	local def = self.settingsDefs[key]
	local db = GetSettingsDB()
	local sdb = db and db.skins[key]
	local mode = (sdb and sdb.borderMode) or (def and def.border and def.border.defaultMode) or "inherit"
	local color
	if mode == "inherit" then
		mode = NormalizeMode(db and db.border.mode or "elvui")
		color = (db and db.border.color) or SHARED_BORDER_COLOR
	else
		mode = NormalizeMode(mode)
		color = (sdb and sdb.borderColor) or (def and def.border and def.border.color) or SHARED_BORDER_COLOR
	end
	return mode, color[1], color[2], color[3]
end

local function IsListed(def)
	if not def.addon then return true end
	local AS = E:GetModule("AddOnSkins", true)
	if AS and AS.IsAddonLODorEnabled then return AS:IsAddonLODorEnabled(def.addon) end
	return IsAddOnLoaded(def.addon)
end

local function Selected()
	local sel = CustomSkins.selectedSettings
	if sel ~= ALL and not CustomSkins.settingsDefs[sel] then sel = ALL end
	return sel
end

-- Applies a changed option: through the skin's live handler when it can, otherwise asks for a reload
local function Apply(key, opt)
	if opt and opt.live then
		local handler = CustomSkins.liveHandlers[key]
		if handler then
			local ok, applied = pcall(handler, opt.key, CustomSkins:Get(key, opt.key))
			if ok and applied then return end
		end
		-- not skinned yet (addon not loaded / not opened): it is picked up when the skin runs
		if not handler then return end
	end
	ShowReloadPopup()
end

local function OptionGet(key, opt)
	if opt.get then
		local v = opt.get()
		if v ~= nil then return v end
	end
	local v = CustomSkins:Get(key, opt.key)
	if v == nil and opt.displayDefault then v = opt.displayDefault() end
	return v
end

local function OptionSet(key, opt, value)
	if opt.set then
		opt.set(value)
	else
		CustomSkins:Set(key, opt.key, value)
	end
	Apply(key, opt)
end

local function ResetSkin(key)
	local def = CustomSkins.settingsDefs[key]
	if not def then return end
	local db = GetSettingsDB()
	local needsReload = false
	for _, opt in ipairs(def.options) do
		if opt.set then opt.set(nil) end
	end
	if db then db.skins[key] = nil end
	for _, opt in ipairs(def.options) do
		if opt.live and CustomSkins.liveHandlers[key] then
			pcall(CustomSkins.liveHandlers[key], opt.key, CustomSkins:Get(key, opt.key))
		elseif not opt.live then
			needsReload = true
		end
	end
	if def.border then needsReload = true end
	if needsReload then ShowReloadPopup() end
end

-- The three fix skins: what each one needs, for the "Fix status" lines
local FIX_INFO = {
	{ key = "AuctioneerFix", label = "Auctioneer (fix)", requires = "AuctioneerSuite", addon = "Auc-Advanced", addonLabel = "Auctioneer" },
	{ key = "RaidRollFix",   label = "Raid Roll (fix)",  requires = "RaidRoll",        addon = "RaidRoll",     addonLabel = "Raid Roll" },
	{ key = "SkilletFix",    label = "Skillet (fix)",    requires = "Skillet",         addon = "Skillet",      addonLabel = "Skillet" },
}

local GREEN, GREY, ORANGE, BLUE, GOLD = "|cff3ce13f", "|cff888888", "|cffff8a3d", "|cff00b3ff", "|cffffd100"

local function FixStatusText()
	local db = GetSkinsDB() or {}
	local lines = { GOLD .. "Fix status:|r" }
	for _, fix in ipairs(FIX_INFO) do
		local name = BLUE .. fix.label .. "|r"
		local parent = GOLD .. fix.requires .. "|r"
		local loaded = IsAddOnLoaded(fix.addon)
		local line
		if db[fix.requires] == false then
			line = GREY .. "Inactive|r  " .. name .. " needs ElvUI_AddOnSkins' " .. parent .. " skin, which is turned off."
		else
			local active = CustomSkins.activeOverrides[fix.key]
			if db[fix.key] == false and active and active.forcedNote then
				line = GREEN .. "Active|r  " .. name .. " is unchecked, but " .. active.forcedNote .. "."
			elseif db[fix.key] == false then
				line = ORANGE .. "Off|r  " .. name .. " is unchecked, so ElvUI_AddOnSkins' original " .. parent .. " skin runs (may show Lua errors)."
				if not loaded then line = line .. " " .. fix.addonLabel .. " isn't loaded on this character." end
			elseif CustomSkins.activeOverrides[fix.key] then
				line = GREEN .. "Active|r  " .. name .. " replaces ElvUI_AddOnSkins' own " .. parent .. " skin."
			elseif not loaded then
				line = GREY .. "Waiting|r  " .. name .. " is on, but " .. fix.addonLabel .. " isn't loaded on this character."
			else
				line = GREY .. "Waiting|r  " .. name .. " is on, but hasn't been applied yet this session (reload to apply)."
			end
		end
		lines[#lines + 1] = line
	end
	return table.concat(lines, "\n")
end

local BORDER_VALUES_ALL = { elvui = "ElvUI", class = "Class colour", custom = "Custom" }
local BORDER_VALUES_SKIN = { inherit = "Same as All these CustomSkins", elvui = "ElvUI", class = "Class colour", custom = "Custom" }

-- Adds the "Settings for" area and the "Fix status" lines after the checkboxes
local function AddSettingsAndStatus(targetArgs, order)
	-- clear entries from an earlier build of this section
	for argKey in pairs(targetArgs) do
		if type(argKey) == "string" and argKey:find("^ElvUI_CustomSkinsSet_") then targetArgs[argKey] = nil end
	end
	targetArgs.ElvUI_CustomSkinsOverrideNote = nil

	local o = order + 1
	local function Add(argKey, entry)
		o = o + 1
		entry.order = o
		targetArgs["ElvUI_CustomSkinsSet_" .. argKey] = entry
	end
	local function Spacer(argKey)
		Add(argKey, { type = "description", name = " ", width = "full" })
	end

	Spacer("TopSpacer")

	Add("For", {
		type = "select",
		name = "Settings for",
		desc = "Pick \"All these CustomSkins\" to set the border colour every skin with a border option follows, or one skin to change its own settings.",
		values = function()
			local list = { [ALL] = "All these CustomSkins" }
			for key, def in pairs(CustomSkins.settingsDefs) do
				if IsListed(def) then list[key] = def.label end
			end
			return list
		end,
		get = function() return Selected() end,
		set = function(_, value) CustomSkins.selectedSettings = value end,
	})

	-- Border colour (All these CustomSkins, or the picked skin when it has a border setting)
	local function CurrentBorderMode()
		local sel = Selected()
		local db = GetSettingsDB()
		if sel == ALL then return NormalizeMode(db and db.border.mode or "elvui") end
		local def = CustomSkins.settingsDefs[sel]
		local sdb = db and db.skins[sel]
		return (sdb and sdb.borderMode) or (def.border and def.border.defaultMode) or "inherit"
	end

	Add("BorderMode", {
		type = "select",
		name = "Border colour",
		desc = "ElvUI = ElvUI's own border colour. Class colour = your class colour. Custom = a colour you pick.",
		hidden = function()
			local sel = Selected()
			return sel ~= ALL and not CustomSkins.settingsDefs[sel].border
		end,
		values = function() return Selected() == ALL and BORDER_VALUES_ALL or BORDER_VALUES_SKIN end,
		get = function() return CurrentBorderMode() end,
		set = function(_, value)
			local sel = Selected()
			local db = GetSettingsDB(true)
			if not db then return end
			if sel == ALL then
				db.border.mode = value
			else
				GetSkinDB(sel, true).borderMode = value
			end
			ShowReloadPopup()
		end,
	})

	Add("BorderColor", {
		type = "color",
		name = "Colour",
		hidden = function()
			local sel = Selected()
			if sel ~= ALL and not CustomSkins.settingsDefs[sel].border then return true end
			return CurrentBorderMode() ~= "custom"
		end,
		get = function()
			local sel = Selected()
			local db = GetSettingsDB()
			local c
			if sel == ALL then
				c = (db and db.border.color) or SHARED_BORDER_COLOR
			else
				local sdb = db and db.skins[sel]
				c = (sdb and sdb.borderColor) or CustomSkins.settingsDefs[sel].border.color
			end
			return c[1], c[2], c[3], 1
		end,
		set = function(_, r, g, b)
			local sel = Selected()
			local db = GetSettingsDB(true)
			if not db then return end
			if sel == ALL then
				db.border.color = { r, g, b }
			else
				GetSkinDB(sel, true).borderColor = { r, g, b }
			end
			ShowReloadPopup()
		end,
	})

	Spacer("OptionsSpacer")

	-- Each skin's own options (only the picked skin's are shown)
	local skinKeys = {}
	for key in pairs(CustomSkins.settingsDefs) do skinKeys[#skinKeys + 1] = key end
	table.sort(skinKeys)

	for _, key in ipairs(skinKeys) do
		local def = CustomSkins.settingsDefs[key]
		local function Hidden() return Selected() ~= key end
		for _, opt in ipairs(def.options) do
			local entry = {
				type = opt.type,
				name = opt.name,
				desc = opt.desc,
				hidden = Hidden,
			}
			if opt.type == "range" then
				entry.min, entry.max, entry.step, entry.isPercent = opt.min, opt.max, opt.step, opt.isPercent
				entry.get = function() return OptionGet(key, opt) end
				entry.set = function(_, value) OptionSet(key, opt, value) end
			elseif opt.type == "toggle" then
				entry.get = function() return OptionGet(key, opt) and true or false end
				entry.set = function(_, value) OptionSet(key, opt, value and true or false) end
			elseif opt.type == "select" then
				entry.values = opt.values
				entry.get = function() return OptionGet(key, opt) end
				entry.set = function(_, value) OptionSet(key, opt, value) end
			elseif opt.type == "color" then
				entry.hasAlpha = opt.hasAlpha
				entry.get = function()
					local c = OptionGet(key, opt) or { 1, 1, 1, 1 }
					return c[1], c[2], c[3], c[4] or 1
				end
				entry.set = function(_, r, g, b, a)
					OptionSet(key, opt, opt.hasAlpha and { r, g, b, a } or { r, g, b })
				end
			end
			Add(key .. "_" .. opt.key, entry)
		end
		Add(key .. "_Reset", {
			type = "execute",
			name = "Reset " .. def.label,
			desc = "Puts every setting of this skin, including its border colour, back to the skin file's defaults.",
			hidden = Hidden,
			func = function() ResetSkin(key) end,
		})
	end

	Add("ResetAll", {
		type = "execute",
		name = "Reset shared border",
		desc = "Puts the \"All these CustomSkins\" border colour back to ElvUI.",
		hidden = function() return Selected() ~= ALL end,
		func = function()
			local db = GetSettingsDB()
			if db then db.border = {} end
			ShowReloadPopup()
		end,
	})

	Spacer("StatusSpacer")

	Add("FixStatus", {
		type = "description",
		name = FixStatusText,
		fontSize = "medium",
		width = "full",
	})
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

	-- Per-skin settings and the status of the fix skins
	AddSettingsAndStatus(targetArgs, baseOrder + #sortedNames)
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