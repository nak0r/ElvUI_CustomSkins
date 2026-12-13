local E, L, V, P, G = unpack(ElvUI)
local S = E:GetModule("Skins")
local AS = E:GetModule("AddOnSkins", true)
if not AS then return end

-- Fixed Auctioneer Suite skin.
-- Replaces ElvUI_AddOnSkins' own Auctioneer skin (Skins\Addons\auctioneerSuite.lua), whose scan progress bar
-- hook errors with Auctioneer 5.9.x: "auctioneerSuite.lua:599: attempt to call method 'SetTemplate' (a nil value)".
--
-- How the override works: AddOnSkins registers its skin with S:AddCallbackForAddon("Auc-Advanced", "Auc-Advanced", func),
-- which stores func with E.RegisterCallback(E, "Auc-Advanced", func). CallbackHandler keeps one function per
-- (event, owner) pair in E.callbacks.events. This file (which loads after AddOnSkins, see Dependencies in the .toc)
-- saves AddOnSkins' function and registers its own for the same pair, which replaces it. When ElvUI fires
-- "Auc-Advanced", the choice is made there:
--   AddOnSkins "AuctioneerSuite" off               -> nothing is skinned
--   "AuctioneerSuite" on, "Auctioneer (fix)" on    -> this fixed skin runs
--   "AuctioneerSuite" on, "Auctioneer (fix)" off   -> AddOnSkins' original skin runs, unchanged
-- AddOnSkins' separate Auc-Filter-Basic and Auc-Stat-Histogram skins are left as they are.
--
-- On/off: "Auctioneer (fix)" checkbox in the ElvUI_CustomSkins section (option key "AuctioneerFix"). It can only be
-- toggled while AddOnSkins' "AuctioneerSuite" checkbox is on.
--
-- Tested against: Auctioneer Suite 5.9.4960 (WhackyWallaby). Older 5.8.x builds keep working through the fallback below.

if not AS:IsAddonLODorEnabled("Auc-Advanced") then return end

-- Options
-- Moves Auctioneer's scan progress bars up by this many pixels so they don't cover the
-- "Configure" / "Close Sidebar" buttons below them. 0 keeps Auctioneer's own position.
local PROGRESSBAR_OFFSET_Y = 14

-- ---------------------------------------------------------------------------
-- ElvUI_CustomSkins settings
-- ---------------------------------------------------------------------------
-- The values above are the defaults. ElvUI > AddOn Skins > ElvUI_CustomSkins > "Settings for" can change
-- them in game (saved per character); the skin reads them when it runs.
local CS = E.CustomSkins
if CS and CS.RegisterSettings then
	CS:RegisterSettings("AuctioneerFix", {
		label = "Auctioneer (fix)", addon = "Auc-Advanced",
		options = {
			{ key = "progressBarOffset", type = "range", name = "Progress bar offset", min = 0, max = 40, step = 1,
				desc = "Moves Auctioneer's scan progress bars up by this many pixels so they don't cover the Configure / Close Sidebar buttons. 0 keeps Auctioneer's own position.",
				default = PROGRESSBAR_OFFSET_Y },
		},
	})
end
local function Opt(key, fallback)
	local v = CS and CS.Get and CS:Get("AuctioneerFix", key)
	if v == nil then return fallback end
	return v
end

local unpack = unpack
local hooksecurefunc = hooksecurefunc

-- Turns Auctioneer's inline coin icons ("1|T...UI-GoldIcon:0|t44|T...UI-SilverIcon:0|t49|T...UI-CopperIcon:0|t")
-- into ElvUI's coloured money text ("1g 44s 49c"). Icons sized to the font height land on fractional pixels under
-- ElvUI's UI scale and show thin lines/fringes at their edges; plain text doesn't.
local COIN_UNITS = { Gold = 10000, Silver = 100, Copper = 1 }
local function ConvertCoinIcons(text)
	if type(text) ~= "string" or not text:find("|T", 1, true) then return text end

	local found
	-- each coin tag -> "\001<copper>\002"
	for coin, unit in pairs(COIN_UNITS) do
		text = text:gsub("(%d+)|T[^|]-" .. coin .. "Icon[^|]*|t", function(n)
			found = true
			return "\001" .. (tonumber(n) * unit) .. "\002"
		end)
	end
	if not found then return text end

	-- merge neighbouring coins of the same amount (gold + silver + copper) into one total
	local merged
	repeat
		text, merged = text:gsub("\001(%d+)\002\001(%d+)\002", function(a, b)
			return "\001" .. (tonumber(a) + tonumber(b)) .. "\002"
		end)
	until merged == 0

	return (text:gsub("\001(%d+)\002", function(copper)
		return E:FormatMoney(tonumber(copper), "SMART", true)
	end))
