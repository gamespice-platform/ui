extends "winner_checks.gd"

## The console look as the default theme, run from ui_selftest (API 33).


## The console look is the default, tokens carry it, and a swap restyles the scoreboard and settings.
func _test_console_theme() -> void:
	_section("console theme")

	var c := GSUiTheme.console()
	_check(c.background.is_equal_approx(Color(0.055, 0.062, 0.078)) and is_equal_approx(c.panel_opacity, 0.88),
		"the console preset is the console's panel colour at 0.88")
	_check(c.accent.is_equal_approx(Color(0.36, 0.78, 1.0)) and c.corner == 12 and c.font_size == 14,
		"its accent, corner and font size are the console's")
	_check(c.border_bottom == 2 and c.border == 1 and c.radius_chip == 6 and c.shadow_size == 18,
		"a 1px edge, 2px bottom edge, 6 chip radius and an 18 shadow")
	_check(c.tag_error.is_equal_approx(Color("ff7a7a")) and c.tag_warn.is_equal_approx(Color("ffc857")),
		"and the tag colours are the console's ERR and WRN")
	_check(GSUiTheme.default_theme().ghost_buttons and GSUiTheme.default_theme().describe().has("ghost_buttons"),
		"the default theme is the console")
	_check(not GSUiTheme.dark().ghost_buttons and not GSUiTheme.light().ghost_buttons and not GSUiTheme.space().ghost_buttons
		and is_equal_approx(GSUiTheme.dark().panel_opacity, 1.0), "dark, light and space keep their look")
	_check(c.ping_colour(20.0) == c.good and c.ping_colour(500.0) == c.danger, "ping reads as a level: low is good, high is bad")

	var built := c.build()
	var panel := built.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	_check(panel != null and panel.border_width_bottom == 2 and panel.shadow_size == 18 and panel.corner_radius_top_left == 0
		and panel.corner_radius_bottom_left == 12 and is_equal_approx(panel.bg_color.a, 0.88),
		"the panel stylebox is the console's: square top, round bottom, 2px bottom edge, shadow")
	var dark_panel := GSUiTheme.dark().build().get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	_check(dark_panel.border_width_bottom != 2 or dark_panel.shadow_size != 18, "and the dark theme's panel is not")

	var form_tokens := GSFormTokens.console()
	_check(form_tokens.flat and form_tokens.accent.is_equal_approx(c.accent), "the form tokens follow the console theme")

	var stack := GSScreenStack.new()
	add_child(stack)
	_check(stack.current_ui_theme().ghost_buttons, "a stack draws in the console look by default")
	var board := GSScoreboardScreen.new()
	board.row_fn = func() -> Array:
		return [{&"name": "Ada", &"ping": 40, "highlight": true}, {&"name": "Bo", &"ping": 250}]
	stack.register(board)
	stack.push(&"scoreboard")
	await get_tree().process_frame
	_check(board.table.describe().get("themed", false), "the scoreboard table is themed from the stack")
	_check(board.max_rows == 0 and board.table.max_rows == 0, "and has no row cap unless a game sets one")
	var before := board.table._chip
	_check(before != null and is_equal_approx(before.bg_color.a, c.chip_alpha), "your own row has the accent chip")
	_check(board.table._hover != null, "rows have a hover wash")

	var settings := GSSettingsPanel.new()
	add_child(settings)
	var config := TestConfig.new()
	settings.bind(config)
	var flat_before := settings.form.tokens.flat
	stack.set_ui_theme(GSUiTheme.dark())
	await get_tree().process_frame
	_check(stack.current_ui_theme() == stack.ui_theme and not stack.current_ui_theme().ghost_buttons,
		"swapping the stack's theme at runtime takes effect")
	_check(board.table._chip != before, "and restyles the scoreboard's chip")
	settings.set_look(GSUiTheme.dark())
	_check(flat_before and not settings.form.tokens.flat, "and the settings form follows a set_look")
	stack.set_ui_theme(null)
	_check(stack.current_ui_theme().ghost_buttons, "null goes back to the console look")
	settings.queue_free()
	stack.queue_free()
	_done()
