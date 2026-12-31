@tool
class_name GSTableView
extends GSSimTableNode

## Rows and columns. The scoreboard, the server browser, and a stats panel.
##
## [b]It takes dictionaries, not GameSpice Match types.[/b] GameSpice UI does not import GameSpice Match:
## a table is given columns and an array of rows, and a game maps its own records onto
## them. The same class shows a scoreboard, a server list and a ban list.
##
## Built as a [GridContainer] of [Label]s rather than drawn, because a table needs the
## engine's text layout — column widths that depend on content, and clipping that
## depends on the widths.

# No log channel: a drawer of rows it is handed. What the rows say, and anything that
# went wrong producing them, belongs to the scoreboard or browser that built them.

## A row was clicked. [param index] is into the rows as last given, before sorting.
signal row_activated(index: int, row: Dictionary)

@export_group("Layout")

## Column separation, in pixels.
@export_range(0.0, 80.0, 1.0) var column_gap: float = 16.0

## Show the header row.
@export var show_header: bool = true

## Rows shown at once. Zero shows all of them.
##
## Worth setting on a scoreboard: a server with 64 players produces 64 rows of Labels,
## and a scoreboard nobody scrolls only ever shows the top of it.
@export_range(0, 256, 1) var max_rows: int = 0

@export_group("Colour")

@export var header_colour: Color = Color(0.62, 0.65, 0.70, 1.0)

@export var row_colour: Color = Color(0.92, 0.93, 0.95, 1.0)

## Applied to a row whose dictionary carries `"highlight": true`. The local player.
@export var highlight_colour: Color = Color(1.0, 0.85, 0.35, 1.0)

@export_group("Look")

## Draw a row under the mouse with [method GSUiTheme.row_hover_box]. Only has an effect once
## [method apply_theme] has run; a table that was never themed draws what it always drew.
@export var hover_rows: bool = true

## `[{"key": StringName, "title": String, "width": float, "align": int, "tone": StringName}, ...]`.
##
## `tone` colours a cell by a level instead of the row colour: `&"ping"` reads the value as
## milliseconds ([method GSUiTheme.ping_colour]), `&"team"` takes the row's `"team_colour"`
## (a [Color]) when it has one. Both need [method apply_theme].
##
## `width` is a size flag ratio, not pixels: a column of names should take the slack, and a
## column that omits one gets an equal share. Zero means "shrink to the content" and is the
## only value that does not expand — spell it when you mean it.
## and a column of numbers should not.
var columns: Array[Dictionary] = []

var _rows: Array[Dictionary] = []
var _grid: VBoxContainer = null
var _look: GSUiTheme = null
var _chip: StyleBoxFlat = null
var _hover: StyleBoxFlat = null
var _font: Font = null


## A row that draws its own fill: the accent chip for your own row, a wash under the mouse.
## An [HBoxContainer] still, so anything that walks the table by node finds what it always did.
## Both boxes are shared by every row of the table; a row only holds references.
func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_ensure_grid()


## The rows container. A VBox of HBoxes, not a [GridContainer].
##
## [b]A `GridContainer` gives every column the same width, whatever ratio a cell asks
## for.[/b] `size_flags_stretch_ratio` is honoured by a [BoxContainer] and by nothing else,
## so `width` — documented here since this class was written, and set to 3.0 for the name
## column in `scoreboard_columns()` — did nothing at all, in every table, in every game.
## Measured: four columns with ratios 0.4, 3.0, 1.0 and 1.0 came out 308 pixels each.
##
## A row per `HBoxContainer` honours the ratios, and the columns still line up ACROSS rows
## because every row is built from the same ratio list at the same width. It is kept as
## `Grid` by name so a host or a check that found it by path still does.
func _ensure_grid() -> void:
	if _grid != null and is_instance_valid(_grid):
		return

	_grid = VBoxContainer.new()
	_grid.name = "Grid"
	_grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_grid)


func rows() -> Array[Dictionary]:
	return _rows


func row_count() -> int:
	return _rows.size()


func visible_row_count() -> int:
	return _rows.size() if max_rows <= 0 else mini(_rows.size(), max_rows)


func clear() -> void:
	_rows.clear()
	_rebuild()


## Takes the colours, the chip, the hover wash and the font from [param t]. The scoreboard
## and any table that should look like the rest of the screens call this; a table that does
## not keeps the plain look. Rebuilds the rows, so it is for a theme change, not a frame.
func apply_theme(t: GSUiTheme, scale: float = 1.0) -> void:
	_look = t
	if t == null:
		_chip = null
		_hover = null
		_font = null
		return
	header_colour = t.header_colour()
	row_colour = t.text
	highlight_colour = t.accent if t.chip_alpha > 0.0 else highlight_colour
	_chip = t.row_chip_box(scale)
	_hover = t.row_hover_box(scale) if hover_rows else null
	for box in [_chip, _hover]:
		if box != null:
			box.expand_margin_left = 6.0 * scale
			box.expand_margin_right = 6.0 * scale
	_font = t.table_font()
	_rebuild()


static func scoreboard_columns() -> Array[Dictionary]:
	return [
		{"key": &"name", "title": "Player", "width": 3.0},
		{"key": &"kills", "title": "K", "align": HORIZONTAL_ALIGNMENT_RIGHT},
		{"key": &"deaths", "title": "D", "align": HORIZONTAL_ALIGNMENT_RIGHT},
		{"key": &"assists", "title": "A", "align": HORIZONTAL_ALIGNMENT_RIGHT},
		{"key": &"score", "title": "Score", "align": HORIZONTAL_ALIGNMENT_RIGHT},
		{"key": &"ping", "title": "Ping", "align": HORIZONTAL_ALIGNMENT_RIGHT, "tone": &"ping"},
	]


func describe() -> Dictionary:
	var keys := []
	for column in columns:
		keys.append(str(column.get("key", "")))

	return {
		"columns": keys,
		"rows": _rows.size(),
		"shown": visible_row_count(),
		"themed": _look != null,
	}
