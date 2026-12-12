-- ElvUI_AddOnSkins skin for Mail Outbox 1.0.3 (WoW 3.3.5, the 3.3.5a rewrite)
-- Same loading style as MarketWatcher.lua / EnhancedStackSplit.lua: self-contained, own events.
--
-- What it skins:
--   * the "History" tab the addon adds next to Inbox / Send Mail  (MailOutboxMailFrameTab)
--   * the history window (an AceGUI "Frame": backdrop, header plate, status bar, Close button)
--   * the sent-mail table inside it (lib-st ScrollingTable: backdrop, header row, scroll bar,
--     row hover colour)
--
-- How the window is found: the history window and its table are local to the addon and are only
-- built the first time the history is opened. The skin wraps lib-st's CreateST and recognises
-- Mail Outbox's table by its columns ("Date/time" ... "List"); every other addon's lib-st tables
-- are passed through untouched.

local E, L, V, P, G = unpack(ElvUI)
local S = E:GetModule("Skins")

MailOutbox_SkinLoaded = true -- debug flag: file was loaded

-- ---------------------------------------------------------------------------
-- Options
-- ---------------------------------------------------------------------------
-- Border colour:
--   "class"  = your class colour
--   "custom" = one solid colour that you choose (BORDER_R/G/B below)
--   "elvui"  = leave the borders to ElvUI / ElvUI_AddOnSkins (their default colours)
local BORDER_MODE = "elvui"
local BORDER_R, BORDER_G, BORDER_B = 0.7, 0.7, 0.7  -- the "custom" colour (light gray)

-- History window background: "Transparent" (ElvUI's see-through style) or "Default" (solid)
local WINDOW_TEMPLATE = "Transparent"

-- Colour of a table row while the mouse is over it (r, g, b, a).
-- nil = ElvUI's value colour (the same colour ElvUI uses for highlights) at 30% opacity.
local ROW_HIGHLIGHT = nil

-- Colour of the column titles (Date/time, From, Recipient ...)
local HEADER_TEXT_COLOR = { 1, 0.82, 0 }

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
local function IsSkinEnabled()
	local db = E.private and E.private.addOnSkins
	return not (db and db.MailOutbox == false)
end

local MODE = string.lower(tostring(BORDER_MODE))
if MODE ~= "custom" and MODE ~= "elvui" then MODE = "class" end

local function GetBorderColor()
	if MODE == "custom" then
		return BORDER_R, BORDER_G, BORDER_B
	elseif MODE == "elvui" then
		local c = E.media and E.media.bordercolor
		if c then return c[1], c[2], c[3] end
	end
	local c = RAID_CLASS_COLORS[E.myclass or select(2, UnitClass("player"))]
	if c then return c.r, c.g, c.b end
	return 1, 0.82, 0
end

-- In "elvui" mode the skin does not recolour anything: ElvUI's own border colour stays
local function ColorBorder(frame)
	if MODE == "elvui" then return end
	if not frame or not frame.SetBackdropBorderColor then return end
	frame:SetBackdropBorderColor(GetBorderColor())
end

-- ElvUI buttons reset their border colour on mouse leave, so re-apply it
local function ColorBorderPersistent(frame)
	if MODE == "elvui" or not frame then return end
	ColorBorder(frame)
	if not frame.moBorderHooked then
		frame.moBorderHooked = true
		frame:HookScript("OnLeave", ColorBorder)
		frame:HookScript("OnShow", ColorBorder)
	end
end

local function SkinButton(btn)
	if not btn or btn.moSkinned then return end
	btn.moSkinned = true
	if not btn.template then S:HandleButton(btn) end
	ColorBorderPersistent(btn)
end

-- ---------------------------------------------------------------------------
-- 1) "History" tab on the mailbox
-- ---------------------------------------------------------------------------
-- Blizzard tab art pieces (CharacterFrameTabButtonTemplate)
local TAB_PARTS = {
	"Left", "Middle", "Right",
	"LeftDisabled", "MiddleDisabled", "RightDisabled",
}

