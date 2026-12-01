class_name GSGameHud
extends CanvasLayer

## The round HUD skeleton the Zee games each built by hand (API 29): a full-rect [member _root]
## under the CanvasLayer, an administrator's [code]blind[/code] over the world, a spectator
## line, a shouted line that times out, the Escape menu's theme followed, and the small
## builders (labels, covers, bars, the dot crosshair). A game extends it, builds its own
## pieces under [member _root] and overrides the hooks: [method _hud_theme] (its accent),
## [method is_blind] (its player's flag). Its [code]_process[/code] calls
## [method present_blind] and [method tick_shout].
##
## [b]Nothing here builds a string or allocates per frame.[/b] The blind fade stops writing
## once settled, and [method changed] lets a game format a line only when the numbers in it
## move: [code]if changed(FIELD, a * 1000 + b): _field.text = "%d · %d" % [a, b][/code].

## Seconds the blind takes to fade fully in or out.
const BLIND_FADE_SEC := 0.25

## A blind takes the game away, not the player's bearings: black rather than white.
const BLIND_COLOUR := Color(0.01, 0.01, 0.015)

## How long [method shout] keeps its line up by default.
const SHOUT_SEC := 3.5

## The dot crosshair's colour.
const DOT_COLOUR := Color(1.0, 1.0, 1.0, 0.75)

## A full-rect Control between the CanvasLayer and every widget: a CanvasLayer is not a
## Control and does not lay its children out, so anchors on a Label parented straight to one
## resolve against nothing (game-buses-from-hell's first render).
var _root: Control = null

## An administrator's [code]blind[/code], over the world and under the HUD's numbers.
var blind_overlay: ColorRect = null

## What a player who is out is looking at, and the keys that change it. Empty while playing.
var watching_label: Label = null

## The big line in the middle of the screen; [member _shout_for] seconds of it are left.
var _shout: Label = null
var _shout_for: float = 0.0

## The Escape menu whose theme this HUD follows (gs-menu's [code]follow_hud[/code]).
## Duck-typed and called by name, for a client shell older than gs-menu 7.
var _menu: Object = null

# The last key [method changed] saw per slot. Grown once, never per frame after warm-up.
var _keys: PackedInt64Array = PackedInt64Array()
var _seen: PackedByteArray = PackedByteArray()


## Hook: this game's accent over the theme the player picked. Return the game's static
## [code]piece_theme()[/code]. Null leaves the menu's theme as it is.
func _hud_theme() -> Theme:
	return null


## Hook: whether an administrator has blinded the viewer. Usually [code]player.blinded[/code].
func is_blind() -> bool:
	return false


func follow_menu(menu: Object) -> void:
	_menu = menu
	_follow()


# Cold: at build and when the menu is set, never per frame. By name for an older gs-menu.
func _follow() -> void:
	if _root != null and _menu != null and _menu.has_method(&"follow_hud"):  # perf-lint: allow dynamic_call
		_menu.call(&"follow_hud", _root, _hud_theme())  # perf-lint: allow dynamic_call


## Builds [member _root] ("Screen", full rect, click-through) under this layer.
func _build_screen() -> Control:
	_root = Control.new()
	_root.name = "Screen"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	return _root


## Builds [member blind_overlay] under [member _root]. Call it first, so every widget added
## after draws over it.
func _build_blind() -> ColorRect:
	blind_overlay = ColorRect.new()
	blind_overlay.name = "Blind"
	blind_overlay.color = BLIND_COLOUR
	blind_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blind_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blind_overlay.modulate.a = 0.0
	blind_overlay.visible = false
	_root.add_child(blind_overlay)
	return blind_overlay


## A label under [member _root] with an outline rather than a panel behind it: readable over
## a bright sky and a dark floor in the same frame. Its colours are the menu theme's.
func _label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(label)
	return label


## A full-screen, hidden, click-through colour under [member _root], faded with [method fade].
func _cover(cover_name: String, colour: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = cover_name
	rect.color = colour
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate.a = 0.0
	rect.visible = false
	_root.add_child(rect)
	return rect


## A hidden, click-through bar under [member _root] at [param preset] with these offsets.
func _bar_at(colour: Color, preset: Control.LayoutPreset, left: float, top: float, right: float, bottom: float) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = colour
	rect.set_anchors_and_offsets_preset(preset)
	rect.offset_left = left
	rect.offset_right = right
	rect.offset_top = top
	rect.offset_bottom = bottom
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	_root.add_child(rect)
	return rect


## The family's crosshair: a dot, no arms, no outline, no spread, hidden while
## [param alive] says the viewer is dead. Not parented; the caller places it.
static func dot_crosshair(alive: Callable) -> GSCrosshair:
	var dot := GSCrosshair.new()
	dot.name = "Crosshair"
	dot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dot.length = 0.0
	dot.base_gap = 0.0
	dot.top_arm = false
	dot.dynamic = false
	dot.outline = false
	dot.dot_radius = 3.0
	dot.colour = DOT_COLOUR
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.alive_source = alive
	return dot


## The spectator line, or an empty string to take it away.
func set_watching(text: String) -> void:
	if watching_label != null and watching_label.text != text:
		watching_label.text = text


## One line in the middle of the screen, for [param seconds].
func shout(text: String, seconds: float = SHOUT_SEC) -> void:
	if _shout == null:
		return
	_shout.text = text
	_shout_for = seconds


## Counts the shouted line down and clears it when its time is up. Call from _process.
func tick_shout(delta: float) -> void:
	if _shout_for > 0.0:
		_shout_for -= delta
		if _shout_for <= 0.0:
			_shout.text = ""


## Fades [member blind_overlay] towards [method is_blind]. Call from _process.
func present_blind(delta: float) -> void:
	if blind_overlay != null:
		fade(blind_overlay, is_blind(), delta)


## Moves [param item]'s alpha towards shown or hidden over [constant BLIND_FADE_SEC], visible
## while any of it shows. Writes nothing once settled. Returns whether it is visible.
static func fade(item: CanvasItem, shown: bool, delta: float) -> bool:
	var want := 1.0 if shown else 0.0
	var alpha := item.modulate.a
	if alpha == want and item.visible == (want > 0.0):
		return item.visible
	item.modulate.a = move_toward(alpha, want, maxf(delta, 0.0) / BLIND_FADE_SEC)
	item.visible = item.modulate.a > 0.0
	return item.visible


## True when [param key] differs from what this [param slot] held last time (and the first
## time), so a line is formatted only when something in it changed. Slots are small ints a
## game numbers itself; pack several numbers into one key.
func changed(slot: int, key: int) -> bool:
	if slot >= _keys.size():
		_keys.resize(slot + 1)
		_seen.resize(slot + 1)
	if _seen[slot] != 0 and _keys[slot] == key:
		return false
	_keys[slot] = key
	_seen[slot] = 1
	return true


## Forgets every [method changed] key, so the next call per slot reports a change.
func reset_changed() -> void:
	_seen.fill(0)
