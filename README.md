[![UI - GameSpice addon](https://raw.githubusercontent.com/gamespice-platform/ui/main/docs/banner.png)](https://moddingcommunity.com/a/11-gs-ui)

Screens, HUD and menus for a Godot 4.7+ game, with no art assets. A screen stack that works out z-order, input blocking and mouse mode from one place, a settings panel generated from any `GSConfig`, a rebinder with conflict detection, and data-driven HUD widgets.

A GameSpice addon, MIT licensed, built with Claude Code. Run `examples/ui_selftest.tscn` and `examples/form_selftest.tscn` headless to test it. Every game in [Zee's Games](https://zeesgames.com) draws its menus and HUD with it on live servers. Bug reports go to the [issue tracker](https://github.com/gamespice-platform/ui/issues).

## Screenshots

Rendered from the addon's own screenshot scene (`tools/screenshot.sh`).

| HUD pieces | HUD pieces, light theme |
| --- | --- |
| ![HUD pieces](https://raw.githubusercontent.com/gamespice-platform/ui/main/docs/img/hud-pieces.webp) | ![HUD pieces in the light theme](https://raw.githubusercontent.com/gamespice-platform/ui/main/docs/img/hud-pieces-light.webp) |

| Ballot panel | Table view as a scoreboard | Chat window with the emoji picker |
| --- | --- | --- |
| ![Map vote ballot](https://raw.githubusercontent.com/gamespice-platform/ui/main/docs/img/ballot.webp) | ![Scoreboard table](https://raw.githubusercontent.com/gamespice-platform/ui/main/docs/img/scoreboard.webp) | ![Chat window](https://raw.githubusercontent.com/gamespice-platform/ui/main/docs/img/chat.webp) |

## Install / Getting started

1. Get [Godot 4.7+](https://godotengine.org/download).
2. Either use [GameSpice Bootstrap](https://github.com/gamespice-platform/bootstrap), which clones every project and links the addons, or copy `addons/gs_ui/` and [GameSpice Core](https://github.com/gamespice-platform/core)'s `addons/gs_core/` into your project and enable both in *Project > Project Settings > Plugins*.

```bash
git clone https://github.com/gamespice-platform/ui
cp -r ui/addons/gs_ui your-project/addons/   # then enable the plugin (with core and input)
```

GameSpice Core and GameSpice Input are the dependencies (plus Profile). `GSInputBinding` forwards to Input's `GSInputText` and `GSInputMap` instead of keeping a second copy of the key-name and `InputMap` code; link `addons/gs_input` next to `addons/gs_core`.

## What it does

| Feature | State |
| --- | --- |
| Screen stack: z-order, input blocking and mouse mode in one place (`GSScreenStack`) | Works |
| Theme from a palette and a scale (`GSUiTheme`) | Works |
| HUD widgets: stat bars, crosshair, ammo, hit markers, damage numbers, feed | Works |
| Settings panel generated from a `GSConfig` | Works |
| Rebinder with conflict detection (`GSBindingsPanel`) | Works |
| Chat window, table view, ballot panel | Works |
| Form kit | Works, see `docs/form.md` |

## Use

```gdscript
var stack := GSScreenStack.new()
add_child(stack)
stack.register(pause_menu)
stack.register(settings_screen)

hud.bind_stack(stack)

# A settings screen, from the config you already have.
settings_panel.bind(server_config)

# A health bar, from the health you already have.
health_bar.bind(func(): return health.health)
```

`GSScreenStack` derives z-order, input blocking, mouse capture and the back key from one stack whenever it changes, so you do not get a pause menu that is visible but not focused or an escape key that closes two screens.

GameSpice UI ships no textures, fonts or nine-patches and knows nothing about GameSpice Match or GameSpice Combat. The theme is generated from `StyleBoxFlat`s, the kill feed takes coloured string fragments and the scoreboard takes rows of dictionaries.

## What is in it

| Class | What it is |
| --- | --- |
| `GSScreenStack`, `GSScreen` | What is open, in what order, and who gets input. |
| `GSUiTheme` | A whole `Theme` from a palette and a scale. |
| `GSHud`, `GSHudWidget` | The always-on layer, and widgets that pull a value rather than being pushed. |
| `GSStatBar` | Health, armour, ammo. |
| `GSCrosshair` | Opens by the actual spread angle through the actual camera projection. |
| `GSStarfield` | A parallax starfield drawn into any `CanvasItem`. |
| `GSFeedView` | A self-expiring list of coloured fragments, for a kill feed or chat. |
| `GSChatWindow` | A chat box: a fading log, a line to type in, and a key that opens it. |
| `GSTableView` | Rows and columns: scoreboard, server browser, ban list. |
| `GSVitals`, `GSAmmoCounter`, `GSScoreStrip` | The glance HUD: health and armour, `magazine \| reserve`, the clock with optional score plates. |
| `GSHitMarker`, `GSDamageNumbers` | Hit ticks (red on a kill) and numbers that rise off where a hit landed. |
| `GSKeyPrompt`, `GSKeyHints` | "Open door [E]" and a column of keys, drawn from the player's binding. |
| `GSBallotPanel` | A GameSpice Vote ballot on the HUD, by number key, click or both, with a countdown and voters' avatars. Emits `chosen`. |
| `GSSettingsPanel` | Builds itself from a `GSConfig`. Never shows a secret. |
| `GSBindingsPanel` | Rebinding with conflict detection, in a file that survives a restart. |
| `GSInputBinding` | One binding as text (`"Y"`, `"Shift+A"`, `"Mouse 1"`) and back. |

## Theme

The default look is the console's (`GSUiTheme.console()`). Restyle every screen, the Tab scoreboard and the settings form with one `GSUiTheme` resource on `GSScreenStack.ui_theme`, or live with `set_ui_theme()`; tokens are listed in [docs/hud.md](docs/hud.md#the-console-look-is-the-default-theme-api-33).

## Settings panel

`GSSettingsPanel` reads the `@export` annotations the config already has (keys, types, ranges, enum choices, groups) and builds the controls, so a screen never drifts from the config. It skips `sensitive_keys()`, since secrets end up in screenshots. Edits are held until `apply()`, and an invalid set is rolled back entirely.

## Chat window

It knows nothing about chat: it takes coloured fragments to draw and emits the string somebody typed. `open_action` is an `InputMap` action (`Y` by default), so players rebind it.

```gdscript
var chat := GSChatWindow.new()
chat.submitted.connect(func(text: String, _channel: StringName) -> void:
    link.send_chat(text))
chat.opened.connect(func(_c: StringName) -> void: controller.suspended = true)
chat.closed.connect(func() -> void: controller.suspended = false)
add_child(chat)
```

Connect `opened` and `closed` to whatever suspends your controller. A focused `LineEdit` keeps keys out of `_unhandled_input` but not out of `Input.is_action_pressed`, so without it typing "sw" walks the player backwards. Long lines wrap at word boundaries, and `max_lines` counts drawn rows, not messages.

### The modern look

The box draws in the console look by default: a `plate` backdrop with the theme's edge and radius while open, a mono face, dim timestamps, an accent name for your own lines, `[CHANNEL]` chips, and the entry styled like the console's line edit. Everything follows `GSUiTheme` (set `theme` on the box to swap at runtime).

| Setting | Default | Meaning |
|---|---|---|
| `show_timestamps`, `show_channel_tags`, `highlight_own` | on | Clock, `[TEAM]` chip, accent own name |
| `own_name`, `mention_name` | empty | Who is "me"; `@mention_name` is highlighted and emits `mentioned(speaker, text)` |
| `group_by_sender`, `group_window_sec` | on, 0 | Same sender in a row shows the name once (0 = no time limit) |
| `show_tabs` | on | A tab per channel filters the open history (`set_filter`) |
| `hover_history` | on | Hovering the closed log shows the history |
| `emoji_enabled`, `show_picker`, `suggest_max` | on, on, 0 | Emoji font fallback, picker button, `:shortcode:` strip (0 = all matches, Tab completes) |
| `make_links` | on | Links are clickable only when the server policy allows them; emits `link_clicked(url)` |

Pass the channel with `add_said(speaker, text, colour, text_colour, channel)` and `add_message(parts, channel)`.

### Emoji and links are the server's policy

The window starts with emoji on and links off (what an older server implies). With GameSpice Chat one call, `window.follow_client(client)`, is all a game does: the router puts the policy first in the joining client's backlog (`policy_in_backlog`), `GSChatClient.receive_backlog` applies it and `policy_changed` reaches the window. Any other source calls `window.set_policy(emoji, links)`. With emoji off the picker and suggestions hide and `submitted` never carries one. Shortcodes (`GSChatEmoji`, about 120 names) expand before the line is sent, so the server only sees characters.

Emoji are drawn through a font fallback: a `SystemFont` over the platform's colour emoji faces. A web export has no system fonts, so a game ships an emoji font and sets `GSUiTheme.emoji_font` (stored as the `emoji` font of the `GSChat` theme type); the addon ships no art.

| Theme token | Used for |
|---|---|
| `plate`, `plate_edge`, `plate_radius`, `plate_border` | Open backdrop |
| `faint`, `accent`, `highlight`, `text`, `field` | Timestamps, own name and links, mentions, own body, entry fill |
| `emoji_font` | Emoji fallback face |

## Widgets pull

A `GSHudWidget` holds a `Callable` that reads the value, by default ten times a second. A bar wired to a signal misses changes that happened before it existed, and fires repeatedly when several things change in one tick. There is an immediate path for anything where lateness would be wrong.

## Testing

Import the project once, then run `examples/ui_selftest.tscn` and `examples/form_selftest.tscn` headless with Godot. They run offline, render nothing and exit non-zero on failure. Further docs are in [docs/](docs/README.md).

## Used by

### Zee's Games

Zee's Games is a collection of games I made on GameSpice, for demonstration and for fun. They show what the platform can do, and they run on live servers you can join. Anybody can create games on GameSpice, and each addon is its own repository and can be used separately from the games and from the rest of GameSpice.

These games vendor this addon:

- [Fatal Contact](https://zeesgames.com/fatal-contact)
- [Airdrift](https://zeesgames.com/airdrift)
- [Playlot](https://zeesgames.com/playlot)
- [Hungario](https://zeesgames.com/hungario)
- [Buses From Hell](https://zeesgames.com/buses-from-hell)
- [Smash Copter](https://zeesgames.com/smash-copter)
- [Zombie Zone](https://zeesgames.com/zombie-zone)
- [Hide n Seek](https://zeesgames.com/hide-n-seek)
- [Prop Hunt](https://zeesgames.com/prop-hunt)
- [Murder Mystery](https://zeesgames.com/murder-mystery)
- [Deathrun](https://zeesgames.com/deathrun)
- [Wipeout](https://zeesgames.com/wipeout)
- [Dangerous Delivery](https://zeesgames.com/dangerous-delivery)
- [Look At Me](https://zeesgames.com/look-at-me)

The whole collection is at [zeesgames.com](https://zeesgames.com).

## Credits

The one exception to "no art" is an optional weapon icon sheet. `GSIconSet` works without it; `GSWeaponIcons.stock()` adds it.

| Asset | Author / source | Licence |
| --- | --- | --- |
| Weapon icon sheet (18 kB) | Jestan, [The Ultimate Weapons Pack](https://jestan.itch.io/weapons-pack) | CC0 1.0 |
| Bow, crossbow, spear and shield sprites (1 kB) | Drawn for this addon (`icons/own/`) | CC0 1.0 |

The itch.io page says CC0, and the author confirms in its comment thread that the licence file inside the zip is outdated. Details in `addons/gs_ui/icons/jestan/CREDITS.md`.

## Documentation

- [`docs/README.md`](docs/README.md): index of the docs.
- [`docs/screens.md`](docs/screens.md): screens, the stack and the panels.
- [`docs/hud.md`](docs/hud.md): HUD widgets and the theme.
- [`docs/form.md`](docs/form.md): the form kit.
- [`docs/loadout-bar.md`](docs/loadout-bar.md): slots and layouts.
- [`docs/testing.md`](docs/testing.md): testing an addon that draws.
- [`docs/history.md`](docs/history.md): The bugs, and how each looked.
- [`docs/hit-feedback-study.md`](docs/hit-feedback-study.md): Item dedupe-progress-hud-fx.

## Status

GameSpice is still a big work in progress and in active development. A lot of it works, but it is not ready yet.

GameSpice and the games built on it are now over 1.5 million lines of code as a whole. There is a lot to it, and that is a big part of why things take time. It is developed by one person right now, [gamemann](https://github.com/gamemann).

Expect rough edges and breaking changes. No dates are promised. Report problems on the [issue tracker](https://github.com/gamespice-platform/ui/issues).

## Licence

MIT licence, see [LICENSE](LICENSE). The only closed part of the [**GameSpice**](https://gamespice.net) platform is the web back end; you can use your own instead of GameSpice's.
