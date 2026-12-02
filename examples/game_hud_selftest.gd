extends Node

## GSGameHud, offline and headless.
##
## godot --headless --path . res://examples/game_hud_selftest.tscn

const CHECKS := 23


class Blindable extends GSGameHud:
	var blinded := false
	var theme_asked := 0

	func _hud_theme() -> Theme:
		theme_asked += 1
		return Theme.new()

	func is_blind() -> bool:
		return blinded


class Menu extends RefCounted:
	var root: Control = null
	var theme: Theme = null

	func follow_hud(p_root: Control, p_theme: Theme) -> void:
		root = p_root
		theme = p_theme


var _passed := 0
var _failed := 0


func _ready() -> void:
	GSLog.set_level(GSLog.Level.ERROR)
	_run.call_deferred()


func _check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		print("  FAIL  %s" % what)


func _run() -> void:
	print("gs-ui game hud self-test")
	var piece := GSHudPiece.new()
	add_child(piece)
	var theme := Theme.new()
	theme.set_color(&"plate", GSHudPiece.THEME_TYPE, Color(0.9, 0.1, 0.2, 1.0))
	piece.theme = theme
	_check(piece.colour(&"plate") == Color(0.9, 0.1, 0.2, 1.0), "a piece answers its theme's colour")
	theme.set_color(&"plate", GSHudPiece.THEME_TYPE, Color(0.2, 0.3, 0.4, 1.0))
	piece.theme = null
	piece.theme = theme
	_check(piece.colour(&"plate") == Color(0.2, 0.3, 0.4, 1.0), "the colour cache follows a theme change")
	piece.queue_free()
	var hud := Blindable.new()
	add_child(hud)
	var root := hud._build_screen()
	var blind := hud._build_blind()
	_check(root.name == &"Screen" and root.get_parent() == hud and root.mouse_filter == Control.MOUSE_FILTER_IGNORE, "a click-through screen root under the layer")
	_check(blind.get_parent() == root and blind.get_index() == 0 and not blind.visible and blind.modulate.a == 0.0, "the blind is first under the root, hidden")
	_check(blind.color == GSGameHud.BLIND_COLOUR, "black, not white")

	hud.present_blind(0.1)
	_check(not blind.visible and blind.modulate.a == 0.0, "nothing fades in while not blind")
	hud.blinded = true
	hud.present_blind(0.1)
	_check(blind.visible and is_equal_approx(blind.modulate.a, 0.4), "a blind fades in over a quarter second")
	hud.present_blind(1.0)
	_check(blind.modulate.a == 1.0, "and settles fully on")
	hud.present_blind(-1.0)
	_check(blind.modulate.a == 1.0 and blind.visible, "a negative delta moves nothing")
	hud.blinded = false
	hud.present_blind(1.0)
	_check(not blind.visible and blind.modulate.a == 0.0, "and lifts")

	var label := hud._label(20)
	_check(label.get_parent() == root and label.get_theme_constant(&"outline_size") == 6 and label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "a label has an outline and ignores the mouse")
	hud._shout = label
	hud.shout("GO")
	_check(label.text == "GO" and hud._shout_for == GSGameHud.SHOUT_SEC, "a shout shows for its default time")
	hud.tick_shout(1.0)
	_check(label.text == "GO", "and stays while time is left")
	hud.tick_shout(5.0)
	_check(label.text == "", "and clears itself")

	hud.set_watching("no label yet")
	hud.watching_label = hud._label(16)
	hud.set_watching("Watching Ada")
	_check(hud.watching_label.text == "Watching Ada", "the spectator line")

	var cover := hud._cover("Flash", Color.WHITE)
	_check(cover.name == &"Flash" and not cover.visible and cover.get_parent() == root, "a cover starts hidden")
	var bar := hud._bar_at(Color.RED, Control.PRESET_BOTTOM_LEFT, 1.0, 2.0, 3.0, 4.0)
	_check(bar.offset_left == 1.0 and bar.offset_top == 2.0 and bar.offset_right == 3.0 and bar.offset_bottom == 4.0 and not bar.visible, "a bar at its offsets, hidden")

	var alive := [true]
	var dot := GSGameHud.dot_crosshair(func() -> bool: return alive[0])
	_check(dot.length == 0.0 and dot.dot_radius == 3.0 and not dot.outline and not dot.dynamic, "the crosshair is a dot")
	dot.free()

	var menu := Menu.new()
	hud.follow_menu(menu)
	_check(menu.root == root and menu.theme != null and hud.theme_asked == 1, "the menu is told the root and the game's theme")

	_check(hud.changed(3, 7), "a slot's first key is a change")
	_check(not hud.changed(3, 7), "the same key is not")
	_check(hud.changed(3, 8) and hud.changed(0, 8), "a new key is, and slots are separate")
	hud.reset_changed()
	_check(hud.changed(3, 8), "a reset forgets every key")

	hud.queue_free()
	print("%d checks of %d, %d failed" % [_passed + _failed, CHECKS, _failed])
	get_tree().quit(0 if _failed == 0 and _passed + _failed == CHECKS else 1)
