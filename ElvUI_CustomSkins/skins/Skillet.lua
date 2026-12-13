local E, L, V, P, G = unpack(ElvUI)
local function Mark(text)
	if E.CustomSkins then E.CustomSkins.skilletFixHooked = text end
end
Mark("file started")
local S = E:GetModule("Skins")
local AS = E:GetModule("AddOnSkins", true)
if not AS then Mark("stopped: AddOnSkins module not found") return end

-- Fixed Waterfall-1.0 library skin for Skillet (Skillet's options window and its tree/panes/controls).
-- Replaces ElvUI_AddOnSkins' Waterfall skin (Skins\Libs.lua, SkinWaterfall), which goes wrong with Skillet 1.13:
--   "Libs.lua:795 / 802: attempt to call method 'Point' (a nil value)"
--       Waterfall's tree view and main pane are Lua wrapper objects, not frames; they have SetPoint (passed through
--       to their .frame) but not ElvUI's Point().
--   "Libs.lua:872: attempt to index field 'backdrop' (a nil value)" (then Waterfall's "upvalue 'currentframe'" error)
--   and an options window that isn't skinned at all
--       AddOnSkins only skins Waterfall objects in their "init" hooks, i.e. when an object is first created.
--       Skillet opens its options window once at login (Skillet.lua, OnEnable), and that can happen before ElvUI has
--       run the skins. Waterfall keeps every window, pane and control it creates and reuses them, so those objects
--       are never skinned, and AddOnSkins' checkbox hook then finds no backdrop.
--
-- This version gives everything the same look as AddOnSkins' skin, but skins each object the first time Waterfall
-- shows or (re)uses it (window Show, control/tree line SetParent, checkbox UpdateTexture) as well as in "init".
-- Every object is skinned once (flag on the object), so reused objects aren't skinned twice.
--
-- How the override works: AddOnSkins' Skillet skin calls AS:SkinLibrary("Waterfall-1.0"), which looks up
-- AS.libSkins["Waterfall-1.0"].func at that moment. This file (which loads after AddOnSkins, see Dependencies in
-- the .toc) puts its own function there:
--   AddOnSkins "Skillet" off                  -> nothing is skinned (AddOnSkins never calls SkinLibrary)
--   "Skillet" on, "Skillet (fix)" on          -> this skin runs
--   "Skillet" on, "Skillet (fix)" off         -> AddOnSkins' original Waterfall skin runs, unchanged (with its errors)
--
-- On/off: "Skillet (fix)" checkbox in the ElvUI_CustomSkins section (option key "SkilletFix"). It can only be
-- toggled while AddOnSkins' "Skillet" checkbox is on.
--
-- Tested against: Skillet 1.13 r167 (Waterfall-1.0 r90130), ElvUI_AddOnSkins 1.06.

if not AS:IsAddonLODorEnabled("Skillet") then Mark("stopped: AddOnSkins says Skillet isn't installed/enabled") return end

local entry = AS.libSkins and AS.libSkins["Waterfall-1.0"]
if not entry or type(entry.func) ~= "function" then
	Mark("stopped: AddOnSkins has no Waterfall-1.0 library skin (" .. type(AS.libSkins) .. ", " .. type(entry) .. ")")
	return
end
Mark("file reached the skin definitions")

-- ---------------------------------------------------------------------------
-- Border colour (ElvUI > AddOn Skins > ElvUI_CustomSkins > "Settings for" > Skillet)
-- ---------------------------------------------------------------------------
-- Applies to Skillet's options window (this skin) and to Skillet's own windows, which ElvUI_AddOnSkins' Skillet skin
-- styles (main window, shopping list, merchant window, info box). "elvui" leaves ElvUI's border colour alone.
-- The values below are the defaults until something is picked in the menu.
local BORDER_MODE = "elvui"
local BORDER_R, BORDER_G, BORDER_B = 0.7, 0.7, 0.7 -- the "custom" colour (light gray)
-- true = every recipe category starts collapsed when you open a profession or switch to another one
local START_COLLAPSED = false

local CS = E.CustomSkins
if CS and CS.RegisterSettings then
	CS:RegisterSettings("Skillet", {
		label = "Skillet", addon = "Skillet",
		border = { mode = BORDER_MODE, r = BORDER_R, g = BORDER_G, b = BORDER_B },
		options = {
			{ key = "startCollapsed", type = "toggle", name = "Start collapsed",
				desc = "Collapse every recipe category when you open a profession or switch to another one.",
				default = START_COLLAPSED },
		},
	})
end

local function Mode()
	if CS and CS.GetBorder then return (CS:GetBorder("Skillet")) end
	local m = string.lower(tostring(BORDER_MODE))
	if m ~= "class" and m ~= "elvui" then m = "custom" end
	return m
end

local function GetBorderColor()
	local mode, r, g, b = "custom", BORDER_R, BORDER_G, BORDER_B
	if CS and CS.GetBorder then mode, r, g, b = CS:GetBorder("Skillet") end
	if mode == "class" then
		local c = RAID_CLASS_COLORS[E.myclass or select(2, UnitClass("player"))]
		if c then return c.r, c.g, c.b end
	end
	return r, g, b
end

local function ColorBorder(frame)
	if not frame or not frame.SetBackdropBorderColor then return end
	if Mode() == "elvui" then return end
	frame:SetBackdropBorderColor(GetBorderColor())
end

-- ElvUI puts a button's border back to its own colour when the mouse leaves it; re-apply ours after that
local function ButtonOnLeave(self)
	ColorBorder(self.backdrop or self)
end

-- Recolours every frame ElvUI has skinned (SetTemplate / CreateBackdrop) in a frame and its children
local function RecolorTree(frame, depth)
	if not frame or Mode() == "elvui" then return end
	depth = depth or 6
	if frame.template then ColorBorder(frame) end
	if frame.backdrop and frame.backdrop.template then ColorBorder(frame.backdrop) end
	if (frame.template or frame.backdrop) and frame.HookScript and frame.IsObjectType
		and frame:IsObjectType("Button") and not frame.customSkinsBorderHooked then
		frame.customSkinsBorderHooked = true
		frame:HookScript("OnLeave", ButtonOnLeave)
	end
	if depth > 0 and frame.GetChildren then
		local children = { frame:GetChildren() }
		for i = 1, #children do
			RecolorTree(children[i], depth - 1)
		end
	end
end

local originalSkinWaterfall = entry.func

local _G = _G
local unpack = unpack
local hooksecurefunc = hooksecurefunc

local dropdownArrowColor = { 1, 0.8, 0 } -- same as AddOnSkins

-- ---------------------------------------------------------------------------
-- Skins per Waterfall class (same look as AddOnSkins' SkinWaterfall)
-- ---------------------------------------------------------------------------
local function Once(obj)
	if not obj or not obj.frame or obj.customSkinsSkinned then return false end
	obj.customSkinsSkinned = true
	return true
end

local function AnchorTree(self)
	-- the tree view is a wrapper object: SetPoint (not Point) passes through to its frame
	self.treeview:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 8, -33)
	self.treeview:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", 8, 8)
end

local function SkinPane(self)
	if not Once(self) then return end
	self.frame:SetTemplate("Transparent")

	if self.titlebar then self.titlebar:SetDrawLayer("ARTWORK") end
	if self.titlebar2 then self.titlebar2:SetDrawLayer("ARTWORK") end

	if self.scrollbar then S:HandleScrollBar(self.scrollbar) end
end

local function SkinTreeView(self)
	if not Once(self) then return end
	self.frame:SetTemplate("Transparent")

	if self.scrollbar then S:HandleScrollBar(self.scrollbar) end

	if self.sizer then
		self.sizer:ClearAllPoints()
		self.sizer:Point("TOPLEFT", self.frame, "TOPRIGHT", -2, 0)
		self.sizer:Point("BOTTOMLEFT", self.frame, "BOTTOMRIGHT", -2, 0)
	end
end

local function SkinFrame(self)
	if not Once(self) then return end
	self.frame:SetTemplate("Transparent")

	self.titlebar:SetDrawLayer("ARTWORK")
	self.titlebar2:SetDrawLayer("ARTWORK")

	self.titlebar:Point("TOPLEFT", self.frame, "TOPLEFT", 4, -4)
	self.titlebar:Point("TOPRIGHT", self.frame, "TOPRIGHT", -4, -4)

	S:HandleCloseButton(self.closebutton)
	self.closebutton:SetPoint("TOPRIGHT", 0, 0)

	if self.treeview then
		AnchorTree(self)
		SkinTreeView(self.treeview)
	end
	if self.mainpane then
		self.mainpane:SetPoint("TOPLEFT", self.treeview.frame, "TOPRIGHT", 3, 0)
		self.mainpane:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -8, 8)
		SkinPane(self.mainpane)
	end