-- Makes the tab's box look exactly like ElvUI's Inbox / Send Mail tabs. This is done by hand
-- instead of only calling S:HandleTab, because S:HandleTab does nothing to a tab that already has
-- a box, and another plugin may have given this tab one with a different border.
local function StyleTabBox(tab)
	local name = tab:GetName()
	for _, part in ipairs(TAB_PARTS) do
		local tex = name and _G[name .. part]
		if tex then tex:SetTexture(nil) end
	end
	local hl = tab.GetHighlightTexture and tab:GetHighlightTexture()
	if hl then hl:SetTexture(nil) end

	if not tab.backdrop then
		if S.HandleTab then S:HandleTab(tab) end
		if not tab.backdrop then tab:CreateBackdrop() end
	end

	local bd = tab.backdrop
	bd:SetTemplate("Default")
	bd:ClearAllPoints()
	bd:Point("TOPLEFT", 10, E.PixelMode and -1 or -3)
	bd:Point("BOTTOMRIGHT", -10, 3)
	tab:SetHitRectInsets(10, 10, E.PixelMode and 1 or 3, 3)

	-- same border colour as the Inbox tab (unless BORDER_MODE picks one)
	local ref = _G.MailFrameTab1 and _G.MailFrameTab1.backdrop
	if MODE == "elvui" and ref and ref.GetBackdropBorderColor then
		bd:SetBackdropBorderColor(ref:GetBackdropBorderColor())
	else
		ColorBorder(bd)
	end
end

local function SkinMailTab()
	local tab = _G.MailOutboxMailFrameTab
	if not tab then return end

	-- re-applied every time the mailbox opens, in case another addon restyles the tab later
	StyleTabBox(tab)
	if tab.moSkinned then return end
	tab.moSkinned = true

	if MODE ~= "elvui" and not tab.backdrop.moBorderHooked then
		ColorBorderPersistent(tab.backdrop)
	end

	-- The addon anchors the tab with Blizzard's spacing (-8). Use the same spacing ElvUI uses
	-- between Inbox and Send Mail instead, so the three tabs line up evenly.
	local tab1, tab2 = _G.MailFrameTab1, _G.MailFrameTab2
	if tab1 and tab2 then
		local point, rel, relPoint, x, y = tab2:GetPoint(1)
		if point and rel == tab1 then
			tab:ClearAllPoints()
			tab:SetPoint(point, tab2, relPoint, x or 0, y or 0)
		end
	end
end

-- ---------------------------------------------------------------------------
-- 2) History window (AceGUI "Frame")
-- ---------------------------------------------------------------------------
local function SkinHistoryWindow(frame)
	if not frame or frame.moSkinned then return end
	frame.moSkinned = true
	local widget = frame.obj

	-- Blizzard dialog border -> ElvUI frame; drop the "Mail Outbox history" header plate art
	for _, region in ipairs({ frame:GetRegions() }) do
		if region:GetObjectType() == "Texture" then
			local tex = region:GetTexture()
			if type(tex) == "string" and tex:find("UI%-DialogBox%-Header") then
				region:SetTexture(nil)
				region:Hide()
			end
		end
	end
	frame:SetTemplate(WINDOW_TEMPLATE)
	ColorBorder(frame)

	-- title: inside the new border, at the top
	local titletext = widget and widget.titletext
	if titletext then
		titletext:ClearAllPoints()
		titletext:SetPoint("TOP", frame, "TOP", 0, -8)
	end

	-- status bar ("N sent mail(s) recorded")
	local statusbg = widget and widget.statustext and widget.statustext:GetParent()
	if statusbg and statusbg ~= frame then
		statusbg:SetTemplate("Default")
		ColorBorder(statusbg)
	end

	-- Close button (the only UIPanelButtonTemplate button on the window)
	for _, child in ipairs({ frame:GetChildren() }) do
		if child:IsObjectType("Button") and child ~= statusbg and child.GetText and child:GetText() == CLOSE then
			SkinButton(child)
		end
	end
end

