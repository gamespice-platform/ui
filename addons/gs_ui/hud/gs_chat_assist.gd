class_name GSChatAssist
extends Control

## The chat box's three small helpers around the entry line: the channel tabs (a filter on what the open history shows), the
## `:shortcode:` suggest strip above the line (Tab completes, like the console's) and the emoji picker popup. Built by
## [GSChatWindow] and driven by it; the pieces are plain Buttons and a Label, so the theme styles them.

signal filter_changed(channel: StringName)

const TAB_HEIGHT := 22.0
const PICKER_SIZE := Vector2(316.0, 160.0)

var _window: GSChatWindow = null
var _entry: LineEdit = null
var _tabs: HBoxContainer = null
var _suggest: Label = null
var _suggest_box: PanelContainer = null
var _picker: PanelContainer = null
var _picker_button: Button = null
var _picker_scroll: ScrollContainer = null
var _above := 0.0
var _picks: PackedStringArray = PackedStringArray()
var _font: Font = null


func setup(window: GSChatWindow, row: HBoxContainer, entry: LineEdit, font: Font) -> void:
	_window = window
	_entry = entry
	_font = font
	name = "Assist"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_tabs = HBoxContainer.new()
	_tabs.name = "Tabs"
	_tabs.add_theme_constant_override("separation", 4)
	add_child(_tabs)

	_suggest_box = PanelContainer.new()
	_suggest_box.name = "Suggest"
	_suggest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_suggest = Label.new()
	_suggest.add_theme_font_override("font", font)
	_suggest_box.add_child(_suggest)
	_suggest_box.visible = false
	add_child(_suggest_box)

	_picker_button = Button.new()
	_picker_button.name = "PickerButton"
	_picker_button.text = ":)"
	_picker_button.flat = true
	_picker_button.focus_mode = Control.FOCUS_NONE
	_picker_button.tooltip_text = "Emoji"
	_picker_button.pressed.connect(toggle_picker)
	row.add_child(_picker_button)

	entry.text_changed.connect(func(_t: String) -> void: refresh_suggest())


## Rebuilds the tab row from the window's channels: "All" then one per channel. Hidden for a box with a single channel.
func rebuild_tabs(channels: Array[Dictionary], active: StringName) -> void:
	for child in _tabs.get_children():
		child.queue_free()
		_tabs.remove_child(child)
	if channels.size() < 2 or not _window.show_tabs:
		_tabs.visible = false
		return
	_tabs.visible = true
	_add_tab(&"", "All", active == &"")
	for entry in channels:
		var id := StringName(str(entry.get("id", &"")))
		_add_tab(id, str(entry.get("label", id)), active == id)


func _add_tab(id: StringName, label: String, on: bool) -> void:
	var b := Button.new()
	b.text = label
	b.toggle_mode = true
	b.button_pressed = on
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, TAB_HEIGHT)
	b.pressed.connect(func() -> void: _pick_tab(id))
	_tabs.add_child(b)


func _pick_tab(id: StringName) -> void:
	for b in _tabs.get_children():
		(b as Button).button_pressed = (b as Button).text == _label_for(id)
	filter_changed.emit(id)


func _label_for(id: StringName) -> String:
	return "All" if id == &"" else GSChatParts.label_of(_window.channels, id)


## Puts the tab row, suggest strip and picker where the open box is (this node fills the window, so its y runs from the window's top): [param above] is how far over the entry line the history reaches.
func layout(above: float, entry_height: float, width: float) -> void:
	_above = above
	_tabs.position = Vector2(0.0, size.y - (above + entry_height + TAB_HEIGHT + 2.0))
	_suggest_box.position = Vector2(0.0, size.y - (entry_height + 26.0))
	_suggest_box.size = Vector2(width, 24.0)
	if _picker != null:
		_place_picker(entry_height, width)


## The picker sits on the history, right-aligned and just over the entry line, never wider than the box. The tab row
## rides up over it when the history is short, so the picker never covers the channel tabs or the line being typed.
func _place_picker(entry_height: float, width: float) -> void:
	var bottom := size.y - (entry_height + 4.0)
	var wide := minf(PICKER_SIZE.x, width)
	_picker_scroll.custom_minimum_size = Vector2(wide - 16.0, PICKER_SIZE.y - 10.0)
	_picker.size = Vector2(wide, PICKER_SIZE.y)
	_picker.position = Vector2(width - wide, bottom - PICKER_SIZE.y)
	if _picker.visible:
		_tabs.position.y = minf(_tabs.position.y, _picker.position.y - TAB_HEIGHT - 2.0)


## Called when the policy or the open state changes.
func apply_state(open: bool, emoji: bool) -> void:
	_picker_button.visible = open and emoji and _window.show_picker
	visible = open
	if not (open and emoji):
		_suggest_box.visible = false
		if _picker != null:
			_picker.visible = false


func refresh_suggest() -> void:
	var partial := ""
	if _window.emoji_allowed():
		partial = GSChatEmoji.partial_at(_entry.text, _entry.caret_column)
	_picks = GSChatEmoji.matches(partial, _window.suggest_max) if partial != "" else PackedStringArray()
	if _picks.is_empty():
		_suggest_box.visible = false
		return
	var line := ""
	for pick in _picks:
		line += "%s :%s:   " % [GSChatEmoji.glyph(pick), pick]
	_suggest.text = line.strip_edges() + "    Tab"
	_suggest_box.visible = true


## Tab: completes the shortcode being typed to the first suggestion. True when it did, so the window leaves channel cycling alone.
func accept_suggestion() -> bool:
	if _picks.is_empty() or not _suggest_box.visible:
		return false
	var partial := GSChatEmoji.partial_at(_entry.text, _entry.caret_column)
	if partial == "":
		return false
	var caret := _entry.caret_column
	var start := caret - partial.length() - 1
	_entry.text = _entry.text.substr(0, start) + GSChatEmoji.glyph(_picks[0]) + _entry.text.substr(caret)
	_entry.caret_column = start + GSChatEmoji.glyph(_picks[0]).length()
	refresh_suggest()
	return true


func toggle_picker() -> void:
	if _picker == null:
		_build_picker()
	_picker.visible = not _picker.visible
	layout(_above, _window.entry_height, _window.width)


func is_picker_open() -> bool:
	return _picker != null and _picker.visible


func _build_picker() -> void:
	_picker = PanelContainer.new()
	_picker.name = "Picker"
	_picker.visible = false
	# Opaque, so the history under it does not read through the emoji.
	var box := StyleBoxFlat.new()
	box.bg_color = GSHudPiece.themed(_window, _window.open_backdrop, &"plate")
	box.bg_color.a = 1.0
	box.border_color = GSHudPiece.theme_colour(_window, &"plate_edge")
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(5.0)
	_picker.add_theme_stylebox_override("panel", box)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300.0, 150.0)
	_picker.add_child(scroll)
	_picker_scroll = scroll
	var grid := GridContainer.new()
	grid.columns = 10
	scroll.add_child(grid)
	for i in GSChatEmoji.count():
		var b := Button.new()
		b.text = GSChatEmoji.glyph_at(i)
		b.tooltip_text = ":%s:" % GSChatEmoji.name_at(i)
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", _font)
		var glyph := b.text
		b.pressed.connect(func() -> void: _insert(glyph))
		grid.add_child(b)
	add_child(_picker)
	_place_picker(_window.entry_height, _window.width)


func _insert(glyph: String) -> void:
	_entry.insert_text_at_caret(glyph)
	_entry.grab_focus()
