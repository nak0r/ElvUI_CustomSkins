local E, L, V, P, G = unpack(ElvUI)
local S = E:GetModule("Skins")
local AS = E:GetModule("AddOnSkins", true)
if not AS then return end

-- Fixed RaidRoll skin.
-- Replaces ElvUI_AddOnSkins' own RaidRoll skin (Skins\Addons\raidRoll.lua), which errors in two ways:
--
--  1. "raidRoll.lua:14: attempt to index global 'RR_NAME_FRAME' (a nil value)"
--     RaidRoll builds almost all of its frames (name frame, slider, buttons, checkboxes and every Loot Tracker
--     button) in Lua from RR_SetupVariables() on VARIABLES_LOADED. On 3.3.5 that event sometimes fires after
--     ElvUI has initialised, so AddOnSkins' skin runs before the frames exist. This skin waits for RaidRoll's
--     own setup functions (RR_ExtraFrame_Options / RR_SetupLootFrame) when the frames aren't there yet.
--
--  2. "RaidRoll_LootTracker.lua:1546 / 1560: attempt to index field '?' (a nil value)"
--     AddOnSkins' skin calls Show() on all 16 Loot Tracker Announce / Raid Roll buttons, including the ones next
--     to empty item slots (and M3 when "3 messages" is off). Hovering or clicking those looks up an item that
--     doesn't exist. This skin only styles the buttons and leaves their visibility to RR_Loot_Display_Refresh().
--
--  3. "raidRoll.lua:98: attempt to index field '?' (a nil value)"  (RaidRollRevised)
--     RaidRollRevised's Loot Tracker rework removed the four RR_Loot_RaidRollButton_1..4 buttons, and AddOnSkins'
--     skin calls Show() on them unconditionally. AddOnSkins' original can't run against RaidRollRevised at all, so
--     when RaidRollRevised is detected this file always uses its own skin, even with "Raid Roll (fix)" unchecked.
--     The skin also covers RaidRollRevised's new Loot Tracker widgets (roll time box, gear options button).
--
-- Also: RaidRoll gives the name "RaidRoll_OptionButton" to the roll frame's options button and to six Loot Tracker
-- buttons, so that global can point at the Loot Tracker's "Last" button. AddOnSkins' skin could then shrink and move
-- the wrong button. This skin uses RaidRoll's own RR_Roll_Options variable instead.
--
-- How the override works: same as skins\AuctioneerSuite.lua. AddOnSkins registers two callbacks,
-- S:AddCallbackForAddon("RaidRoll", "RaidRoll", func) and S:AddCallbackForAddon("RaidRoll_LootTracker",
-- "RaidRoll_LootTracker", func), each stored with E.RegisterCallback(E, eventName, func). This file loads after
-- AddOnSkins, saves both functions and registers its own for the same (event, E) pairs, which replaces them:
--   AddOnSkins "RaidRoll" off                   -> nothing is skinned
--   "RaidRoll" on, "Raid Roll (fix)" on         -> this fixed skin runs
--   "RaidRoll" on, "Raid Roll (fix)" off        -> AddOnSkins' original skin runs, unchanged
--
-- On/off: "Raid Roll (fix)" checkbox in the ElvUI_CustomSkins section (option key "RaidRollFix"). It can only be
-- toggled while AddOnSkins' "RaidRoll" checkbox is on.
--
-- Tested against: RaidRoll 4.4.15 and RaidRollRevised, each with RaidRoll_LootTracker, ElvUI 6.09,
-- ElvUI_AddOnSkins 1.06.

if not AS:IsAddonLODorEnabled("RaidRoll") then return end

local _G = _G
local select = select
local hooksecurefunc = hooksecurefunc

-- RaidRollRevised still uses RaidRoll's folder and frame names, but defines
-- RR_ApplyDarkBackdrop in RaidRoll_OnLoad.lua, which the original 4.4.15 doesn't have.
local function IsRaidRollRevised()
	return type(_G.RR_ApplyDarkBackdrop) == "function"
end

local function HandleButtonIfExists(button)
	if button then S:HandleButton(button) end
end

