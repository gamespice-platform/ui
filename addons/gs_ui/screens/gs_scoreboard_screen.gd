@tool
class_name GSScoreboardScreen
extends GSScreen

## The scoreboard a player holds Tab for: a title, and one row per player, ranked by the
## game. Every game in the family wants one; what is IN it is each game's.
##
## [b]The game supplies the rows, not a scoreboard object[/b] ([member row_fn]), because the
## numbers are not the same everywhere: a deathmatch has kills and deaths, an obstacle
## course points and the checkpoint reached, an eating game mass. [member columns] are the
## game's too, defaulting to [method GSTableView.scoreboard_columns]; a column with
## `"kind": &"icon"` draws the row's value as a picture (an avatar).
##
## [b]Transparent, and does not block input[/b], like game-fatal-contact's own: it is held down
## during a live game, so it must not stop the player moving or hide what they look at.
##
## [codeblock]
## var board := GSScoreboardScreen.new()
## board.title_text = "Wipeout - Course 3"
## board.columns = [{"key": &"avatar", "kind": &"icon", "width": 0.0}, ...]
## board.row_fn = func() -> Array[Dictionary]: return my_rows()
## stack.register(board)
## [/codeblock]

## The line over the table: the game, the map, the round.
var title_text: String = "Scoreboard"

## Returns the rows, best first: Dictionaries keyed by column keys, with "highlight" true
## on the player looking at it.
var row_fn: Callable = Callable()

## The table's columns. Empty uses [method GSTableView.scoreboard_columns].
var columns: Array[Dictionary] = []

## Seconds between refreshes while it is open.
var refresh_sec: float = 0.5

## Rows drawn at most; 0 draws every row the game gives. The panel grows with them.
var max_rows: int = 0

## Looks like the rest of the screens: the stack's [member GSScreenStack.ui_theme], the console
## look unless the game chose another. Set a [GSUiTheme] here to give the scoreboard its own;
## [method _on_ui_theme] re-applies when the stack swaps its theme live.
var look: GSUiTheme = null

signal _count_changed(count: int)

var table: GSTableView = null
var _title: Label = null
var _count: Label = null
var _rule: HSeparator = null
var _counted: int = -1
var _since: float = 0.0
var _applied: GSUiTheme = null


func _screen_id() -> StringName:
	return &"scoreboard"


func _init() -> void:
	_count_changed.connect(_write_count)


func _ready() -> void:
	blocks_input = false
	hides_below = false
	closable = true
	mouse_mode = GSScreen.Mouse.INHERIT
	_build()


func _build() -> void:
	if table != null:
		return

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -380.0
	panel.offset_right = 380.0
	# Below the top of the screen's middle, where a HUD keeps its clock and its titles: the
	# first render (mg-wipeout) put this title on top of the course's name.
	panel.offset_top = -170.0
	panel.offset_bottom = 260.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	# A margin inside the panel: a right-aligned last column ran to the panel's edge and its
	# header was clipped ("Pin" in the same render).
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 14)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	margin.add_child(column)

	var head := HBoxContainer.new()
	column.add_child(head)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.theme_type_variation = &"GSDim"
	head.add_child(_title)
	_count = Label.new()
	_count.theme_type_variation = &"GSFaint"
	head.add_child(_count)
	_rule = HSeparator.new()
	column.add_child(_rule)

	table = GSTableView.new()
	table.max_rows = max_rows
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(table)
	table.set_columns(columns if not columns.is_empty() else GSTableView.scoreboard_columns())
	_apply_look()


## The theme this scoreboard draws with: [member look], else the stack's.
func scoreboard_theme() -> GSUiTheme:
	return look if look != null else ui_theme()


func _apply_look() -> void:
	var t := scoreboard_theme()
	if t == _applied or table == null:
		return
	_applied = t
	table.max_rows = max_rows
	table.apply_theme(t)
	_style_title(t)


## The title as [member GSUiTheme.title_bar] asks for it: a header bar, or a centred line.
func _style_title(t: GSUiTheme) -> void:
	var bar := t.title_bar
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if bar else HORIZONTAL_ALIGNMENT_CENTER
	_title.uppercase = bar
	if bar:
		_title.add_theme_color_override(&"font_color", t.accent)
	else:
		_title.remove_theme_color_override(&"font_color")
	_count.visible = bar
	_rule.visible = bar
	var line := StyleBoxLine.new()
	line.color = t.row_hover
	line.thickness = 1
	_rule.add_theme_stylebox_override(&"separator", line)


func _on_ui_theme(_t: GSUiTheme) -> void:
	_applied = null
	_apply_look()


func _on_push() -> void:
	refresh()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not visible:
		return
	_since += delta
	if _since >= refresh_sec:
		refresh()


## Rebuilds the rows from [member row_fn] now.
func refresh() -> void:
	_since = 0.0
	_build()
	_title.text = title_text
	_apply_look()
	if not columns.is_empty():
		table.set_columns(columns)
	if row_fn.is_valid():
		var rows: Variant = row_fn.call()
		if rows is Array:
			var typed: Array[Dictionary] = []
			for row in rows:
				if row is Dictionary:
					typed.append(row)
			table.set_rows(typed)
			_show_count(typed.size())


## Raises [signal _count_changed] only when the player count moves, so the label's text is
## built on that event and never on the refresh path.
func _show_count(n: int) -> void:
	if n == _counted:
		return
	_counted = n
	_count_changed.emit(n)


func _write_count(n: int) -> void:
	_count.text = "%d player%s" % [n, "" if n == 1 else "s"]  # perf-lint: allow string_build only when the count changes


func describe() -> Dictionary:
	return {
		"title": title_text,
		"rows": table.row_count() if table != null else 0,
		"themed": _applied != null,
	}
