## Pending, applied and refused changes, kept on screen with their reasons until cleared.
class_name GSActivityLog
extends PanelContainer


signal changed

const PENDING := "pending"
const APPLIED := "applied"
const REFUSED := "refused"
const NOTE := "note"

var look: GSUiTheme = GSUiTheme.console()
## Entries kept, 0 = unlimited. Pending and refused ones go last.
var limit: int = 200
## Height of the scrolling list.
var list_height: float = 120.0

var _entries: Array[Dictionary] = []
var _next: int = 1
var _list: VBoxContainer
var _summary: Label


func _ready() -> void:
	theme = look.build()
	add_theme_stylebox_override("panel", GSEditorStyle.plate(look, 8.0))
	var column := VBoxContainer.new()
	add_child(column)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	bar.add_child(GSEditorStyle.text("ACTIVITY", look.header_text, look.font_size - 2))
	_summary = GSEditorStyle.text("", look.text_faint, look.font_size - 2)
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_summary)
	var clear_button := GSEditorStyle.button(look, "Clear", look.text_dim)
	clear_button.pressed.connect(clear)
	bar.add_child(clear_button)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = list_height
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_redraw()


## A change sent and not answered yet; returns its id.
func pending(value: String) -> int:
	return _add(PENDING, value)


## A line that needs no answer. [param bad] counts as a refusal.
func note(value: String, bad: bool = false) -> int:
	return _add(REFUSED if bad else NOTE, value)


func applied(id: int, value: String = "") -> void:
	_resolve(id, APPLIED, value)


func refused(id: int, reason: String) -> void:
	_resolve(id, REFUSED, reason)


## Answers the oldest pending entry (replies arrive in send order). False if none was waiting.
func resolve_oldest(value: String, bad: bool) -> bool:
	for e: Dictionary in _entries:
		if e["state"] == PENDING:
			_resolve(int(e["id"]), REFUSED if bad else APPLIED, value)
			return true
	return false


## Drops everything that is not still waiting.
func clear() -> void:
	_entries = _entries.filter(func(e: Dictionary) -> bool: return e["state"] == PENDING)
	_redraw()


## Copies of the entries, oldest first: {id, state, text, reason, time}.
func entries() -> Array[Dictionary]:
	return _entries.duplicate(true)


func count(state: String) -> int:
	var n: int = 0
	for e: Dictionary in _entries:
		if e["state"] == state:
			n += 1
	return n


func _add(state: String, value: String) -> int:
	var id: int = _next
	_next += 1
	_entries.append({"id": id, "state": state, "text": value, "reason": "",
		"time": Time.get_time_string_from_system()})
	_trim()
	_redraw()
	return id


func _resolve(id: int, state: String, value: String) -> void:
	for e: Dictionary in _entries:
		if int(e["id"]) == id:
			e["state"] = state
			e["reason"] = value
			_redraw()
			return


func _trim() -> void:
	while limit > 0 and _entries.size() > limit:
		var drop: int = 0
		for i: int in _entries.size():
			if _entries[i]["state"] == APPLIED or _entries[i]["state"] == NOTE:
				drop = i
				break
		_entries.remove_at(drop)


func _colour(state: String) -> Color:
	match state:
		PENDING:
			return look.accent
		APPLIED:
			return look.good
		REFUSED:
			return look.danger
	return look.text_dim


func _redraw() -> void:
	changed.emit()
	if _list == null:
		return
	_summary.text = "  %d pending  ·  %d refused" % [count(PENDING), count(REFUSED)]
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for i: int in range(_entries.size() - 1, -1, -1):
		var e: Dictionary = _entries[i]
		var line := HBoxContainer.new()
		_list.add_child(line)
		line.add_child(GSEditorStyle.text(str(e["time"]), look.text_faint, look.font_size - 3, look.table_font()))
		line.add_child(GSEditorStyle.tag(look, str(e["state"]).to_upper(), _colour(str(e["state"]))))
		var reason: String = str(e["reason"])
		var body := GSEditorStyle.text(str(e["text"]) if reason == "" else "%s: %s" % [e["text"], reason],
			look.danger if e["state"] == REFUSED else look.text, look.font_size - 1)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(body)