end

local function SkinTreeLine(self)
	if not Once(self) then return end
	if self.expand then S:HandleCollapseExpandButton(self.expand) end
end

local function SkinTreeSection(self)
	if not Once(self) then return end
	self.frame:SetTemplate("Transparent")

	self.titlebar:SetDrawLayer("ARTWORK")
	self.titlebar2:SetDrawLayer("ARTWORK")

	self.titlebar:Point("TOPLEFT", self.frame, "TOPLEFT", 4, -4)
	self.titlebar:Point("TOPRIGHT", self.frame, "TOPRIGHT", -4, -4)

	S:HandleCloseButton(self.closebutton)
	self.closebutton:SetPoint("TOPRIGHT", 0, 0)
end

local function SkinColorSwatch(self)
	if not Once(self) then return end
	self.frame:CreateBackdrop("Default")
	self.frame.backdrop:SetOutside(self.colorSwatch)

	self.colorSwatch:SetTexture(nil)
	self.colorSwatch:Size(18)

	self.colorSwatch.texture:SetParent(self.frame.backdrop)
	self.colorSwatch.texture:SetInside()

	self.text:Point("LEFT", self.colorSwatch, "RIGHT", 4, 0)
	self.text.SetPoint = E.noop
end

local function SkinCheckBox(self)
	if not Once(self) then return end
	self.frame:CreateBackdrop("Default")
	self.frame.backdrop:SetOutside(self.checkbg)

	self.checkbg:Hide()
	self.checkbg:Size(18)

	self.check:SetParent(self.frame.backdrop)
	self.check:SetAllPoints()

	self.text:Point("LEFT", self.check, "RIGHT", 3, 0)
	self.text.SetPoint = E.noop
