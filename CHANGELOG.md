# Changelog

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
