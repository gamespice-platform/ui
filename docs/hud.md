<p align="right"><a href="README.md">← Back to docs</a></p>

# HUD widgets and the theme

## Weapon icons

`GSIconSet` (`addons/gs_ui/icons/`) answers an icon by id, else by type tag, from a sprite sheet cut into cells, trimmed to the opaque pixels so a small sprite is not drawn small by its margin. Overrides (`override`, `load_overrides`) win over the sheet and may be per profile (`profile`); `flat` redraws every icon as one colour for a UI the pixel art would clash with; `silhouette_for` gives a flat copy to draw as a halo, which is what keeps dark sprite outlines readable on dark plates. `GSWeaponIcons.stock()` is the set with Jestan's CC0 sheet and thirty-six type tags, plus this addon's own bow, crossbow, spear and shield (`OWN_TAGS`, `icons/own/`, added with `map_from`); a game aliases its weapon ids to tags. Draw with `GSIconSet.pixel_perfect(canvas)` (nearest filtering) or enlarge by an integer first. Not here: which game weapon is which tag (the game's table), and the 3D view models these 2D side-on sprites cannot replace.

## Ships no art, names nothing outside GameSpice Core

The one exception is the optional icon sheet above (18 kB, CC0, credited in `icons/jestan/CREDITS.md`, with four sprites of our own in `icons/own/`).

`GSUiTheme` generates a whole `Theme` from `StyleBoxFlat`s and a palette. An addon that shipped textures would impose its art on every game that installed it, and the first thing anyone does is replace it. A game with a designed theme assigns one and `GSUiTheme` is never used; a game that wants to ship today gets something legible.

`build()` returns a **fresh** `Theme` every call. A `Theme` is mutable and shared, so handing out one instance means a game that tweaks one window tweaks both.

The same rule applies to types:

- `GSFeedView.add_kill` takes strings and colours, not a `GSKillFeed.Entry`.
- `GSTableView` takes columns and rows of dictionaries, not a `GSScoreboard`.
- `GSStatBar` and `GSCrosshair` take `Callable`s, not a `GSHealth` or a `GSWeaponBallistics`.
- `GSChatWindow` and `GSBallotPanel` take dictionaries and emit what was typed or chosen.

`GSTableView.scoreboard_columns()` is the one concession: the standard columns as data, so a game does not reinvent them, without GameSpice UI knowing what fills them.

## Widgets pull, and the throttle is the point

A widget wired to a signal misses the change that happened before it was created and fires four times when four things change in one tick. `GSHudWidget` holds a `Callable` and re-reads on a throttle.

Without the throttle a HUD re-lays-out text at frame rate to show a number that changes twice a second. `refresh_on_change` is the escape hatch for anything where lateness is a lie rather than a delay: health during a burst, ammo mid-magazine.

`GSStatBar` eases the *bar* and never the *number*. Lag on a bar is a readability feature: a hit that takes a third of your health is legible as a slide and invisible as a jump. Lag on the number is a lie about the current value. The easing is exponential, not linear: a linear catch-up takes as long for a one-point change as a hundred-point one, which reads as a bar that is broken for small hits.

## The crosshair does the real projection

`gap_pixels()` = `base_gap + (viewport_height/2 / tan(fov/2)) * tan(spread)`.

A crosshair that opens by an arbitrary factor is *worse* than a fixed one: it tells the player something confident and wrong. `fov_degrees` is exported because a crosshair that assumes 90 is wrong at every other setting.

`suppressed`, not `hidden`: `Control` already has a `hidden` and redefining it is a parse error. It is also not `visible`, deliberately: a scoped crosshair keeps refreshing so a game reading `gap_pixels()` for a scope reticle still gets an answer.

## The crosshair fades while aiming down sights

Christian's first play test (2026-10-11): the dot crosshair stayed on over the iron sight, two aiming marks that disagree. `aim_source` is a `func() -> float` returning the weapon's aim fraction (zee-gs-weapons' `ZeeViewModel.aim_fraction`, bound by the game, because this addon names nothing outside gs-core), or a game pushes it with `set_aim`. The crosshair's opacity is `opacity_for_aim(fraction, aim_hide_by)`: 1 at the hip, gone by `aim_hide_by` (0.5, halfway up the raise, when the sight is what the player looks through), eased with a smoothstep; `aim_opacity` then follows that over `aim_fade_sec` (0.08 s), so a weapon switch that drops the fraction to 0 at once still fades the crosshair back in rather than snapping it. The aim fraction is itself a ramp over the weapon's aim time, so the fade tracks the raise. A scope is unaffected: the game still hides the crosshair for its own reticle. `opacity_for_aim` is static for a game that draws its own dot.

## The crosshair hides while the viewer is dead (API 14)

A dead, spectating or kill-view viewer has nothing in hand to aim, so `GSCrosshair` draws nothing unless the viewer's player is alive. `alive_source` is a `func() -> bool` read every frame (the game binds its player's `is_alive`; this addon names nothing outside GameSpice Core), or a game pushes it with `set_alive`. Default on; `hide_when_dead = false` opts out. `is_shown()` is the one answer, shared with `_draw`.

## `GSTableView`

A `VBoxContainer` of `HBoxContainer`s, never a `GridContainer`: a grid gives every column the same width whatever ratio a cell asks for (`size_flags_stretch_ratio` is read by a `BoxContainer` and nothing else). The columns line up across rows because every row is built from the same ratios at the same width.

An absent column `width` is an equal share; zero means "shrink to the content" and turns `clip_text` off with it. (`SIZE_FILL` alone collapses a clipped `Label` to nothing, because `clip_text` sets its minimum size to zero.)

An icon column (`"kind": &"icon"`, a `Texture2D` per row) puts an avatar beside a name; a row with no picture keeps the column's width, so the columns after it do not shift.

## The console look is the default theme (API 33)

`GSUiTheme.console()` is the in-game console's look: near-black panel at 0.88 opacity, 1px white-7% edge, 2px bottom edge, square top and round bottom, soft shadow, ghost buttons, dark inset fields, cyan accent. `GSUiTheme.default_theme()` returns it; `GSScreenStack.ui_theme` null means it. The scoreboard, settings and pause screens, and the settings form (`GSFormTokens.from_theme`) all read the same object, so one theme restyles all of them.

| Token | Meaning |
| --- | --- |
| `title_bar` | the Tab scoreboard's title is a header bar: small accent capitals left, player count right, hairline (API 36) |
| `ghost_buttons` | buttons are flat, washed on hover, accent when pressed; adds `GSPrimary` |
| `panel_opacity`, `border_bottom`, `corner_top`, `shadow_color`, `shadow_size` | panel chrome; neutral defaults leave dark/light/space unchanged |
| `radius_chip`, `radius_pill` | chip and solid-button radii (-1 derives from `corner`) |
| `field_fill`, `field_outline` | inset field look (transparent falls back) |
| `row_hover`, `chip_alpha` | table hover wash; own-row accent chip |
| `header_text`, `text_faint`, `text_on_accent`, `mono_font` | header colour, faint text, ink on accent, the table font |
| `tag_error`, `tag_warn`, `tag_good`, `tag_debug`, `tag_trace`, `tag_stamp`, `tag_chip_ink`, `tag_hint`, `tag_more` | level colours (ping, ERR, WRN, ...) |

Switch at runtime with `GSScreenStack.set_ui_theme(theme)` (null is the default; `ui_theme_changed` fires and screens get `_on_ui_theme`). A game overrides by assigning a `GSUiTheme` resource (`.tres`) to `GSScreenStack.ui_theme`, or `GSScoreboardScreen.look` / `GSSettingsPanel.look` for one screen. `GSTableView.apply_theme(theme)` styles a table; a column key `"tone": &"ping"` colours by level, `&"team"` by the row's `"team_colour"`. `GSScoreboardScreen.max_rows` is 0 (all rows) unless set.

## The server list and the Gamespice look (API 24)

`GSServerList` is the window GameSpice Browser deliberately does not ship: a heading, a search, an address box, one focusable row per server and a Join button. Rows are dictionaries in `GSBrowserEntry.to_row()`'s keys, so it names nothing outside GameSpice Core.

- **Selecting is not joining.** A row press selects; Join joins. A list where a tap joins is a list where a mis-tap leaves the menu.
- **Rows are kept by address and updated in place.** A refresh lands every second or so; rebuilding the rows would drop a pad's focus on every one.
- **A phone width stacks the columns** (`compact_below`, 0 never). `max_rows` 0 draws every row.

`GSUiGamespice` is the platform's look, opt-in: the tokens, the glass card, the focus ring, the primary button's glow, list rows and `fit_factor` (how far to scale a canvas so a card reads at desktop size on a phone). The web shell's `TmcShellStyle` and GameSpice Menu's `gamespice` theme use the same values. `GSUiTheme.console()` is the default look of the stack (see below); `dark()`, `light()` and `space()` stay.

## The chat box

`GSChatWindow`: a log that fades, a line to type in, and a key that opens it.

**It is here rather than in gs-chat for the reason `GSFeedView` is here.** gs-chat is the decision layer (who hears a line, what it may contain, what name is drawn beside it) and it ships no art on purpose. A chat box is not a `GSScreen`: a screen is modal and takes the whole display, and a chat box is eight lines in a corner that has to leave the game visible behind it. That is a HUD widget. It knows nothing about chat: it takes coloured fragments to draw and emits the string somebody typed (`submitted`); a game feeds arriving lines back through `add_message`.

- **The open key is an action, not a key.** `open_action` names an `InputMap` action so the binding is the player's. A hardcoded key is a key nobody can move, on a keyboard whose Y is somewhere else.
- **It never consumes keys in `_input`.** Godot delivers an event to `_input`, *then* to the focused control. What keeps keys out of a game is the focused `LineEdit` itself; escape, recall and the channel cycle are handled in `gui_input` on the entry, ahead of it.
- **Its pieces are built on demand**, so a line added before `_ready` (or from `SceneTree._initialize`, where nothing is in the tree) survives. The suite asserts it.
- **Every offset is set explicitly, after the anchors.** `anchor_right = 1.0` on a fresh `Control` recomputes the offsets to preserve the current rectangle, and a control built in code has none, so it stays nought pixels wide. See [bugs-found](../../../docs/bugs-found.md).
- **The log wraps, which `GSFeedView` does not.** A chat line is up to the server's 127 characters. `_wrap` splits at word boundaries, keeping each fragment's colour, so a wrap inside what somebody said does not take the speaker's colour with it. It wraps rather than truncating: chat is the one place where the text *is* the content.
- **`max_lines` bounds rows, not messages, and the box's height is derived from it.** Two numbers for one thing disagree, and the way they disagree is a log drawn through the field somebody is typing in. The log is anchored to the bottom and resized as lines arrive.
- `margin_left` and `margin_bottom` are separate because the thing in the way is never in both directions (a game with health in that corner lifts the box and keeps the left edge).
- **The one chat thing it knows is the player's own block list (`!sm` / `/sm`).** `sm` must never reach the server, or the muted player could be told, and every game sends what `submitted` emits by its own path; the one place that stops it in all of them is before the signal. A line `self_mute.claims_chat()` takes is run (`handle_chat`), its reply drawn in `self_mute_colour`, and never emitted; `add_said` drops a line from a speaker `is_muted()` names, for games that draw without gs-chat's client. The list is gs-chat's `GSChatSelfMute`, found as the registry's `gs_self_mute` or by path and duck-typed, so gs-ui still depends on gs-core alone. `self_mute_enabled = false` turns both off.

- **Modern look (API 35).** `GSChatWindow` extends `GSChatLook` (the settings), draws through `GSChatStyle` (fragments), `GSChatAssist` (tabs, shortcode strip, picker) and `GSChatEmoji` (shortcodes, font fallback). Colours, radius and edge come from `GSHudPiece` theme tokens, so `console()` is the default and a runtime `theme` swap restyles it. Emoji and links follow the server policy through `set_policy`; an older server never sends one, so emoji stay on and links off. See the README for the settings table.

## Outlines, because a game is not one colour

`GSFeedView.outline_size`, off by default, and passed through by `GSChatWindow`. White text disappears over pale ground in bright light, black text over a dark map, and a panel behind the text covers a rectangle of the thing the player is trying to see. Measured in mg-buses-from-hell (pale sand under a low sun): three chat lines in three colours, all unreadable, in a frame where every property was correct.

## A ballot on the HUD

`GSBallotPanel`: numbered options a player picks with a number key or a click, a countdown, and every voter's avatar sitting on what they chose, sliding to another row when they change their mind. It takes a dictionary (GameSpice Vote's `GSVoteBallotView` state) and emits `chosen(index, id, command)`; what a choice turns into is the host's.

