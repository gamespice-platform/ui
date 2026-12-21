## A searchable player table with per-row actions. A danger action asks for a second click.
## It only reports clicks: the server decides whether the actor may do it.
class_name GSRosterList
extends VBoxContainer


## [param row] is the dictionary given to [method set_rows].
signal action(action_id: String, row: Dictionary)

var look: GSUiTheme = GSUiTheme.console()
## Seconds a danger button stays armed.
var confirm_sec: float = 3.0
## What an empty table says.
var empty_text: String = "No players"

var _rows: Array = []
var _actions: Array = []
var _search: LineEdit
var _list: VBoxContainer
var _armed: String = ""
var _armed_at: int = 0


func _ready() -> void:
	theme = look.build()
	_search = LineEdit.new()
	_search.placeholder_text = "Search players"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String) -> void: _redraw())
	add_child(_search)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_redraw()


## Rows: {id, name, sub, tags: Array of String, ping: int, bot: bool}; only name is needed.
func set_rows(rows: Array) -> void:
	_rows = rows.duplicate(true)
	_redraw()


## Actions: {id, label, danger: bool, enabled: bool, help: String, bots: bool (false hides it on bots)}.
func set_actions(actions: Array) -> void:
	_actions = actions.duplicate(true)
	_redraw()


func set_filter(value: String) -> void:
	if _search != null:
		_search.text = value
		_redraw()


func visible_rows() -> Array:
	var needle: String = "" if _search == null else _search.text.strip_edges().to_lower()
	return _rows.filter(func(r: Dictionary) -> bool:
		return needle == "" or (str(r.get("name", "")) + " " + str(r.get("sub", ""))).to_lower().contains(needle))


## A click on [param action_id] for [param row]; what the row buttons call.
func press(action_id: String, row: Dictionary, danger: bool) -> void:
	var key: String = "%s/%s" % [row.get("id", row.get("name", "")), action_id]
	var now: int = Time.get_ticks_msec()
	if danger and (_armed != key or now - _armed_at > int(confirm_sec * 1000.0)):
		_armed = key
		_armed_at = now
		_redraw()
		return
	_armed = ""
	_redraw()
	action.emit(action_id, row)


func _redraw() -> void:
	if _list == null:
		return
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var rows: Array = visible_rows()
	if rows.is_empty():
		_list.add_child(GSEditorStyle.text(empty_text, look.text_faint))
	for r: Dictionary in rows:
		_list.add_child(_row(r))


func _row(data: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", GSEditorStyle.row(look))
	panel.mouse_entered.connect(func() -> void: panel.add_theme_stylebox_override("panel", GSEditorStyle.row(look, true)))
	panel.mouse_exited.connect(func() -> void: panel.add_theme_stylebox_override("panel", GSEditorStyle.row(look)))
	var line := HBoxContainer.new()
	panel.add_child(line)
	var name_label := GSEditorStyle.text(str(data.get("name", "")), look.text)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	line.add_child(name_label)
	if str(data.get("sub", "")) != "":
		line.add_child(GSEditorStyle.text(str(data["sub"]), look.text_dim, look.font_size - 2, look.table_font()))
	for t: Variant in data.get("tags", []):
		line.add_child(GSEditorStyle.tag(look, str(t), look.accent))
	if bool(data.get("bot", false)):
		line.add_child(GSEditorStyle.tag(look, "BOT", look.text_dim))
	elif data.has("ping"):
		line.add_child(GSEditorStyle.text("%d ms" % int(data["ping"]), look.ping_colour(int(data["ping"])), look.font_size - 2, look.table_font()))
	for a: Dictionary in _actions:
		if bool(data.get("bot", false)) and not bool(a.get("bots", true)):
			continue
		var id: String = str(a.get("id", ""))
		var danger: bool = bool(a.get("danger", false))
		var armed: bool = _armed == "%s/%s" % [data.get("id", data.get("name", "")), id]
		var b := GSEditorStyle.button(look, "Confirm?" if armed else str(a.get("label", id)),
			look.danger if danger else Color.TRANSPARENT)
		b.name = id
		b.disabled = not bool(a.get("enabled", true))
		b.tooltip_text = str(a.get("help", ""))
		b.pressed.connect(press.bind(id, data, danger))
		line.add_child(b)
	return panel