-- ---------------------------------------------------------------------------
-- 3) Sent-mail table (lib-st ScrollingTable)
-- ---------------------------------------------------------------------------
local function ColorHeader(st)
	if not st.head or not st.head.cols then return end
	for _, col in ipairs(st.head.cols) do
		local fs = col:GetFontString()
		if fs then fs:SetTextColor(HEADER_TEXT_COLOR[1], HEADER_TEXT_COLOR[2], HEADER_TEXT_COLOR[3]) end
	end
end

local function SkinTable(st)
	local f = st and st.frame
	if not f or f.moSkinned then return end
	f.moSkinned = true
	local name = f:GetName()

	-- table body
	f:SetTemplate("Default")
	ColorBorder(f)

	-- lib-st draws its own scroll trough (dark strip + grey line); ElvUI's scroll bar replaces it
	for _, suffix in ipairs({ "ScrollTrough", "ScrollTroughBorder" }) do
		local trough = name and _G[name .. suffix]
		if trough then
			trough:Hide()
			trough.Show = E.noop
		end
	end
	local bar = name and _G[name .. "ScrollFrameScrollBar"]
	if bar and S.HandleScrollBar and not bar.moSkinned then
		bar.moSkinned = true
		S:HandleScrollBar(bar)
	end

	-- header row: one box across all columns, gold titles (lib-st resets them to white when
	-- the columns are rebuilt, so colour them again after that)
	if st.head then
		st.head:SetTemplate("Default")
		ColorBorder(st.head)
		ColorHeader(st)
		if type(st.SetDisplayCols) == "function" then
			hooksecurefunc(st, "SetDisplayCols", ColorHeader)
		end
	end

	-- Row hover colour. Set on this table only: lib-st's SetDefaultHighlight() writes into a
	-- table it shares with every other lib-st table, so it isn't used here.
	local c = ROW_HIGHLIGHT
	if not c then
		local v = (E.media and E.media.rgbvaluecolor) or { 1, 0.82, 0 }
		c = { v[1], v[2], v[3], 0.3 }
	end
	st.defaulthighlight = { r = c[1], g = c[2], b = c[3], a = c[4] or 0.3 }
end

-- Mail Outbox's table is the one with these columns
local function IsMailOutboxTable(cols)
	return type(cols) == "table" and #cols >= 8
		and type(cols[1]) == "table" and cols[1].name == "Date/time"
		and type(cols[3]) == "table" and cols[3].name == "Recipient"
		and type(cols[8]) == "table" and cols[8].name == "List"
end

local function OnTableCreated(st, cols, parent)
	if not IsSkinEnabled() or not IsMailOutboxTable(cols) then return end
	SkinTable(st)
	SkinHistoryWindow(parent or (st.frame and st.frame:GetParent()))
end

-- Wrap lib-st's CreateST once. The original runs unchanged; this only looks at the result.
local function HookScrollingTable()
	local lib = LibStub and LibStub("ScrollingTable", true)
	if not lib or lib.moSkinWrapped or type(lib.CreateST) ~= "function" then return end
	lib.moSkinWrapped = true

	local original = lib.CreateST
	lib.CreateST = function(self, cols, numRows, rowHeight, highlight, parent, ...)
		local st = original(self, cols, numRows, rowHeight, highlight, parent, ...)
		local ok, err = pcall(OnTableCreated, st, cols, parent)
		if not ok then
			DEFAULT_CHAT_FRAME:AddMessage("|cffffd100MailOutbox skin:|r " .. tostring(err))
		end
		return st
	end
end

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------
local function TrySkinTab()
	if IsSkinEnabled() then SkinMailTab() end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("MAIL_SHOW")
f:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" then
		-- lib-st arrives with Mail Outbox (or with an addon that loaded earlier)
		if arg1 == "MailOutbox" then HookScrollingTable() end
		return
	end
	HookScrollingTable()
	TrySkinTab() -- the tab is created when Mail Outbox enables (PLAYER_LOGIN)
end)

-- Mail Outbox may already be loaded (it is an optional dependency, so it loads first)
HookScrollingTable()