**It touches `Input.mouse_mode`, the one exception to "the stack owns it".** It is not a screen: a ballot is a widget over a live game, and pushing a screen would stop the player moving. Under `pointer` or `both`, `pointer_key` (F3) frees the mouse and the panel restores **the mode it found**, not "captured": a 2D game or a game in a menu must not have the mouse taken by a ballot closing. A game that recaptures the mouse every frame will fight it.

**The number keys are consumed in `_input`, and only those**, and nothing at all while a `LineEdit` or `TextEdit` has focus: "gg 1" typed in chat is not a vote. A game that POLLS `Input` for weapon slots still sees the key, because the engine updates action state before any node hears the event; `ballot_input: pointer` is the server's answer for a game whose number keys matter.

**A game makes room for it by reading a group, not by being told.** The panel is usually drawn by something the game did not build: a client shell's overlay over a delivered game, in a column down the right-hand side. A top-right leaderboard and a wide lot screen sat under it unread, and the shell has no way to reach into a game. So every panel is in the group `gs_hud_cover` (`GSBallotPanel.COVER_GROUP`), and a game, each frame, takes the rect of every member that `is_visible_in_tree()` (through `get_global_transform_with_canvas()`, then into its own HUD's space, because a `GSHud` is inset and scaled) and keeps its widgets off it. The game spells the group as a string: a delivered pack runs on the shell's GameSpice UI, and a constant an older shell lacks is a parse error where a missing group is just nothing to avoid. Any other widget that holds screen space over a game may join the same group. game-hungario (the leaderboard shrinks to fit above the column) and mg-dangerous-delivery (the lot narrows to the left of it) are the first readers.

