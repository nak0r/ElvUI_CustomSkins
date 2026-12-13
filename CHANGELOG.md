# Changelog

## 1.4 (2026-12-13)

### Fixed

- **Raid Roll fix:** works with RaidRollRevised. Its Loot Tracker no longer has the `RR_Loot_RaidRollButton_1..4` buttons, so ElvUI_AddOnSkins' original skin errored with `raidRoll.lua:98: attempt to index field '?' (a nil value)`. The fix skin now skips buttons that don't exist, skins RaidRollRevised's roll time box and gear options button, and is always used when RaidRollRevised is detected (even with **Raid Roll (fix)** unchecked; the Fix status line says so).

## 1.3 (2026-12-13)

### Added

- **Skillet fix** (`skins/Skillet.lua`, checkbox **Skillet (fix)**, needs AddOnSkins' Skillet skin): replaces ElvUI_AddOnSkins' Waterfall-1.0 library skin, which Skillet 1.13 uses for its options window.
  - Fixes `Libs.lua:795 / 802: attempt to call method 'Point' (a nil value)` (Waterfall's tree view and main pane are wrapper objects with `SetPoint` but no `Point`).
  - Fixes `Libs.lua:872: attempt to index field 'backdrop' (a nil value)` and the follow-on `attempt to index upvalue 'currentframe'` when opening Skillet's options.
  - Skins the options window even when Skillet builds it at login before ElvUI has run the skins: objects are skinned when Waterfall shows or reuses them, not only when they are created. Same look as AddOnSkins' skin.
  - **Collapse all / Expand all** button above the recipe list, laid out as: button, "Hide uncraftable", "Hide trivial".
  - **Start collapsed** option: every recipe category starts collapsed when a profession is opened or switched.
  - Border colour for Skillet's options window and its own windows (main window, shopping list, merchant window, info box).
- **Raid Roll fix** (`skins/RaidRoll.lua`, checkbox **Raid Roll (fix)**, needs AddOnSkins' RaidRoll skin): replaces ElvUI_AddOnSkins' RaidRoll skin. Waits for RaidRoll's frames instead of erroring with `RR_NAME_FRAME` at login, and leaves the Loot Tracker's Announce / Raid Roll buttons on empty slots hidden (no `RaidRoll_LootTracker.lua:1546 / 1560` errors).
- **Settings for** menu in the ElvUI_CustomSkins section: change skin options in game, saved per character in `E.private.elvuiCustomSkins`.
  - Shared **border colour** under **All these CustomSkins** (ElvUI / Class colour / Custom), with a per-skin override for DressMe, EnhancedStackSplit, Mail Outbox, MarketWatcher, RaidBuffStatus and Skillet.
  - Per-skin options: Auctioneer progress bar offset; DressMe selected border colour / thickness and highlight strength; Mail Outbox window background, column title and row hover colours; MarketWatcher hide price graph and checkbox tick colours; RaidBuffStatus window scales and opacities (applied live, shared with the dashboard sliders); Skillet start collapsed.
  - **Reset** button per skin. Only skins whose addon is installed are listed.
  - The constants at the top of each skin file are still the defaults.
- **Fix status** lines under the checkboxes: one line per fix skin (Active / Waiting / Off / Inactive, with the reason). Replaces the 1.1 override note, which only listed active fixes.
- `core.lua`: `CustomSkins:RegisterSettings`, `Get`, `Set`, `GetBorder` and `SetLiveHandler` for skins to describe and read their settings.

### Changed

- **RaidBuffStatus:** default dashboard scale is now `1.0` (was `1.3`).
- Skins read their border colour and options when they skin instead of when the file loads, so menu changes apply after a reload.

## 1.2 (2026-12-12)

### Added

- **Mail Outbox skin** (`skins/MailOutbox.lua`) for Mail Outbox 1.0.3 (the 3.3.5a rewrite):
  - **History tab** on the mailbox: styled to match ElvUI's Inbox / Send Mail tabs, with the same spacing. If another addon has already drawn a box around the tab, the skin restyles that box rather than skipping it, and re-applies the style each time the mailbox opens.
  - **History window** (AceGUI frame): ElvUI backdrop, Blizzard header plate removed, title moved inside the border, styled status bar and Close button.
  - **Sent-mail table** (lib-st): ElvUI backdrop, one box across the header row with gold column titles, ElvUI scroll bar in place of lib-st's trough, row hover in ElvUI's value colour.
  - The table is recognised by its columns, so other addons' lib-st tables are left untouched. The row hover colour is set on that one table only.
- **"Mail Outbox" checkbox** (option `MailOutbox`) in the ElvUI_CustomSkins section.
- `MailOutbox` added to the `.toc` OptionalDeps.

### Changed

- **EnhancedStackSplit:** default `BORDER_MODE` is now `"elvui"` (was `"class"`), in line with the other skins.

## 1.1 (2026-12-09)

### Added

- **Auctioneer Suite skin** (`skins/AuctioneerSuite.lua`): a fixed replacement for ElvUI_AddOnSkins' own Auctioneer skin. With Auc-Advanced 5.9, AddOnSkins' skin errors during scans (`auctioneerSuite.lua:599: attempt to call method 'SetTemplate' (a nil value)`) because `AucAdvanced.API.ProgressBars` now takes a name string instead of the bar frame. The new skin styles the real bars (`AucAdvanced.API.GenericProgressBar1..N`) once each, with a fallback for 5.8.x.
- **"Auctioneer (fix)" checkbox** (option `AuctioneerFix`). It can only be toggled while AddOnSkins' AuctioneerSuite skin is on; turning it off falls back to AddOnSkins' original skin.
- **Scan progress bars moved up** (`PROGRESSBAR_OFFSET_Y`, default 14 px) so they no longer cover Auctioneer's Configure / Close Sidebar buttons while scanning.
- **Auctioneer post prompt styling**: solid backdrop, cropped and bordered item icon, ElvUI-styled Continue / Cancel buttons. Coin icons in the price line are replaced by coloured money text (e.g. `1g 44s 49c`), which avoids edge artifacts at fractional UI scales.
- **Override note** in the options: when a custom skin is replacing one of AddOnSkins' own skins, a note under the checkboxes says so.
- `core.lua`: `CustomSkins:SetOverrideActive(key, label, replaces)` and the `SKIN_LABELS`, `SKIN_REQUIRES` and `SKIN_DESCS` tables, for custom labels, dependencies and tooltips per checkbox.

## 1.0

- First release: skins for MarketWatcher, DressMe, EnhancedStackSplit and RaidBuffStatus.
