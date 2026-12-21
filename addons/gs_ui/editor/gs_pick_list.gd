## A searchable list of choices (maps, props, entity types): click to select, with the current one marked.
class_name GSPickList
extends VBoxContainer


signal picked(id: String)

var look: GSUiTheme = GSUiTheme.console()
## Enter in the search box picks the typed text when nothing matches it.
var allow_custom: bool = true
var list_height: float = 180.0
var placeholder: String = "Search"

var _choices: Array[Dictionary] = []
var _selected: String = ""
var _current: String = ""
var _search: LineEdit
var _list: VBoxContainer


func _ready() -> void:
	theme = look.build()
	_search = LineEdit.new()
	_search.placeholder_text = placeholder
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String) -> void: _redraw())
	_search.text_submitted.connect(_on_submitted)
	add_child(_search)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = list_height
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_redraw()


## Each choice is an id String or {id, label, hint}.
func set_choices(choices: Array) -> void:
	_choices.clear()
	for c: Variant in choices:
		_choices.append(c if c is Dictionary else {"id": str(c)})
	_redraw()


func set_current(id: String) -> void:
	_current = id
	_redraw()


func selected() -> String:
	return _selected


func select(id: String) -> void:
	_selected = id
	_redraw()
	picked.emit(id)


func visible_ids() -> PackedStringArray:
	var needle: String = "" if _search == null else _search.text.strip_edges().to_lower()
	var out := PackedStringArray()
	for c: Dictionary in _choices:
		if needle == "" or ("%s %s" % [c.get("id", ""), c.get("label", "")]).to_lower().contains(needle):
			out.append(str(c.get("id", "")))
	return out


func _on_submitted(value: String) -> void:
	var ids: PackedStringArray = visible_ids()
	if not ids.is_empty():
		select(ids[0])
	elif allow_custom and value.strip_edges() != "":
		select(value.strip_edges())


func _redraw() -> void:
	if _list == null:
		return
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var shown: PackedStringArray = visible_ids()
	for c: Dictionary in _choices:
		var id: String = str(c.get("id", ""))
		if not shown.has(id):
			continue
		var words: String = str(c.get("label", id))
		if str(c.get("hint", "")) != "":
			words += "    " + str(c["hint"])
		if id == _current:
			words += "    (current)"
		var b := GSEditorStyle.button(look, words, look.accent if id == _selected else (look.good if id == _current else Color.TRANSPARENT))
		b.name = id.validate_node_name()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = id == _selected
		b.pressed.connect(select.bind(id))
		_list.add_child(b)