end

local function CheckBoxUpdateTexture(self)
	if not self.customSkinsSkinned then
		SkinCheckBox(self)
		if self.frame then RecolorTree(self.frame, 2) end
	end
	local backdrop = self.frame and self.frame.backdrop
	if not backdrop then return end
	if self.isRadio then
		backdrop:Hide()
		self.checkbg:Show()
	else
		backdrop:Show()
		self.checkbg:Hide()
	end
end

local function SkinDragLink(self)
	if not Once(self) then return end
	self.frame:CreateBackdrop("Default")
	self.frame.backdrop:ClearAllPoints()
	self.frame.backdrop:SetPoint("LEFT")
	self.frame.backdrop:Width(self.iconWidth or WaterfallDragLink.defaultIconSize)
	self.frame.backdrop:Height(self.iconHeight or WaterfallDragLink.defaultIconSize)

	self.linkIcon:SetParent(self.frame.backdrop)
	self.linkIcon:SetInside()
	self.linkIcon:SetTexCoord(unpack(E.TexCoords))
end

local function SkinButton(self)
	if not Once(self) then return end
	S:HandleButton(self.frame)
end

local function SkinKeybinding(self)
	if not Once(self) then return end
	S:HandleButton(self.frame)
	self.msgframe:SetTemplate("Transparent")
end

local function SkinSlider(self)
	if not Once(self) then return end
	S:HandleSliderFrame(self.slider)
end

local function SkinTextBox(self)
	if not Once(self) then return end
	self.frame:Height(22)
	self.frame:SetTemplate("Default")
end

local function SkinDropdown(self)
	if not Once(self) then return end
	self.editbox:SetTemplate("Default")

	self.frame:Size(200, 20)
	self.frame.SetWidth = E.noop

	S:HandleNextPrevButton(self.button, "down", dropdownArrowColor)
	self.button:Size(16)
	self.button:Point("RIGHT", self.frame, "RIGHT", -22, 0)

	self.pullout:SetTemplate("Default")
end

-- class global name -> skin function
local CLASS_SKINS = {
	WaterfallFrame = SkinFrame,
	WaterfallPane = SkinPane,
	WaterfallTreeView = SkinTreeView,
	WaterfallTreeLine = SkinTreeLine,
	WaterfallTreeSection = SkinTreeSection,
	WaterfallColorSwatch = SkinColorSwatch,
	WaterfallCheckBox = SkinCheckBox,
	WaterfallDragLink = SkinDragLink,
	WaterfallButton = SkinButton,
	WaterfallKeybinding = SkinKeybinding,
	WaterfallSlider = SkinSlider,
	WaterfallTextBox = SkinTextBox,
	WaterfallDropdown = SkinDropdown,
}