**The local player's click outranks the server for a round trip, and a result snaps.** `choose()` moves the local avatar at once; a server state sent before the server heard the click can arrive after it, so for `PENDING_MS` (3 s), on the same options in the same order, a state that disagrees does not take the click back (one that agrees confirms it, and after that the server's word is the vote). A closed state with a result snaps every avatar onto its row: a ballot decided by the click that closes it (one voter, or the last vote needed) is drawn a frame or two after the click, and a rendered game-vote frame showed the voter's avatar mid-slide, a row short of the marked "Don't change". Without the hold, a stale state followed by a close on the click left the result showing the voter on the row they had left, with nothing after it to correct it.

**It draws itself.** Avatars travel across rows, and a container would fight every one of them; rows, labels and discs are `_draw`, and the hit test is the same rects. A picture avatar is a textured polygon (a Control cannot clip one draw call to a circle); a voter with no picture is a disc coloured from their id by golden-ratio hue, because neighbouring ids hash to neighbouring numbers and a plain modulo drew nine people in two colours. Labels are cut with an ellipsis, never mid-word.

## The glance pieces

`GSVitals`, `GSAmmoCounter`, `GSScoreStrip`, `GSHitMarker`, `GSDamageNumbers`, `GSKeyPrompt`, `GSKeyHints`, `GSWeaponIconPlate` and `GSStatusLines`, all on `GSHudPiece`. They were game-fatal-contact's "glance" HUD (`game/fc_hud_glance.gd` and the feedback classes in `fc_hud.gd`, 2026-10-10), and moved here once more than one game drew its own version of each.

