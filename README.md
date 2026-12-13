# ElvUI_CustomSkins

Extra addon skins for [ElvUI_AddOnSkins](https://github.com/ElvUI-WotLK/ElvUI_AddOnSkins) (WotLK 3.3.5), shipped as a separate addon so the original AddOnSkins code never has to be edited.

**Version:** 1.3 · [Changelog](CHANGELOG.md)

## Included skins

| Addon | What gets skinned | Preview |
| --- | --- | --- |
| [MarketWatcher](https://www.curseforge.com/wow/addons/market-watcher/files/422870) | Auction house History and Scan tabs, dialogs, filters, config window, tooltips | <a href="screenshots/marketwatcher1.png"><img src="screenshots/marketwatcher1.png" width="200"></a><br><a href="screenshots/marketwatcher2.png"><img src="screenshots/marketwatcher2.png" width="200"></a> |
| [DressMe](https://github.com/GetLocalPlayer/DressMe) | Main window, dressing room, slots, tabs, dropdowns, preview tiles, lists | <a href="screenshots/dressme.png"><img src="screenshots/dressme.png" width="200"></a> |
| [EnhancedStackSplit](https://www.curseforge.com/wow/addons/enhanced-stack-split/files/422345) | Stack split frame, always using the expanded (XL) layout | <a href="screenshots/ess.png"><img src="screenshots/ess.png" width="200"></a> |
| [RaidBuffStatus](https://www.curseforge.com/wow/addons/raidbuffstatus/files/457723) | Dashboard, talents window, options window, plus Scale / Opacity sliders | <a href="screenshots/rbs.png"><img src="screenshots/rbs.png" width="200"></a> |
| Auctioneer Suite (Auc-Advanced 5.8 / 5.9) | Fixed replacement for ElvUI_AddOnSkins' own Auctioneer skin: everything that skin covers, with the scan progress bars working on 5.9 and moved clear of the buttons below them, plus the post confirmation prompt (item icon, Continue / Cancel buttons, coin amounts shown as text) | <a href="screenshots/aucfix1.png"><img src="screenshots/aucfix1.png" width="200"></a><br><a href="screenshots/aucfix2.png"><img src="screenshots/aucfix2.png" width="200"></a> |
| [Mail Outbox (1.0.3, 3.3.5a rewrite)](https://github.com/nak0r/MailOutbox335) | "History" tab on the mailbox, history window (backdrop, title, status bar, Close button) and the sent-mail table (header row, scroll bar, row hover) | <a href="screenshots/mailoutbox.png"><img src="screenshots/mailoutbox.png" width="200"></a><br><a href="screenshots/mailoutbox2.png"><img src="screenshots/mailoutbox2.png" width="200"></a> |
| Raid Roll (4.4.15 or RaidRollRevised, with Loot Tracker) | Fixed replacement for ElvUI_AddOnSkins' own RaidRoll skin: no `RR_NAME_FRAME` error at login, no Loot Tracker errors from the Announce / Raid Roll buttons next to empty item slots. With RaidRollRevised it is always used (AddOnSkins' original errors there) and also skins the roll time box and gear button | |
| Skillet (1.13 r167) | Fixed replacement for ElvUI_AddOnSkins' Waterfall-1.0 skin (Skillet's options window): no `Point` / `backdrop` errors, and the options window is skinned even when Skillet builds it before the skins run. Adds a **Collapse all / Expand all** button above the recipe list, a **Start collapsed** option and a border colour for all Skillet windows | |

<a href="screenshots/screenshot.png"><img src="screenshots/screenshot.png" width="420"></a>

Each skin only applies if the target addon is installed and loaded.

## Requirements

- WoW 3.3.5 (Interface 30300)
- [ElvUI (WotLK)](https://github.com/ElvUI-WotLK/ElvUI)
- [ElvUI_AddOnSkins (WotLK)](https://github.com/ElvUI-WotLK/ElvUI_AddOnSkins)

## Installation

1. Download or clone this repository.
2. Copy the inner **`ElvUI_CustomSkins`** folder (the one containing `ElvUI_CustomSkins.toc`) into `Interface\AddOns\`.
3. Fully quit and restart the game client.

The final layout must be:

```
Interface\AddOns\ElvUI_CustomSkins\ElvUI_CustomSkins.toc
Interface\AddOns\ElvUI_CustomSkins\core.lua
Interface\AddOns\ElvUI_CustomSkins\skins\*.lua
```

> **Note:** WoW caches each addon's file list. After adding or renaming files in the `.toc`, `/reload` is not enough; restart the client.

## Usage

Open ElvUI and go to **AddOn Skins > Skins**. A **ElvUI_CustomSkins** section lists one checkbox per custom skin. Changing a checkbox shows a reload prompt; the new setting applies after the UI reloads.

**Auctioneer (fix)**, **Raid Roll (fix)** and **Skillet (fix)** work differently from the other checkboxes: each replaces one of ElvUI_AddOnSkins' own skins instead of adding a new one, so it can only be toggled while that AddOnSkins checkbox is on.

| Fix checkbox | Needs AddOnSkins checkbox |
| --- | --- |
| Auctioneer (fix) | AuctioneerSuite |
| Raid Roll (fix) | RaidRoll |
| Skillet (fix) | Skillet |

| AddOnSkins checkbox | Fix checkbox | Result |
| --- | --- | --- |
| off | (greyed out) | The addon is not skinned |
| on | on | ElvUI_CustomSkins' fixed skin |
| on | off | ElvUI_AddOnSkins' original skin |

### Fix status

Under the checkboxes, **Fix status** has one line per fix skin:

| Status | Meaning |
| --- | --- |
| Active | The fix is replacing AddOnSkins' skin this session |
| Waiting | The fix is on, but its addon isn't loaded on this character (or hasn't been skinned yet) |
| Off | The fix checkbox is unchecked, so AddOnSkins' original skin runs |
| Inactive | AddOnSkins' own checkbox for that addon is turned off |

### Settings for

The **Settings for** dropdown changes skin options in game, without editing files. It lists **All these CustomSkins** plus every skin whose addon is installed; only the picked skin's options are shown, with a **Reset** button.

- **Border colour:** ElvUI, Class colour or Custom (with a colour picker). Set it once under **All these CustomSkins**; each skin starts on **Same as All these CustomSkins** and can have its own instead.
- **Per-skin options:**

| Skin | Options |
| --- | --- |
| Auctioneer (fix) | Progress bar offset |
| DressMe | Selected slot border colour and thickness, hover highlight strength |
| Mail Outbox | Window background, column title colour, row hover colour |
| MarketWatcher | Hide price graph, checkbox tick colours |
| RaidBuffStatus | Scale and opacity of the dashboard, talents and options windows (applied straight away) |
| Skillet | Start collapsed |
| EnhancedStackSplit | Border colour only |

Most changes show a reload prompt. The RaidBuffStatus scale / opacity sliders apply live, and the dashboard ones are the same values as the sliders under the RBS dashboard.

These settings are saved per character in `E.private.elvuiCustomSkins`.

Settings are stored alongside AddOnSkins' own toggles in `E.private.addOnSkins`. A skin is enabled unless its value is explicitly `false`.

## Configuration

Each skin has options at the top of its file in `skins/`. They are plain Lua constants: edit the value, save, then `/reload`.

The options that are also in the **Settings for** menu (see Usage) use these constants as their defaults: the file value applies until you change that option in game.

### Border colour (All these CustomSkins)

| Option | Description |
| --- | --- |
| `BORDER_MODE` | `"elvui"` keeps ElvUI's border colour, `"class"` uses your class colour, `"custom"` uses the colour below |
| `BORDER_R, BORDER_G, BORDER_B` | Colour used in `"custom"` mode (ignored otherwise) |

| Skin | Default `BORDER_MODE` | Default custom colour |
| --- | --- | --- |
| MarketWatcher | `"elvui"` | 0.45, 0.45, 0.45 |
| DressMe | `"elvui"` | 0.7, 0.7, 0.7 |
| EnhancedStackSplit | `"elvui"` | 0.7, 0.7, 0.7 |
| RaidBuffStatus | `"elvui"` | 0.7, 0.7, 0.7 |
| Mail Outbox | `"elvui"` | 0.7, 0.7, 0.7 |
| Skillet | `"elvui"` | 0.7, 0.7, 0.7 |

### MarketWatcher (`skins/MarketWatcher.lua`)

| Option | Default | Description |
| --- | --- | --- |
| `HIDE_PRICE_GRAPH` | `true` | Hide the price history graph above the scan tooltip. `false` skins it with a black background and border |
| `CHECKBOX_FILL` | `{1, 0.82, 0}` | Colour of the tick in checked boxes |
| `CHECKBOX_FILL_DISABLED` | `{0.5, 0.5, 0.5}` | Tick colour for disabled boxes |
| `SELL_LABEL_SIZE` | `18` | Font size of the "Bid" / "Buyout" labels in the sell panel (row gaps adjust to fit) |
| `SELL_BOX_SIZE` | `18` | Font size of the gold / silver / copper boxes |

`DROPDOWN_X, DROPDOWN_Y` (`-20, 39`) nudge the history period dropdown. They are defined inside `SkinHistoryGraphOptions` rather than at the top of the file.

### DressMe (`skins/DressMe.lua`)

| Option | Default | Description |
| --- | --- | --- |
| `SELECTED_R, SELECTED_G, SELECTED_B` | `0.843, 0, 1` | Border colour of the selected slot or preview tile |
| `SELECTED_THICKNESS` | `3` | Border thickness of the selected slot, in pixels |
| `HIGHLIGHT_ALPHA` | `0.12` | Strength of the white hover / selected overlay on slots (ElvUI's default is 0.3) |
| `DROPDOWN_WIDTH` | `130` | Width of the dropdown boxes |
| `DROPDOWN_HEIGHT` | `22` | Height of the dropdown boxes |
| `SUBCLASS_MENU_DOWN` | `9` | Moves the item type dropdown down so it lines up with the tabs |

### EnhancedStackSplit (`skins/EnhancedStackSplit.lua`)

| Option | Default | Description |
| --- | --- | --- |
| `BTN_H` | `20` | Height of the numbered and control buttons |
| `MAIN_H` | `22` | Height of Okay, Cancel and the "1" button |
| `GAP` | `2` | Gap between neighbouring buttons |
| `MAIN_Y` | `36` | Vertical position of the Okay / Cancel row |
| `ROW1_TOP` | `21` | Top edge of the first button row (2-9) |
| `ROW_PITCH` | `23` | Distance between button rows |
| `BG_PADDING` | `5` | Space between the last row and the bottom of the backdrop |
| `MAX_BUTTONS` | `24` | How many of the addon's numbered buttons are checked |
| `HIDDEN_AMOUNTS` | `{}` | Amounts to remove, e.g. `{ ["100"] = true }` drops the 100 button |

### Auctioneer Suite (`skins/AuctioneerSuite.lua`)

| Option | Default | Description |
| --- | --- | --- |
| `PROGRESSBAR_OFFSET_Y` | `14` | Moves the scan progress bars up by this many pixels so they don't cover the Configure / Close Sidebar buttons. `0` keeps Auctioneer's position |

### Mail Outbox (`skins/MailOutbox.lua`)

| Option | Default | Description |
| --- | --- | --- |
| `WINDOW_TEMPLATE` | `"Transparent"` | Background of the history window: `"Transparent"` or `"Default"` (solid) |
| `ROW_HIGHLIGHT` | `nil` | Row hover colour `{ r, g, b, a }`. `nil` uses ElvUI's value colour at 30% opacity |
| `HEADER_TEXT_COLOR` | `{1, 0.82, 0}` | Colour of the column titles |

### RaidBuffStatus (`skins/RaidBuffStatus.lua`)

| Option | Default | Description |
| --- | --- | --- |
| `DASHBOARD_SCALE` | `1.0` | Dashboard window scale |
| `TALENTS_SCALE` | `1.0` | Talents window scale |
| `OPTIONS_SCALE` | `1.0` | Options window scale |
| `DASHBOARD_ALPHA` | `1.0` | Dashboard background opacity |
| `TALENTS_ALPHA` | `1.0` | Talents window background opacity |
| `OPTIONS_ALPHA` | `nil` | Options window opacity (`nil` uses ElvUI's default transparency) |
| `TALENT_ICON_SIZE` | `20` | Icon size in the talents window |
| `TALENT_ROW_GAP` | `6` | Space between rows, in pixels |
| `TALENT_DIVIDERS` | `true` | Draw a thin line between entries |
| `TALENT_ICON_GAP` | `1` | Gap between the specialisation icons |
| `TITLE_FONT_SIZE` | `10` | Font size of the "RBS v3.xxx" title on the dashboard |

`DASHBOARD_SCALE` and `DASHBOARD_ALPHA` are only starting values. The in-game Scale / Opacity sliders (under the dashboard, or in **Settings for > RaidBuffStatus**) save their own values (`skinScale`, `skinAlpha`) in the RaidBuffStatus profile, and those take priority once the sliders have been used. **Reset RaidBuffStatus** clears them.

### Skillet (`skins/Skillet.lua`)

| Option | Default | Description |
| --- | --- | --- |
| `START_COLLAPSED` | `false` | Collapse every recipe category when you open a profession or switch to another one |
| `ROW_GAP` | `10` | Space between the Collapse all button, "Hide uncraftable" and "Hide trivial" |
| `ICON_WIDTH` | `22` | Width of the +/- icon (and the space before its text) on the Collapse all button |

The row above the recipe list is laid out as: Collapse all / Expand all button (as wide as its longer label), then "Hide uncraftable", then "Hide trivial".

## Adding a skin

1. Add the addon name to `CUSTOM_SKIN_NAMES` in `core.lua` so it gets a checkbox.
2. Create `skins/<Name>.lua`.
3. Add that path to the `.toc`.
4. In the skin, skip work when the toggle is off:

   ```lua
   if E.private and E.private.addOnSkins and E.private.addOnSkins.<Name> == false then return end
   ```

Skins should run after ElvUI has initialised (`PLAYER_LOGIN` or later), because ElvUI's API and database are not ready before then.

## Troubleshooting

- **Addon loads but no skin applies:** restart the client fully (see the note above), then check that the files exist in `skins\`.
- **Check that it loaded:** `/run print(IsAddOnLoaded("ElvUI_CustomSkins"), ElvUI[1].CustomSkins ~= nil)` should print `1 true`.
- **Check individual skins:** `/run print(DressMe_SkinLoaded, EnhancedStackSplit_SkinLoaded, RaidBuffStatus_SkinLoaded)` should print `true true true` when the skin files are loaded.
- **Check the Auctioneer fix:** `/run local E=ElvUI[1] local d=E.private.addOnSkins print("file:",E.CustomSkins and E.CustomSkins.auctioneerFixHooked,"suite:",d.AuctioneerSuite,"fix:",d.AuctioneerFix)` prints whether the skin file replaced AddOnSkins' callback and the state of both toggles.
- **Check the Mail Outbox skin:** `/run print("file:", MailOutbox_SkinLoaded, "tab:", MailOutboxMailFrameTab and MailOutboxMailFrameTab.moSkinned, "toggle:", ElvUI[1].private.addOnSkins.MailOutbox)` should print `true true` and a toggle that is not `false`. The tab is skinned once the addon has created it (at login).
- **Check the Skillet fix:** `/run print(ElvUI[1].CustomSkins.skilletFixHooked)` should print `fixed skin applied`. If it prints `nil`, the file isn't loaded: restart the client fully.
- **Lua errors:** enable them with `/console scriptErrors 1` and include the error text when reporting an issue.

## Notes

- The checkboxes are always listed, whether or not the target addon is installed. The **Settings for** dropdown only lists skins whose addon is installed.
- The Skillet fix only replaces AddOnSkins' Waterfall-1.0 library skin (Skillet's options window). Skillet's main window is still skinned by AddOnSkins' own Skillet skin; ElvUI_CustomSkins adds the border colour and the Collapse all button on top of it.
- The Auctioneer fix only replaces AddOnSkins' main Auc-Advanced skin. Its separate Auc-Filter-Basic and Auc-Stat-Histogram skins are unchanged.
- EnhancedStackSplit's skin removes the XL toggle button and keeps the expanded layout on.
- The Mail Outbox skin targets the 1.0.3 rewrite. The history window and its table are built the first time the history is opened, and are skinned at that moment.