-- Roll window (RaidRoll)
local function SkinRollFrame()
	-- Built by RR_SetupNameFrame() / RR_ExtraFrame_Options(); nothing to do until they've run
	if not _G.RR_NAME_FRAME or not _G.RaidRoll_Slider_ID then return end
	if RR_RollFrame.customSkinsSkinned then return end
	RR_RollFrame.customSkinsSkinned = true

	RR_RollFrame:SetTemplate("Transparent")
	RR_NAME_FRAME:SetTemplate("Default")

	S:HandleCloseButton(RR_Close_Button, RR_RollFrame)

	RaidRoll_Slider_ID:SetHitRectInsets(0, 0, 0, 0)
	S:HandleSliderFrame(RaidRoll_Slider_ID)

	-- Not the RaidRoll_OptionButton global: the Loot Tracker reuses that name for six of its own buttons
	local optionButton = _G.RR_Roll_Options or _G.RaidRoll_OptionButton

	S:HandleButton(RaidRoll_AnnounceWinnerButton)
	S:HandleButton(RR_Roll_5SecAndAnnounce)
	S:HandleButton(RR_Roll_RollButton)
	S:HandleButton(RR_Last)
	S:HandleButton(RR_Clear)
	S:HandleButton(RR_Next)
	S:HandleButton(optionButton)

	RR_Roll_5SecAndAnnounce:ClearAllPoints()
	RR_Roll_5SecAndAnnounce:Point("BOTTOM", 0, 31)

	RR_Clear:Point("BOTTOM", 0, 8)
	RR_Last:Point("BOTTOM", -45, 8)
	RR_Roll_RollButton:Point("BOTTOMRIGHT", RR_RollFrame, "BOTTOM", -65, 8)
	RR_Next:Point("BOTTOM", 45, 8)
	optionButton:Size(20)
	optionButton:Point("BOTTOM", 75, 8)

	RR_Frame:SetTemplate("Transparent")
	RR_Frame:Width(185)
	RR_Frame:Point("TOP", RR_RollFrame, "BOTTOM", 0, 1)

	local rrframeLevel = RR_Frame:GetFrameLevel()
	RaidRoll_Catch_All:SetFrameLevel(rrframeLevel + 2)
	RaidRoll_Allow_All:SetFrameLevel(rrframeLevel + 2)
	RaidRollCheckBox_ExtraRolls:SetFrameLevel(rrframeLevel + 2)
	S:HandleCheckBox(RaidRoll_Catch_All)
	S:HandleCheckBox(RaidRoll_Allow_All)
	S:HandleCheckBox(RaidRollCheckBox_ExtraRolls)

	S:HandleButton(Raid_Roll_ClearSymbols)
	S:HandleButton(Raid_Roll_ClearRolls)
	S:HandleButton(RaidRoll_ExtraOptionButton)

	for i = 1, 5 do
		local f = _G["Raid_Roll_SetSymbol"..i]
		if f then
			f:ClearAllPoints()
			f:Point("TOPLEFT", _G["RR_RollerPos"..i], "TOPRIGHT", -15, -1)
			f:Point("BOTTOMRIGHT", _G["RR_Rolled"..i], "BOTTOMLEFT", 45, -1)

			local highlight = f:GetHighlightTexture()
			if highlight then
				highlight:SetTexture(E.Media.Textures.Highlight)
				highlight:SetVertexColor(0.9, 0.9, 0.9, 0.35)
			end
		end
	end

	if E.private.general.replaceBlizzFonts and GetLocale() ~= "zhCN" then
		local fontTemplate = RR_Roller1.FontTemplate
		local function updateFont(self, font, size, flag)
			self.SetFont = nil
			fontTemplate(self, nil, nil, flag)
			self.SetFont = updateFont
		end

		for i = 1, 5 do
			_G["RR_Roller"..i].SetFont = updateFont
		end
	end
end