- **Values in, never a game object.** Each piece draws from what it is handed (`show_vitals`, `show_ammo`, `show_clock`, `flash`, `add`), so a suite drives one alone and a render tool puts one up with chosen numbers. The host reads its game once a frame.
- **Readable over a pale map.** Bold text with an outline in the theme's `ink`, on a translucent `plate`. The first FC HUD drew thin regular-weight text straight over white tiles and the health, ammunition and key hints all but vanished.
- **Theme-driven, with defaults that need no theme.** Colours are theme colours on the type `GSHudPiece` (`COLOUR_KEYS`: `plate`, `plate_edge`, `text`, `dim`, `low`, `good`, `highlight`, `ink`, `keycap`, `keycap_text`, `keycap_edge`) and one constant, `team_fill` (how much of a side's colour fills its score plate, in percent); an absent one is `GSHudPiece.DEFAULTS` / `DEFAULT_CONSTANTS`. `GSUiTheme.build()` fills every one from its palette (`highlight` is a palette colour), and makes `ink` the background, so a light palette draws dark numbers ringed in light. A theme `font` set on the type itself replaces the emboldened fallback font; it is looked up by name through the themes up the tree (`_theme_font`), never with `has_theme_font`, which answers yes for any name once a theme has a default font, as the engine's always does.
- **The default is the dark HUD.** Christian's first play test (2026-10-11) found FC's HUD "too similar to" a block-built platform shooter: pale see-through plates, white key caps, score plates painted bright blue and red. The defaults are now deep plates at 0.74 alpha, white words ringed in black, dark key caps with a light letter and a faint edge, and score plates tinted (`team_fill` 38) with the side's colour as the edge and a bar along the top. The bright look is a theme a player can pick (GameSpice Menu's "Arcade": `team_fill` 100, white caps), never the default.
- **A whole layer follows one theme, live.** `GSHudPiece.theme_from(colours, constants)` builds the `Theme` a game sets on the node above its pieces; every piece reads its colours when it draws, so setting a new one restyles the layer with nothing rebuilt. It also gives every plain `Label` under that node the theme's text colour outlined in its ink, because a game's own HUD lines are Labels and four games' were pale and unreadable over pale maps in the play test; a Label with its own colour keeps it and still gets the outline. GameSpice Menu's themes hand a game's root this theme on every theme change (`GSMenu.follow_hud`); a game's accent (`highlight`, `plate_edge`) is laid over it, so each game keeps its colour in every theme. `GSUiTheme` does not use it for its own whole-interface `Theme`: an outline on every menu Label is wrong.
- **The player's size.** `GSHud.user_scale` multiplies the fit (GameSpice Menu's `hud_scale` setting, 0.7 to 1.4); a plain `Control` root is scaled the same way through `GSHud.fit_control`, top-left anchored and sized to the frame divided by the scale so its children's anchors still reach the edges.
- **Scaled with the HUD, never laid out again.** Every number is in the HUD's units. `GSHud.fit_design` (1280x720 for these pieces) makes a `GSHud` place itself by hand and scale the whole layer by `GSHud.fit_scale` on a smaller frame (the short side's share, never under `fit_min`, never above 1). FC found the need standalone at 854x480, where the pieces ran into each other; one scale keeps every piece and every distance between them, and is the same answer a client shell's 1280x720 canvas gives. Zero, the default, is the old full-rect anchoring.
- **Out from under a ballot.** Each frame a piece reads every visible member of `gs_hud_cover` (the string, `GSHudPiece.COVER_GROUP`, for the reason in [a ballot on the HUD](#a-ballot-on-the-hud)) into its own space through the canvas transforms, and where one meets its `footprint()` does what `cover_mode` says: `DIM` (the default, to `cover_alpha`), `HIDE` or `IGNORE`. **Each cover is tested on its own**: merged, two covers in opposite corners cover everything between them (the first suite run found exactly that with a ballot left over from an earlier section). The hit marker and damage numbers are full-rect and default to `IGNORE`, since their rect always meets a cover. `GSHudPiece.covered_rect()` (merged) is for a host that moves its own widgets out of the way, as FC's weapon slots do.
- **Every piece says where it draws** (`footprint()`, its own space). A host collects them to check that no two meet at several frame sizes, which is how FC's layout check works.
- `GSVitals` eases the bar and never the number, exponentially, for the reason `GSStatBar` does; a first value is drawn at once, not eased in from full. A `bonus` (health that drains away) is drawn after the real fill, a `status` ("DOWN") replaces the number, and health is rounded up, because a player on 0.4 is alive. The bar is rounded with quarter ticks and a sheen, and `show_streak(count, full)` adds a gold killstreak row (`streak_format`, `streak_icon`; a `full` of 0 hides it) whose bar eases to the count; the host makes the box about 28 px taller for it.
- `GSScoreStrip.clock_text` rounds up, so a clock never says 0:00 with time left; FC's own clock rounded down. The score plates are optional: seven games draw a clock alone.
- `GSHitMarker` is flashed by the host from a hit the server confirmed, never the local prediction; a non-lethal hit does not turn a fresh kill marker white (pellets after the lethal one).
- `GSDamageNumbers` projects a world point through the viewport's camera (or `camera`) every frame, so a number stays on the body as the view moves; `add_at` takes a point in its own space for a 2D game. Hits on one victim within `merge_sec` add up.
- `GSWeaponIconPlate` (the carried weapon's sprite, right-aligned beside a `GSAmmoCounter`, shadowed, mipmapped) and `GSStatusLines` (stacked short text rows, `show_lines`, `effect_text` for "Haste x2  0:12") came from game-zombie-zone's and game-fatal-contact's own icon and status labels (2026-11-02); game-zombie-zone's HUD uses both (2026-11-09: its weapon plate and effect lines), game-fatal-contact still draws its own.
- `GSKeyPrompt` and `GSKeyHints` take the key's name from the host (the player's binding as text), never a letter written into the game.

### Which pieces moved, and which stayed in game-fatal-contact

Decided 2026-10-11 by grepping every game's HUD for its own version (`gs-ui-hud-pieces-1`). "Draws its own" is a hand-rolled equivalent today; "wants" is a game with the need and nothing on screen.

| FC piece | Games that would use it | Decision | Why |
| --- | --- | --- | --- |
| `Vitals` (+ two `GSStatBar`s) | FC; game-zombie-zone (bar, borrowed health, DOWN/DEAD); mg-smash-copter, mg-buses-from-hell, mg-wipeout, mg-deathrun (a bare number `Label`, red under a quarter); mg-prop-hunt (number on its disc) | moved: `GSVitals` | seven games draw health, each its own way |
| `AmmoCounter` | FC; game-zombie-zone (`"%d / ∞"` label); game-playlot wants one (carries the weapon pack, shows no count) | moved: `GSAmmoCounter` | three games; the endless reserve is zombie-zone's |
| `ScoreStrip` | FC (scores and clock); game-hide-n-seek, mg-prop-hunt, mg-smash-copter, mg-buses-from-hell, mg-wipeout, mg-deathrun, game-zombie-zone, game-hungario (a centred `"%d:%02d"` label) | moved: `GSScoreStrip`, plates optional | nine games draw a clock |
| `HitMarker` | FC; wanted by game-playlot, game-airdrift (combat maps) and game-zombie-zone, which all fire the weapon pack and confirm no hit on screen | moved: `GSHitMarker` | three more shooters |
| `DamageNumbers` | FC; the same three | moved: `GSDamageNumbers`, plus `add_at` for 2D | same consumers as the marker |
| `Prompt` | FC; game-hide-n-seek (door), mg-deathrun (trap), mg-look-at-me (`"[E] …"`), mg-prop-hunt (`"press %s"`), game-zombie-zone (kits) | moved: `GSKeyPrompt` | five games write the key into a sentence |
| `KeyHints` | FC; game-zombie-zone's kit line | moved: `GSKeyHints` | the prompt's keycap, and a second game |
| `make_room` / `covered_rect` | FC, game-hungario and mg-dangerous-delivery each read `gs_hud_cover` by hand | moved: `GSHudPiece.cover_mode`, `cover_rects`, `covered_rect` | three readers of one group |
| `fit_scale` / `fit_to_frame` | FC (HUD and chat box) | moved: `GSHud.fit_design`, `fit_scale`, `fit_to_frame` | every piece above is drawn in a 1280x720 design |
| `KillFeed` (weapon silhouettes) | FC; game-hungario uses `GSFeedView` | stays in FC | `GSFeedView` is the shared feed; the silhouettes are FC's generated art and no other game has weapon icons. An icon fragment in `GSFeedView` is the move when one does |
| `Portraits` + `PortraitCache` | FC | stays | renders FC's avatar rig into viewports; the ranked row can move once GameSpice User Avatar renders heads |
| `WeaponSlots` | FC | stays | FC's silhouettes, and its ballot tightening is tuned to FC's column; no other game shows carried slots |
| `AbilityBar` | FC | stays | FC's movement abilities |
| `MedalRow` | FC | stays | draws FC's medal enum and icons; no second game awards medals |
| `StreakMeter` | FC | moved: `GSVitals.show_streak` (API 17) | the row sits over the health bar |

**An extraction is finished when the last caller moves.** Each game above with a hand-rolled equivalent has a queue item `hud-pieces-<game>-1`; until it is done that game still draws its own, FC included.

## The round HUD skeleton (API 29)

`GSGameHud` is the `CanvasLayer` every Zee round HUD was copying: a click-through `Screen` root, the black `Blind` overlay a seeker or a dead player sits behind, a shout line that clears itself, a spectator line, and the call that tells GameSpice Menu which root and theme to follow. A game extends it, overrides `_hud_theme()` (its piece theme) and `is_blind()`, and keeps only what is its own.

| Member | What |
| --- | --- |
| `_build_screen()`, `_build_blind()` | the root, and the blind as its first child so every line draws over it |
| `_label(size)`, `_cover(name, colour)`, `_bar_at(colour, preset, l, t, r, b)` | a click-through outlined label, a hidden full-screen cover, a hidden bar at offsets |
| `dot_crosshair(alive)` | the 3 px dot every round game aims with, unparented; `alive` is the game's own rule |
| `shout(text, seconds)`, `tick_shout(delta)` | a line that clears itself |
| `set_watching(text)` | the spectator line; writes only when the text changes |
| `present_blind(delta)`, `fade(item, shown, delta)` | a quarter-second fade that writes nothing once settled |
| `changed(slot, key)`, `reset_changed()` | per-line integer keys, so a game formats a string only when its numbers move |

**Update on change, not per frame.** A HUD's `_process` runs every frame; a `"%d running" % n` there builds a string every frame for a number that changes a few times a round. Pack the numbers into one `int` key (`a * 1000 + b`) and format only when `changed(slot, key)` says so. `examples/game_hud_selftest.tscn` checks the skeleton offline.

## Deliberately not here

- **Transitions and animation.** `GSUiConfig.transition_sec` and `reduced_motion` are declared and nothing reads them. A tween that a headless test cannot observe, on a stack whose whole value is being deterministic, is a bad first thing to add.
- **Localisation.** Every string here is either a player-supplied name or a debug label. A game calls `tr()` (or GameSpice Locale) on what it passes in.
- **Gamepad focus navigation.** `GSScreen.initial_focus` grabs focus and Godot's own focus neighbours do the rest. A focus *ring* and edge-wrapping between containers is a real design problem and half of one is worse than none.
- **A console.** GameSpice Server has `GSConsole` and its command surface; the player's console is GameSpice Console. Rendering it here would make GameSpice UI depend on GameSpice Server.
- **A server browser's model.** The query client and list model are GameSpice Browser's; `GSServerList` is only the window, and takes the rows `GSBrowserEntry.to_row()` makes as dictionaries.
- **Nine-patch or textured styling.** See "ships no art". A game assigns its own `Theme` and every widget here obeys it.
- **Touch controls.** GameSpice Player Controller ships `GSFpsTouchSampler`, which turns fingers into commands and deliberately ships no layout. The on-screen buttons are a game's design.

## Name tags in a crowd (API 44)

`GSHealthTag` hangs over a player in the world, so three things can spoil it: your own hands, the next player's tag and the player standing too close.

| What | How | Who acts |
| --- | --- | --- |
| Hands and weapons are drawn over a tag | the tag's shaders test depth themselves: anything nearer the eye than `NEAR_AT` (1 m) covers it, a head or a wall further away does not | nobody; a wall within a metre of the eye covers a tag too |
| A tag near the eye stays small | `GSHealthTag.screen_max`, the most of the screen's height a tag may take (`SCREEN_MAX`, 0.035; 0 for no cap), kept by the shader | a game sets the static once |
| Tags do not cover each other | `GSTagDeclutter`: `add(tag)` for each tag, then `sweep(camera)`; an enemy's tag stays before a team-mate's, then the nearest, and the rest fade out until they have room | a game calls it about ten times a second, from a `Timer` or behind `due(delta)` |

A game with many tags queues them on a `GSHealthTagBatch` (`add`, then one `flush(camera, delta)` a frame): GameSpice Sim places, turns and draws them all in one call. A tag, a batch and the sweep all need GameSpice Sim.

Nothing here runs a script per frame: the shader does the first two and an engine tween the fade. `examples/health_tag_selftest.tscn` checks the rules; how a tag looks needs a real frame (`tools/screenshot_tags.sh` in game-fatal-contact).

## Loadout bar

`GSLoadoutBar` (`addons/gs_ui/hud/gs_loadout_bar.gd`, a `GSHudPiece`, API 26) is one horizontal row of slots, anchored at the control's right edge, with an optional weight bar over it. It came from game-zombie-zone's `ZzLoadoutBar` (2026-11-26). It takes values only, never a game object; the host builds the array each frame and an equal row redraws nothing.

`set_slots(Array)`, each element a Dictionary:

| key | type | meaning |
| --- | --- | --- |
| `key` | String | the key cap; `""` for none |
| `icon` | Texture2D | exactly one picture per slot; the used rect is cropped so a thin knife fills the slot, on a pale well with a pale rim so dark metal reads. `null` draws `glyph`, else `name` |
| `glyph` | StringName | API 28: `&"medkit"` or `&"pills"`, a picture drawn by `GSLoadoutGlyphs` for a slot with no model |
| `name` | String | shown only when there is neither icon nor glyph |
| `text` | String | small line under the icon (ammo, a count) |
| `selected` | bool | in hand: eased lift and accent edge |
| `low` | bool | line in the low colour |
| `empty` | bool | faint (vacant slot, used-up kit) |
| `accent` | Color | optional selected-edge colour (a medkit may be green) |
| `fill` | float 0..1 | optional progress bar along the slot's foot (hold to heal); it replaces the text line, and while any slot fills only that slot is accented |

`set_weight(carried, limit, pack, pack_max)` feeds the bar (value text on its own backing plate, `PACK SLOTS n`); `clear_weight()` hides it. `footprint()` is the drawn rectangle, for placing other pieces clear of it. Up to `MAX_SLOTS` (8) fit the minimum size; the row grows leftwards.

Colours come from the piece theme (`low`, `highlight`, `good`, `dim`, `text`, `plate_edge`).

### Layouts (API 27)

`set_layout(GSLoadoutBar.Layout.X)`; the default is `ROW`. The slot keys above apply to all three; weight is `ROW` only.

| layout | shape | extra |
| --- | --- | --- |
| `ROW` | the row above | |
| `STACK` | a column of plates down the right edge; key cap at the plate's right, picture left of it, the selected slot's larger and edged in `accent`/`highlight` | `stack_pitch` (plate centres apart, `set_stack_pitch`), `stack_foot` (bottom plate's centre above the control's bottom). A host that squeezes the column under something sets the pitch and passes only the slots that fit |
| `BUTTONS` | a centred row of 56 px square buttons, key under each, `name` (5 letters) when no icon | per slot: `left` (cooldown seconds left; darkens from the top and says the number), `total`, `active` (highlight edge), `pips`/`pips_max` (dots over the button) |

`footprint()` is the drawn rectangle in every layout. game-fatal-contact draws its weapon column (`STACK`) and movement abilities (`BUTTONS`) with it; its `WeaponSlots` and `AbilityBar` are thin subclasses that keep the ballot-cover squeeze and the line/has helpers.