-- Each skin function also applies the Skillet border colour to what it styled
for className, fn in pairs(CLASS_SKINS) do
	CLASS_SKINS[className] = function(self, ...)
		fn(self, ...)
		if self and self.frame then RecolorTree(self.frame, 3) end
	end
end
SkinFrame = CLASS_SKINS.WaterfallFrame
SkinTreeLine = CLASS_SKINS.WaterfallTreeLine
SkinTreeSection = CLASS_SKINS.WaterfallTreeSection

-- Skins a control by its class (used when Waterfall puts a control into a pane)
local skinByClass = {}
local function SkinAnyControl(self)
	local fn = self and self.class and skinByClass[self.class]
	if fn then
		local ok, err = pcall(fn, self)
		if not ok then geterrorhandler()(err) end
	end
end

-- ---------------------------------------------------------------------------
-- The replacement for AddOnSkins' SkinWaterfall
-- ---------------------------------------------------------------------------
local function SkinWaterfallFixed()
	for className, fn in pairs(CLASS_SKINS) do
		local class = _G[className]
		if class and class.prototype then
			skinByClass[class] = fn
			-- new objects
			hooksecurefunc(class.prototype, "init", fn)
		end
	end

	-- reused / already existing objects:
	-- windows when they are shown (Waterfall:Open always calls frame:Show())
	hooksecurefunc(WaterfallFrame.prototype, "Show", SkinFrame)
	-- AddOnSkins replaces ReAnchorTree; here the tree is re-anchored right after Waterfall's own anchoring
	hooksecurefunc(WaterfallFrame.prototype, "ReAnchorTree", function(self)
		if self.customSkinsSkinned then AnchorTree(self) end
	end)
	-- controls when a pane takes them (WaterfallPane:AddControl -> control:SetParent)
	local controlBase = WaterfallCheckBox.super and WaterfallCheckBox.super.prototype
	if controlBase and type(controlBase.SetParent) == "function" then
		hooksecurefunc(controlBase, "SetParent", SkinAnyControl)
	end
	-- tree lines / sections when the tree view takes them
	hooksecurefunc(WaterfallTreeLine.prototype, "SetParent", SkinTreeLine)
	hooksecurefunc(WaterfallTreeSection.prototype, "SetParent", SkinTreeSection)
	-- checkboxes refresh before they are put into a pane, so they are skinned here too
	hooksecurefunc(WaterfallCheckBox.prototype, "UpdateTexture", CheckBoxUpdateTexture)

	-- a window that is open right now (e.g. Skillet's login window, if it was built before the skins ran)
	local lib = AceLibrary and AceLibrary:HasInstance("Waterfall-1.0") and AceLibrary("Waterfall-1.0")
	if lib and lib.registry then
		for _, info in pairs(lib.registry) do
			if info.frame then
				SkinFrame(info.frame)
				local pane = info.frame.mainpane
				if pane and pane.controls then
					for _, control in ipairs(pane.controls) do
						SkinAnyControl(control)
						if control.class == WaterfallCheckBox then CheckBoxUpdateTexture(control) end
					end
				end
			end
		end
	end

	return true
end

entry.func = function(...)
	local db = E.private and E.private.addOnSkins
	if db and db.SkilletFix == false then
		Mark("ran AddOnSkins' original skin (Skillet (fix) is unchecked)")
		return originalSkinWaterfall(...)
	end
	local missing = {}
	for _, name in ipairs({ "WaterfallFrame", "WaterfallCheckBox", "WaterfallTreeLine", "WaterfallTreeSection" }) do
		if not _G[name] then missing[#missing + 1] = name end
	end
	if #missing > 0 then
		Mark("ran AddOnSkins' original skin (missing: " .. table.concat(missing, ", ") .. ")")
		return originalSkinWaterfall(...)
	end

	-- Show the "replaces AddOnSkins' version" note in the ElvUI_CustomSkins options section
	if E.CustomSkins and E.CustomSkins.SetOverrideActive then
		E.CustomSkins:SetOverrideActive("SkilletFix", "Skillet (fix)", "Skillet")
	end
	Mark("running fixed skin...")
	local result = SkinWaterfallFixed()
	Mark("fixed skin applied")
	return result
end

-- ---------------------------------------------------------------------------
-- Border colour for Skillet's own windows (styled by ElvUI_AddOnSkins' Skillet skin)
-- ---------------------------------------------------------------------------
-- AddOnSkins registers its Skillet skin with S:AddCallbackForAddon("Skillet", "Skillet", func), stored with
-- E.RegisterCallback(E, "Skillet", func). Registering for the same (event, E) pair replaces it; the replacement runs
-- AddOnSkins' function unchanged and then applies the border colour.
local SKILLET_WINDOWS = {
	"SkilletFrame", "SkilletShoppingList", "SkilletShoppingListParent", "SkilletMerchantBuyFrame",
	"SkilletInfoBoxFrame", "SkilletRecipeNotesFrame",
}

local function RecolorSkilletWindows()
	if Mode() == "elvui" then return end
	for _, name in ipairs(SKILLET_WINDOWS) do
		local frame = _G[name]
		if frame then
			RecolorTree(frame, 8)
			-- windows build some of their parts the first time they are shown
			if frame.HookScript and not frame.customSkinsShowHooked then
				frame.customSkinsShowHooked = true
				frame:HookScript("OnShow", function(f) RecolorTree(f, 8) end)
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- "Collapse all" / "Expand all" button and the "Start collapsed" option
-- ---------------------------------------------------------------------------
-- Skillet keeps the collapsed categories in Skillet.headerCollapsedState[categoryName] and empties it whenever a
-- profession is selected (Skillet:SetSelectedTrade), which is why every category opens expanded.
local COLLAPSE_TEXT, EXPAND_TEXT = "Collapse all", "Expand all"
-- Row above the recipe list: [+/- Collapse all] [ ] Hide uncraftable [ ] Hide trivial
local ROW_GAP = 10       -- space between the button, "Hide uncraftable" and "Hide trivial"
local ICON_WIDTH = 22    -- the +/- icon and the space before its text
local collapseButton
local refreshing = false
local pendingCollapse = false

local function GetHeaders()
	local headers = {}
	local Skillet = _G.Skillet
	if not Skillet or not Skillet.currentTrade then return headers end
	local count = Skillet:GetNumTradeSkills() or 0
	for i = 1, count do
		local name, kind = Skillet:GetTradeSkillInfo(i)
		if kind == "header" and name then headers[#headers + 1] = name end
	end
	return headers
end

local function AllCollapsed(headers)
	local state = _G.Skillet and _G.Skillet.headerCollapsedState
	if not state or #headers == 0 then return false end
	for _, name in ipairs(headers) do
		if not state[name] then return false end
	end
	return true
end

local function UpdateCollapseButton()
	if not collapseButton then return end
	local headers = GetHeaders()
	if #headers == 0 then collapseButton:Hide() return end
	collapseButton:Show()
	if AllCollapsed(headers) then
		collapseButton:SetNormalTexture("Interface\\Buttons\\UI-PlusButton-Up")
		collapseButton.label:SetText(EXPAND_TEXT)
	else
		collapseButton:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-Up")
		collapseButton.label:SetText(COLLAPSE_TEXT)
	end
end

-- Text width of a font string for a given text (fallback when the font isn't measurable yet)
local function TextWidth(fontString, text, fallback)
	if not fontString or not fontString.GetStringWidth then return fallback end
	local old = fontString:GetText()
	if text then fontString:SetText(text) end
	local w = fontString:GetStringWidth()
	if text then fontString:SetText(old) end
	if type(w) ~= "number" or w <= 0 then return fallback end
	return w
end

-- Lays out the row: the button (as wide as its longest text), then "Hide uncraftable", then "Hide trivial"
local function LayoutRow()
	local parent = _G.SkilletSkillListParent
	if not collapseButton or not parent then return end

	local label = collapseButton.label
	local textWidth = math.max(TextWidth(label, COLLAPSE_TEXT, 60), TextWidth(label, EXPAND_TEXT, 60))
	local buttonWidth = ICON_WIDTH + math.ceil(textWidth) + 2
	collapseButton:SetWidth(buttonWidth)
	collapseButton:ClearAllPoints()
	collapseButton:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", 0, 2)

	local x = buttonWidth + ROW_GAP
	for _, name in ipairs({ "SkilletHideUncraftableRecipes", "SkilletHideTrivialRecipes" }) do
		local check = _G[name]
		if check then
			check:ClearAllPoints()
			check:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", x, 0)
			local boxWidth = (check.GetWidth and check:GetWidth()) or 20
			if not boxWidth or boxWidth <= 0 then boxWidth = 20 end
			x = x + boxWidth + math.ceil(TextWidth(_G[name .. "Text"], nil, 85)) + ROW_GAP
		end
	end
end

-- collapse (true) or expand (false) every category of the open profession; false when there are none yet
local function SetAllCollapsed(collapsed)
	local Skillet = _G.Skillet
	local headers = GetHeaders()
	if not Skillet or #headers == 0 then return false end
	Skillet.headerCollapsedState = Skillet.headerCollapsedState or {}
	for _, name in ipairs(headers) do
		Skillet.headerCollapsedState[name] = collapsed
	end
	refreshing = true
	Skillet:UpdateTradeSkillWindow()
	refreshing = false
	UpdateCollapseButton()
	return true
end

local function CreateCollapseButton()
	local parent = _G.SkilletSkillListParent
	if collapseButton or not parent then return end

	local button = CreateFrame("Button", "SkilletCustomSkinsCollapseAllButton", _G.SkilletFrame)
	button:SetSize(90, 18)
	button:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-Up")
	button:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
	button:SetDisabledTexture("Interface\\Buttons\\UI-MinusButton-Disabled") -- ElvUI's styling below expects all three
	button:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
	-- same look as Skillet's category buttons (AddOnSkins skins those with HandleCollapseExpandButton)
	S:HandleCollapseExpandButton(button, "auto")

	local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("LEFT", button, "LEFT", 22, 0)
	label:SetText(COLLAPSE_TEXT)
	button.label = label

	button:SetScript("OnClick", function()
		SetAllCollapsed(not AllCollapsed(GetHeaders()))
	end)

	collapseButton = button
	UpdateCollapseButton()
	LayoutRow()
	-- text sizes can only be measured once the fonts are ready, so lay the row out again when the window opens
	if _G.SkilletFrame and _G.SkilletFrame.HookScript then
		_G.SkilletFrame:HookScript("OnShow", LayoutRow)
	end
end

local function HookCollapse()
	local Skillet = _G.Skillet
	if not Skillet or Skillet.customSkinsCollapseHooked then return end
	Skillet.customSkinsCollapseHooked = true

	-- a profession was opened / switched: Skillet has just emptied the collapsed list
	hooksecurefunc(Skillet, "SetSelectedTrade", function()
		if CS and CS.Get and CS:Get("Skillet", "startCollapsed") then
			pendingCollapse = not SetAllCollapsed(true)
		end
		UpdateCollapseButton()
	end)

	-- every redraw of the recipe list: keep the button in step (and collapse once the recipes are known)
	hooksecurefunc(Skillet, "internal_UpdateTradeSkillWindow", function()
		if refreshing then return end
		if pendingCollapse then
			pendingCollapse = not SetAllCollapsed(true)
		end
		UpdateCollapseButton()
	end)
end

local skilletEvents = E.callbacks and E.callbacks.events
local originalSkilletSkin = skilletEvents and skilletEvents["Skillet"] and skilletEvents["Skillet"][E]
if type(originalSkilletSkin) == "function" then
	E.RegisterCallback(E, "Skillet", function(...)
		local ok, err = pcall(originalSkilletSkin, ...)
		if not ok then geterrorhandler()(err) end
		RecolorSkilletWindows()
		-- "Collapse all" button / "Start collapsed" (only while AddOnSkins' Skillet skin is on)
		local db = E.private and E.private.addOnSkins
		if not db or db.Skillet ~= false then
			local ok2, err2 = pcall(function()
				HookCollapse()
				CreateCollapseButton()
			end)
			if not ok2 then geterrorhandler()(err2) end
		end
		-- the inventory info box is created later; AddOnSkins skins it in this same hook
		if _G.Skillet and _G.Skillet.ShowInventoryInfoPopup then
			hooksecurefunc(_G.Skillet, "ShowInventoryInfoPopup", function()
				RecolorTree(_G.SkilletInfoBoxFrame, 8)
			end)
		end
	end)
end

-- Marker for troubleshooting: /run print(ElvUI[1].CustomSkins.skilletFixHooked)
if E.CustomSkins then
	E.CustomSkins.skilletFixHooked = "file loaded, waiting for AddOnSkins to skin Skillet"
end