end

local function LoadSkin()

	AS:SkinLibrary("Configator")
	AS:SkinLibrary("LibExtraTip-1")

	local function setMoneyBackdropColor(self, r, g, b, a)
		if a == 0 then
			r, g, b = unpack(E.media.bordercolor)
			self.backdrop:SetBackdropBorderColor(r, g, b, 1)
		else
			self.backdrop:SetBackdropBorderColor(r, g, b, a)
		end
	end
	local function skinMoneyFrame(obj, hookBackdropColor)
		if obj.gold then
			S:HandleEditBox(obj.gold)
			if hookBackdropColor then
				obj.gold:SetBackdrop(nil)
				obj.gold.SetBackdropColor = setMoneyBackdropColor
			end
		end
		if obj.silver then
			S:HandleEditBox(obj.silver)
			if hookBackdropColor then
				obj.silver:SetBackdrop(nil)
				obj.silver.SetBackdropColor = setMoneyBackdropColor
			end
		end
		if obj.copper then
			S:HandleEditBox(obj.copper)
			if hookBackdropColor then
				obj.copper:SetBackdrop(nil)
				obj.copper.SetBackdropColor = setMoneyBackdropColor
			end
		end
	end

	local function skinEditBox(obj)
		if not obj then return end

		local objName = obj:GetName()
		if objName then
			_G[objName.."Left"]:Hide()
			_G[objName.."Middle"]:Hide()
			_G[objName.."Right"]:Hide()
		else
			for i = 1, obj:GetNumRegions() do
				local region = select(i, obj:GetRegions())
				if region.IsObjectType and region:IsObjectType("Texture") and region:GetTexture() == "Interface\\Common\\Common-Input-Border" then
					region:Hide()
				end
			end
		end

		obj:Height(17)
		obj:CreateBackdrop("Default")
		obj.backdrop:Point("TOPLEFT", -2, 0)
		obj.backdrop:Point("BOTTOMRIGHT", 2, 0)
		obj.backdrop:SetParent(obj:GetParent())
		obj:SetParent(obj.backdrop)
	end

	local Appraiser = AucAdvanced.Modules.Util.Appraiser
	if Appraiser then
		S:SecureHook(Appraiser.Private, "CreateFrames", function()
			AucAdvanced.Settings.SetDefault("util.mover.anchors", {"TOPLEFT", UIParent, "TOPLEFT", 0, -116})

			local frame = Appraiser.Private.frame

			local title = frame:GetRegions()
			title:Point("TOPLEFT", 80, -10)

			frame.toggleManifest:Point("TOPRIGHT", -30, -8)
			frame.config:Point("TOPRIGHT", frame.toggleManifest, "TOPLEFT", -3, 0)

			S:HandleButton(frame.toggleManifest)
			S:HandleButton(frame.config)
			S:HandleButton(frame.switchToStack)
			S:HandleButton(frame.switchToStack2)
			S:HandleButton(frame.go)
			S:HandleButton(frame.gobatch)
			S:HandleButton(frame.refresh)
			S:HandleButton(frame.cancel)

			frame.go:Height(22)
			frame.go:Point("BOTTOMRIGHT", -8, 31)
			frame.gobatch:Height(22)
			frame.gobatch:Point("BOTTOMRIGHT", -91, 31)
			frame.refresh:Height(22)
			frame.refresh:Point("BOTTOMRIGHT", -174, 31)
			frame.cancel:Size(24, 22)
			frame.cancel:Point("BOTTOMLEFT", 180, 31)

			-- Left Panel
			frame.itembox:SetTemplate("Transparent")
			frame.itembox:Size(230, 339)
			frame.itembox:Point("TOPLEFT", 19, -48)

			frame.itembox.showAuctions:Point("BOTTOMRIGHT", frame.itembox, "TOPRIGHT", -30 -Auc_Util_Appraiser_ShowAuctionsText:GetWidth(), 0)
			frame.itembox.showText:Point("BOTTOMRIGHT", frame.itembox.showHidden, "BOTTOMLEFT", 0, 1)

			S:HandleSliderFrame(frame.scroller)
			frame.scroller:SetPoint("TOPRIGHT", 0, 0)
			frame.scroller:SetPoint("BOTTOM", 0, 0)

			for i, item in ipairs(frame.items) do
				if i == 1 then
					item:Point("TOPLEFT", 4, -8)
				end
				item:Point("RIGHT", frame.itembox, "RIGHT", -15,0)

				S:HandleButtonHighlight(item)

				item.name:Point("TOPLEFT", item.icon, "TOPRIGHT", 3, 0)
				item.info:Point("BOTTOMLEFT", item.icon, "BOTTOMRIGHT", 3, -2)
				item.bg:Hide()

				item.iconbutton:SetTemplate("Default")

				item.icon:SetInside()
				item.icon:SetTexCoord(unpack(E.TexCoords))
			end

			-- SaleBox
			frame.salebox:SetTemplate("Transparent")
			frame.salebox:Point("TOPLEFT", frame.itembox, "TOPRIGHT", 3, 12)
			frame.salebox:Point("RIGHT", -8, 0)

			S:HandleCheckBox(frame.salebox.numberonly)
			S:HandleCheckBox(frame.salebox.matcher)
			S:HandleCheckBox(frame.salebox.ignore)
			S:HandleCheckBox(frame.salebox.bulk)

			S:HandleSliderFrame(frame.salebox.stack)
			S:HandleSliderFrame(frame.salebox.number)
			S:HandleSliderFrame(frame.salebox.duration)

			S:HandleEditBox(frame.salebox.numberentry)
			S:HandleEditBox(frame.salebox.stackentry)

			skinMoneyFrame(frame.salebox.bid, true)
			skinMoneyFrame(frame.salebox.buy, true)
			skinMoneyFrame(frame.salebox.bid.stack, true)
			skinMoneyFrame(frame.salebox.buy.stack, true)

			S:HandleDropDownBox(frame.salebox.model, 140)

			frame.salebox.slot:SetTexture(nil)

			frame.salebox.slotBackdrop = CreateFrame("Frame", nil, frame.salebox)
			frame.salebox.slotBackdrop:SetTemplate("Default")
			frame.salebox.slotBackdrop:SetOutside(frame.salebox.icon)

			frame.salebox.icon:GetHighlightTexture():SetTexture(1, 1, 1, 0.3)

			hooksecurefunc(Appraiser.Private.frame, "SelectItem", function(link)
				if not Appraiser.Private.frame.salebox.sig then return end

				Appraiser.Private.frame.salebox.icon:GetNormalTexture():SetTexCoord(unpack(E.TexCoords))
			end)

			-- ImageView
			frame.imageview:SetTemplate("Transparent")
			frame.imageview:Point("TOPLEFT", frame.salebox, "BOTTOMLEFT", 0, -3)
			frame.imageview:SetPoint("BOTTOM", frame.itembox, "BOTTOM", 0, 0)
			frame.imageview.purchase:SetBackdrop(nil)

			frame.imageview.purchase:Point("TOPLEFT", frame.imageview, "BOTTOMLEFT", 0, 23)
			frame.imageview.purchase:SetPoint("BOTTOMRIGHT", 0, 0)

			S:HandleCheckBox(frame.itembox.showAuctions)
			S:HandleCheckBox(frame.itembox.showHidden)

			S:HandleButton(frame.imageview.purchase.buy)
			S:HandleButton(frame.imageview.purchase.bid)

			-- Manifest
			frame.manifest:SetTemplate("Transparent")
			frame.manifest:Point("TOPLEFT", frame, "TOPRIGHT", -1, 0)
			frame.manifest:Point("BOTTOM", 0, 60)

			frame.manifest.close:Size(32)
			S:HandleCloseButton(frame.manifest.close, frame.manifest)

			-- SellerIgnore
			frame.sellerIgnore:SetTemplate("Transparent")

			frame.sellerIgnore.help:Point("CENTER", frame.sellerIgnore, "TOP", 0, -20)

			frame.sellerIgnore.yes:Height(21)
			S:HandleButton(frame.sellerIgnore.yes)

			frame.sellerIgnore.no:Height(21)
			S:HandleButton(frame.sellerIgnore.no)

			S:Unhook(Appraiser.Private,"CreateFrames")
		end)
	end

	local AutoMagic = AucAdvanced.Modules.Util.AutoMagic
	if AutoMagic then
		local frame = autosellframe

		frame:SetTemplate("Transparent")
		frame.baglist:SetTemplate("Transparent")
		frame.resultlist:SetTemplate("Transparent")

		S:HandleScrollBar(frame.baglist.sheet.panel.vScroll)
		S:HandleScrollBar(frame.resultlist.sheet.panel.vScroll)
		S:HandleScrollBar(frame.resultlist.sheet.panel.hScroll, true)

		S:HandleButton(frame.additem)
		S:HandleButton(frame.removeitem)
		S:HandleButton(frame.bagList)
		S:HandleButton(frame.closeButton)

		frame.slot:CreateBackdrop("Default")
		frame.slot.backdrop:Point("TOPLEFT", frame.slot, 3, -3)
		frame.slot.backdrop:Point("BOTTOMRIGHT", frame.slot, -4, 4)
		frame.slot:SetTexture(nil)
		frame.slot:SetTexCoord(unpack(E.TexCoords))

		frame.icon:GetHighlightTexture():SetInside()
		frame.icon:GetHighlightTexture():SetTexture(1, 1, 1, 0.3)

		hooksecurefunc(frame, "ClearIcon", function()
			frame.slot:SetTexture(nil)
		end)
	end

	local Glypher = AucAdvanced.Modules.Util.Glypher
	if Glypher then
		S:SecureHook(Glypher.Private, "SetupConfigGui", function()
			local frame = Glypher.Private.frame

			S:HandleButton(frame.refreshButton)
			S:HandleButton(frame.searchButton)
			S:HandleButton(frame.skilletButton)

			frame.glypher:SetTemplate("Transparent")

			S:Unhook(Glypher.Private, "SetupConfigGui")
		end)
	end

	local GlypherPost = AucAdvanced.Modules.Util.GlypherPost
	if GlypherPost then
		S:SecureHook(GlypherPost.Private, "SetupConfigGui", function()
			S:HandleButton(GlypherPost.Private.frame.refreshButton)
			S:Unhook(GlypherPost.Private, "SetupConfigGui")
		end)
	end

	local SearchUI = AucAdvanced.Modules.Util.SearchUI
	if SearchUI then
		local private = SearchUI.Private

		function SearchUI.AttachToAH()
			if private.isAttached then return end
			local gui = private.gui
			gui.buttonTop = -43
			local height, width = 410, 830
			gui:SetPosition(gui.AuctionFrame, width, height, 7, 21 + height)
			gui:HideBackdrop()
			gui:EnableMouse(false)
			gui:RealSetScale(0.9999)
			gui:RealSetScale(1.0)
			gui:Show()
			private.isAttached = true
		end

		S:SecureHook(SearchUI, "CreateAuctionFrames", function()
			local frame = private.gui.AuctionFrame

			if frame then
				frame.title:Point("TOP", 0, -5)

				frame.scanslabel:Point("TOPLEFT", 50, -28)

				frame.backing:SetBackdrop(nil)
				frame.money:Hide()

				S:Unhook(SearchUI, "CreateAuctionFrames")
			end
		end)

		S:SecureHook(SearchUI, "MakeGuiConfig", function()
			local gui = private.gui

			-- Top Buttons
			gui.saves:Height(24)
			gui.saves:Point("TOPRIGHT", -5, -6)

			S:HandleEditBox(gui.saves.name)

			gui.saves.select.button:Point("TOPRIGHT", -18, -3)
			S:HandleNextPrevButton(gui.saves.select.button, "down", {1, 0.8, 0})

			S:HandleButton(gui.saves.load)
			S:HandleButton(gui.saves.save)
			S:HandleButton(gui.saves.delete)
			S:HandleButton(gui.saves.reset)

			-- Left Panel
			gui.LeftBackground = CreateFrame("Frame", nil, gui)
			gui.LeftBackground.SetFrameLevel = E.noop
			gui.LeftBackground:SetTemplate("Transparent")
			gui.LeftBackground:Size(150, 317)
			gui.LeftBackground:Point("TOPLEFT", 12, -33)

			gui.buttons[1]:Point("TOPLEFT", 12, -34)
			gui.buttons[1].SetPoint = E.noop

			-- Right Panel
			for _, tab in ipairs(gui.tabs) do
				tab.topOffset = 23
				tab.expandGap = 26
				tab.frame:Point("TOPLEFT", 160 + tab.leftOffset, -10 - tab.topOffset)
			end

			gui.frame:SetTemplate("Transparent")
			gui.frame:Point("TOP", 0, -119)
			gui.frame:Point("LEFT", gui:GetButton(1), "RIGHT", 3, 0)
			gui.frame:Point("BOTTOMRIGHT", gui.Done, "TOPRIGHT", -5, 31)

			-- Bottom Buttons
			S:HandleButton(gui.Search)
			S:HandleButton(gui.frame.cancel)
			S:HandleButton(gui.frame.purchase)
			S:HandleButton(gui.frame.notnow)
			S:HandleButton(gui.frame.ignore)
			S:HandleButton(gui.frame.ignoreperm)
			S:HandleButton(gui.frame.snatch)
			S:HandleButton(gui.frame.clear)
			S:HandleButton(gui.frame.buyout)
			S:HandleButton(gui.frame.bid)

			skinMoneyFrame(gui.frame.bidbox)

			gui.Search:Point("BOTTOMLEFT", 72, 34)
			gui.frame.cancel:Size(24, 21)
			gui.frame.cancel:Point("BOTTOMLEFT", gui, "BOTTOMLEFT", 39, 34)

			gui.frame.purchase:Point("BOTTOMLEFT", gui, "BOTTOMLEFT", 170, 34)
			gui.frame.notnow:Point("BOTTOMLEFT", gui, "BOTTOMLEFT", 263, 34)
			gui.frame.ignore:Point("BOTTOMLEFT", gui, "BOTTOMLEFT", 400, 34)
			gui.frame.ignoreperm:Point("BOTTOMLEFT", gui, "BOTTOMLEFT", 493, 34)
			gui.frame.snatch:Point("BOTTOMLEFT", gui, "BOTTOMLEFT", 650, 34)
			gui.frame.bidbox:Point("BOTTOMRIGHT", gui.frame.bid, "BOTTOMLEFT", -4, 3)

			-- ProgressBar
			gui.frame.progressbar:SetTemplate("Transparent")
			gui.frame.progressbar:SetStatusBarTexture(E.media.normTex)
			E:RegisterStatusBar(gui.frame.progressbar)

			S:HandleButton(gui.frame.progressbar.cancel)

			S:Unhook(SearchUI, "MakeGuiConfig")
		end)

		local RealTime = SearchUI.Searchers.RealTime
		if RealTime then
			S:SecureHook(RealTime, "HookAH", function()
				local button = AS:GetObjectChildren(AuctionFrameBrowse)

				button:Point("TOPRIGHT", AuctionFrameBrowse, "TOPLEFT", 229, -6)
				S:HandleButton(button.control)

				S:Unhook(RealTime, "HookAH")
			end)
		end

		local Snatch = SearchUI.Searchers.Snatch
		if Snatch then
			S:SecureHook(Snatch, "MakeGuiConfig", function(self, gui)
				local frame = self.Private.frame

				frame.snatchlist:SetBackdrop(nil)

				frame.slot:Hide()

				frame.icon:SetTemplate("Default")
				frame.icon:GetHighlightTexture():SetInside()
				frame.icon:GetHighlightTexture():SetTexture(1, 1, 1, 0.3)

				skinMoneyFrame(frame.money)
				skinEditBox(frame.pctBox)

				S:HandleButton(frame.additem)
				S:HandleButton(frame.removeitem)
				S:HandleButton(frame.resetList)

				S:Unhook(Snatch, "MakeGuiConfig")
			end)

			hooksecurefunc(Snatch, "SetWorkingItem", function(link)
				if not Snatch.Private.workingItemLink then return end

				Snatch.Private.frame.icon:GetNormalTexture():SetTexCoord(unpack(E.TexCoords))
				Snatch.Private.frame.icon:GetNormalTexture():SetInside()
			end)
		end

		local ItemPrice = SearchUI.Filters.ItemPrice
		if ItemPrice then
			S:SecureHook(ItemPrice, "MakeGuiConfig", function(self, gui)
				local t, id = gui:GetTabByName(ItemPrice.tabname, "Filters")
				if t then
					local ignorelistGUI, removebutton = AS:GetObjectChildren(gui.tabs[id][3], -1, true)
					ignorelistGUI:SetTemplate("Default")
					S:HandleButton(removebutton)
				end

				S:Unhook(ItemPrice, "MakeGuiConfig")
			end)
		end
	end

	local CompactUI = AucAdvanced.Modules.Util.CompactUI
	if CompactUI then
		local private = CompactUI.Private

		S:HandleButton(private.switchUI)

		-- SellerIgnore
		private.sellerIgnore:SetTemplate("Transparent")

		private.sellerIgnore.help:Point("CENTER", private.sellerIgnore, "TOP", 0, -20)

		private.sellerIgnore.yes:Height(21)
		S:HandleButton(private.sellerIgnore.yes)

		private.sellerIgnore.no:Height(21)
		S:HandleButton(private.sellerIgnore.no)

		S:SecureHook(private, "HookAH", function()
			private.switchUI:Point("TOPRIGHT", AuctionFrameBrowse, "TOPRIGHT", -120, -6)

			BrowseButton1:Point("TOPLEFT", 188, -87)

			local i = 1
			local button = _G["BrowseButton"..i]
			while button do
				button.Icon:SetTexCoord(unpack(E.TexCoords))

				i = i + 1
				button = _G["BrowseButton"..i]
			end
			_G["BrowseButton"..(i - 1)]:Show()

			local _, tex = BrowsePrevPageButton:GetPoint()
			tex:Size(614, 32)
			tex:Point("TOPLEFT", private.buttons[#private.buttons].Count, "BOTTOMLEFT", 0, -1)

			S:HandleCheckBox(private.PerItem)
			private.PerItem:Point("TOPLEFT", tex, "TOPLEFT", 3, -3)
			private.PerItem:SetFrameLevel(AuctionFrameBrowse:GetFrameLevel() + 2)

			BrowseSearchCountText:Point("BOTTOMRIGHT", tex, "BOTTOMRIGHT", -40, 20)

			-- prevent main AH skin from repointing
			BrowseButton1.SetPoint = E.noop
			BrowsePrevPageButton.SetPoint = E.noop
			BrowseNextPageButton.SetPoint = E.noop
			BrowseSearchCountText.SetPoint = E.noop

			S:Unhook(private, "HookAH")
		end)
	end

	local ScanButton = AucAdvanced.Modules.Util.ScanButton
	if ScanButton then
		S:SecureHook(ScanButton.Private, "HookAH", function()
			local private = ScanButton.Private

			private.buttons:Point("TOPLEFT", AuctionFrameBrowse, 100, -6)

			S:HandleButton(private.buttons.stop)
			S:HandleButton(private.buttons.play)
			S:HandleButton(private.buttons.pause)
			S:HandleButton(private.buttons.getall)

			private.message:SetTemplate("Transparent")
			S:HandleButton(private.message.Done)

			S:Unhook(ScanButton.Private, "HookAH")
		end)
	end

	local SimpleAuction = AucAdvanced.Modules.Util.SimpleAuction
	if SimpleAuction then
		S:SecureHook(SimpleAuction.Private, "CreateFrames", function()
			local frame = SimpleAuction.Private.frame

			-- BrowseFrame
			S:HandleButton(frame.scanbutton)
			frame.scanbutton:Height(22)
			frame.scanbutton:Point("LEFT", AuctionFrameMoneyFrame, "RIGHT", 6, -1)

			-- PostFrame
			frame.title:Point("TOP", 0, -5)

			S:HandleButton(frame.config)
			frame.config:Point("TOPRIGHT", -30, -8)

			frame.slot:SetTexture(nil)
			frame.slot:Size(42)
			frame.slot:Point("TOPLEFT", 80, -24)

			frame.name:Point("TOPLEFT", frame.slot, "TOPRIGHT", 6, 0)

			frame.icon:SetTemplate("Default")
			frame.icon:SetPoint("TOPLEFT", frame.slot, "TOPLEFT", 0, 0)
			frame.icon:GetHighlightTexture():SetInside()
			frame.icon:GetHighlightTexture():SetTexture(1, 1, 1, 0.3)

			S:HandleButton(frame.refresh)
			S:HandleButton(frame.bid)
			S:HandleButton(frame.buy)

			frame.refresh:Height(22)
			frame.refresh:Point("BOTTOMRIGHT", -174, 31)
			frame.bid:Height(22)
			frame.bid:Point("TOPLEFT", frame.refresh, "TOPRIGHT", 3, 0)
			frame.buy:Height(22)
			frame.buy:Point("TOPLEFT", frame.bid, "TOPRIGHT", 3, 0)

			-- Left Panel
			frame.LeftBackground = CreateFrame("Frame", nil, frame)
			frame.LeftBackground:SetFrameLevel(frame:GetFrameLevel() - 1)
			frame.LeftBackground:SetTemplate("Transparent")
			frame.LeftBackground:Point("TOPLEFT", 19, -75)
			frame.LeftBackground:Point("BOTTOMRIGHT", -648, 60)

			skinMoneyFrame(frame.minprice)
			skinMoneyFrame(frame.buyout)

			S:HandleEditBox(frame.stacks.num)
			S:HandleEditBox(frame.stacks.size)

			S:HandleButton(frame.create)
			S:HandleButton(frame.clear)

			for pos in ipairs(frame.duration.time.intervals) do
				S:HandleCheckBox(frame.duration.time[pos])
			end

			for _, obj in pairs(frame.options) do
				if type(obj) == "table" and obj.GetObjectType and obj:GetObjectType() == "CheckButton" then
					S:HandleCheckBox(obj)
				end
			end

			frame.minprice:Point("TOPLEFT", 24, -92)

			frame.options:Point("TOPLEFT", frame.stacks, "BOTTOMLEFT", 0, -37)

			frame.create:Width(157)
			frame.create:Point("BOTTOMRIGHT", AuctionFrameMoneyFrame, "TOPRIGHT", -1, 14)
			frame.clear:Width(157)
			frame.clear:Point("BOTTOMRIGHT", frame.create, "TOPRIGHT", 0, 3)

			-- ImageView
			frame.imageview:SetTemplate("Transparent")
			frame.imageview:Point("TOPLEFT", 187, -75)
			frame.imageview:Point("TOPRIGHT", -8, 0)
			frame.imageview:Point("BOTTOM", 0, 60)

			S:Unhook(SimpleAuction.Private, "CreateFrames")
		end)

		hooksecurefunc(SimpleAuction.Private, "LoadItemLink", function(link)
			if not SimpleAuction.Private.frame.icon.itemLink then return end

			SimpleAuction.Private.frame.icon:GetNormalTexture():SetTexCoord(unpack(E.TexCoords))
			SimpleAuction.Private.frame.icon:GetNormalTexture():SetInside()
		end)
	end


	-- Shift a progress bar up by PROGRESSBAR_OFFSET_Y. Auctioneer can anchor a bar by more than one point
	-- (e.g. TOPRIGHT to AuctionFrame plus CENTER to UIParent) and adds or re-sets points on later updates,
	-- so each point is shifted on its own: we remember where we put it, and only a point Auctioneer has
	-- (re)set since gets the offset added. Positions read back with small float errors, hence near().
	-- Bars anchored to another progress bar (stacked bars) are skipped: they move with the bar they hang from.
	local function isProgressBar(frame)
		if not frame then return false end
		local name = frame.GetName and frame:GetName()
		if name and name:find("ProgressBar") then return true end
		local api = AucAdvanced.API
		if api then
			local i = 1
			while api["GenericProgressBar"..i] do
				if api["GenericProgressBar"..i] == frame then return true end
				i = i + 1
			end
		end
		return false
	end

	local function near(a, b)
		return a and b and math.abs(a - b) < 0.05
	end

	local function shiftBar(bar)
		if Opt("progressBarOffset", PROGRESSBAR_OFFSET_Y) == 0 or not bar.GetPoint then return end

		local numPoints = bar:GetNumPoints()
		if numPoints == 0 then return end

		local points = {}
		for i = 1, numPoints do
			local point, relativeTo, relativePoint, x, y = bar:GetPoint(i)
			if isProgressBar(relativeTo) then return end
			points[i] = { point, relativeTo, relativePoint, x or 0, y or 0 }
		end

		local shifted = bar.customSkinsShift
		if type(shifted) ~= "table" then
			shifted = {}
			bar.customSkinsShift = shifted
		end

		local changed
		for _, p in ipairs(points) do
			local last = shifted[p[1]]
			if not (last and last.relativeTo == p[2] and last.relativePoint == p[3] and near(last.x, p[4]) and near(last.y, p[5])) then
				p[5] = p[5] + Opt("progressBarOffset", PROGRESSBAR_OFFSET_Y)
				shifted[p[1]] = { relativeTo = p[2], relativePoint = p[3], x = p[4], y = p[5] }
				changed = true
			end
		end
		if not changed then return end

		bar:ClearAllPoints()
		for _, p in ipairs(points) do
			bar:SetPoint(p[1], p[2], p[3], p[4], p[5])
		end
	end

	-- Scan progress bars (fixed)
	-- Auctioneer 5.9 changed ProgressBars(frame, ...) to ProgressBars(name, ...): the first argument
	-- is now a string like "GetAllProgressBar", and the real bars are AucAdvanced.API.GenericProgressBar1..N,
	-- created on demand. Skin every bar that exists after each call instead of styling the argument.
	local API = AucAdvanced.API
	if API and type(API.ProgressBars) == "function" and API.GenericProgressBar1 then
		local function skinBar(bar)
			if not bar or bar.isSkinned or not bar.SetTemplate then return end

			bar:SetTemplate("Transparent")
			bar:SetStatusBarTexture(E.media.normTex)
			E:RegisterStatusBar(bar)

			bar.isSkinned = true
		end

		local function skinAllBars()
			local i = 1
			local bar = API["GenericProgressBar"..i]
			while bar do
				skinBar(bar)
				shiftBar(bar)
				i = i + 1
				bar = API["GenericProgressBar"..i]
			end
		end

		skinAllBars()
		hooksecurefunc(API, "ProgressBars", skinAllBars)
	elseif AucAdvanced.Scan and AucAdvanced.Scan.ProgressBars then
		-- Older Auctioneer (5.8 and earlier): the first argument is the bar frame itself
		hooksecurefunc(AucAdvanced.Scan, "ProgressBars", function(bar)
			if type(bar) ~= "table" or not bar.SetTemplate then return end

			if not bar.isSkinned then
				bar:SetTemplate("Transparent")
				bar:SetStatusBarTexture(E.media.normTex)
				E:RegisterStatusBar(bar)

				bar.isSkinned = true
			end

			shiftBar(bar)
		end)
	end


	if AucAdvanced.Buy then
		AucAdvanced.Buy.Private.Prompt.Frame:SetTemplate("Transparent")
		S:HandleEditBox(AucAdvanced.Buy.Private.Prompt.Reason)
		S:HandleButton(AucAdvanced.Buy.Private.Prompt.Yes)
		S:HandleButton(AucAdvanced.Buy.Private.Prompt.No)
	end

	-- Post confirmation prompt (CorePost.lua: AuctioneerPostPrompt, AuctioneerPostPromptYes/No)
	local postPrompt = _G.AuctioneerPostPrompt
	if postPrompt and not postPrompt.isSkinned then
		if postPrompt.Frame then
			-- "Default" = solid ElvUI backdrop colour (no transparency)
			postPrompt.Frame:SetTemplate("Default")
		end

		local item = postPrompt.Item
		if item then
			item:SetTemplate("Default")
			if item:GetNormalTexture() then
				item:GetNormalTexture():SetTexture(nil)
			end
			if item.tex then
				item.tex:SetInside()
				item.tex:SetTexCoord(unpack(E.TexCoords))
			end
		end

		-- "Min Bid ..., Buyout ..." line: replace the coin icons with coloured text
		local moneyLine = postPrompt.Text2
		if moneyLine then
			hooksecurefunc(moneyLine, "SetText", function(self, text)
				if self.ecsUpdating then return end
				local newText = ConvertCoinIcons(text)
				if newText ~= text then
					self.ecsUpdating = true
					self:SetText(newText)
					self.ecsUpdating = nil
				end
			end)
		end

		if _G.AuctioneerPostPromptYes then
			S:HandleButton(_G.AuctioneerPostPromptYes)
		end
		if _G.AuctioneerPostPromptNo then
			S:HandleButton(_G.AuctioneerPostPromptNo)
		end

		postPrompt.isSkinned = true
	end
end

-- AddOnSkins' original Auctioneer skin function, used when "Auctioneer (fix)" is off
local events = E.callbacks and E.callbacks.events
local originalLoadSkin = events and events["Auc-Advanced"] and events["Auc-Advanced"][E]

local function OnAucAdvanced(...)
	local db = E.private and E.private.addOnSkins
	if not db or not db.AuctioneerSuite then return end

	if db.AuctioneerFix ~= false then
		-- Show the "replaces AddOnSkins' version" note in the ElvUI_CustomSkins options section
		if E.CustomSkins and E.CustomSkins.SetOverrideActive then
			E.CustomSkins:SetOverrideActive("AuctioneerFix", "Auctioneer (fix)", "AuctioneerSuite")
		end
		LoadSkin()
	elseif type(originalLoadSkin) == "function" then
		originalLoadSkin(...)
	end
end

-- Take over the "Auc-Advanced" callback from ElvUI_AddOnSkins.
-- Registering for the same (event, E) pair overwrites AddOnSkins' entry. Don't call E.UnregisterCallback(E, ...):
-- CallbackHandler refuses to unregister when self is the owning object (E) and throws "bad 'self'".
E.RegisterCallback(E, "Auc-Advanced", OnAucAdvanced)

-- Marker for troubleshooting: /run print(ElvUI[1].CustomSkins.auctioneerFixHooked)
if E.CustomSkins then
	E.CustomSkins.auctioneerFixHooked = originalLoadSkin and "replaced AddOnSkins" or "hooked (AddOnSkins callback not found)"
end