-- Loot Tracker window (RaidRoll_LootTracker)
local function SkinLootFrame()
	-- Built by RR_SetupLootFrame(); nothing to do until it has run
	if not _G.RR_Loot_LinkLootButton or not _G.RaidRoll_Loot_Slider_ID then return end
	if RR_LOOT_FRAME.customSkinsSkinned then return end
	RR_LOOT_FRAME.customSkinsSkinned = true

	RR_LOOT_FRAME:SetTemplate("Transparent")

	S:HandleSliderFrame(RaidRoll_Loot_Slider_ID)

	S:HandleButton(RR_Loot_LinkLootButton)
	S:HandleButton(RR_Loot_ButtonClear)
	S:HandleButton(RR_Loot_ButtonFirst)
	S:HandleButton(RR_Loot_ButtonPrev)
	S:HandleButton(RR_Loot_ButtonNext)
	S:HandleButton(RR_Loot_ButtonLast)

	-- Style only. RR_Loot_Display_Refresh() decides which of these are shown (empty slots and
	-- disabled M3 / "Other" stay hidden), so no Show() here: that is what caused the LootTracker errors.
	-- RR_Loot_RaidRollButton_1..4 only exist in the original RaidRoll; RaidRollRevised removed them.
	for i = 1, 4 do
		HandleButtonIfExists(_G["RR_Loot_Announce_1_Button_"..i])
		HandleButtonIfExists(_G["RR_Loot_Announce_2_Button_"..i])
		HandleButtonIfExists(_G["RR_Loot_Announce_3_Button_"..i])
		HandleButtonIfExists(_G["RR_Loot_RaidRollButton_"..i])
	end

	-- RaidRollRevised: roll time box next to "Clear Data"
	local rollTimeBox = _G.RR_Loot_RollTimeBox
	if rollTimeBox then
		S:HandleEditBox(rollTimeBox)
	end

	-- RaidRollRevised: gear icon button that opens the Loot Window options
	local optionsButton = _G.RR_Loot_OptionsButton
	if optionsButton and not optionsButton.backdrop and optionsButton.CreateBackdrop then
		optionsButton:CreateBackdrop("Default")
		local normal, pushed = optionsButton:GetNormalTexture(), optionsButton:GetPushedTexture()
		if normal then
			normal:SetTexCoord(unpack(E.TexCoords))
			normal:SetInside(optionsButton.backdrop)
		end
		if pushed then
			pushed:SetTexCoord(unpack(E.TexCoords))
			pushed:SetInside(optionsButton.backdrop)
		end
		optionsButton:StyleButton()
	end

	for i = 1, RR_LOOT_FRAME:GetNumChildren() do
		local child = select(i, RR_LOOT_FRAME:GetChildren())
		if child and child:IsObjectType("Button") and child:GetName() == "Close_Button" then
			S:HandleCloseButton(child)
			break
		end
	end
end

local function LoadRollSkin()
	if _G.RR_NAME_FRAME then
		SkinRollFrame()
	elseif type(_G.RR_ExtraFrame_Options) == "function" then
		-- Frames not built yet (VARIABLES_LOADED hasn't fired). RR_ExtraFrame_Options() creates the roll
		-- frame's widgets and runs before the Loot Tracker reuses the "RaidRoll_OptionButton" name.
		hooksecurefunc("RR_ExtraFrame_Options", SkinRollFrame)
	end
end

local function LoadLootSkin()
	if _G.RR_Loot_LinkLootButton then
		SkinLootFrame()
	elseif type(_G.RR_SetupLootFrame) == "function" then
		hooksecurefunc("RR_SetupLootFrame", SkinLootFrame)
	end
end

-- AddOnSkins' original RaidRoll skin functions, used when "Raid Roll (fix)" is off
local events = E.callbacks and E.callbacks.events
local originalRollSkin = events and events["RaidRoll"] and events["RaidRoll"][E]
local originalLootSkin = events and events["RaidRoll_LootTracker"] and events["RaidRoll_LootTracker"][E]

local function UseFix()
	local db = E.private and E.private.addOnSkins
	if not db or not db.RaidRoll then return nil end

	-- AddOnSkins' original errors against RaidRollRevised (raidRoll.lua:98), so the fix is always used there
	local forced = db.RaidRollFix == false and IsRaidRollRevised()

	if db.RaidRollFix ~= false or forced then
		-- Show the "replaces AddOnSkins' version" note in the ElvUI_CustomSkins options section
		if E.CustomSkins and E.CustomSkins.SetOverrideActive then
			E.CustomSkins:SetOverrideActive("RaidRollFix", "Raid Roll (fix)", "RaidRoll",
				forced and "always used with RaidRollRevised (ElvUI_AddOnSkins' original skin errors with it)" or nil)
		end
		return true
	end
	return false
end

local function OnRaidRoll(...)
	local fix = UseFix()
	if fix then
		LoadRollSkin()
	elseif fix == false and type(originalRollSkin) == "function" then
		originalRollSkin(...)
	end
end

local function OnRaidRollLootTracker(...)
	local fix = UseFix()
	if fix then
		LoadLootSkin()
	elseif fix == false and type(originalLootSkin) == "function" then
		originalLootSkin(...)
	end
end

-- Take over both callbacks from ElvUI_AddOnSkins.
-- Registering for the same (event, E) pair overwrites AddOnSkins' entry. Don't call E.UnregisterCallback(E, ...):
-- CallbackHandler refuses to unregister when self is the owning object (E) and throws "bad 'self'".
E.RegisterCallback(E, "RaidRoll", OnRaidRoll)
E.RegisterCallback(E, "RaidRoll_LootTracker", OnRaidRollLootTracker)

-- Marker for troubleshooting: /run print(ElvUI[1].CustomSkins.raidRollFixHooked)
if E.CustomSkins then
	E.CustomSkins.raidRollFixHooked = (originalRollSkin and originalLootSkin) and "replaced AddOnSkins"
		or "hooked (AddOnSkins callback not found)"
end
