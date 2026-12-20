class_name GSChatParts
extends RefCounted

## The nodes inside a [GSChatWindow] and the two views it draws them with, so the window is behaviour and this is construction.
## [b]Set every offset, all four AFTER the anchors:[/b] assigning `anchor_right` recomputes offsets from the current (empty) rectangle, so a
## fresh Control stays nought pixels wide and draws nothing while every property reads correctly.

const CHANNEL := "ui.chat"
const SELF_MUTE_SERVICE := &"gs_self_mute"
const SELF_MUTE_SCRIPT := "res://addons/gs_chat/runtime/gs_chat_self_mute.gd"


## Anchors to the bottom edge and then offsets, in that order.
static func anchor_bottom_strip(control: Control, top: float, bottom: float) -> void:
	control.anchor_left = 0.0
	control.anchor_top = 1.0
	control.anchor_right = 1.0
	control.anchor_bottom = 1.0
	control.offset_left = 0.0
	control.offset_top = top
	control.offset_right = 0.0
	control.offset_bottom = bottom


## A feed in the window's look, anchored above the entry and [param rows] tall.
static func make_feed(window: GSChatWindow, node_name: String, rows: int) -> GSFeedView:
	var feed := GSFeedView.new()
	feed.name = node_name
	feed.max_lines = rows
	feed.newest_last = true
	feed.alignment = HORIZONTAL_ALIGNMENT_LEFT
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feed.line_height = window.line_height
	feed.line_gap = window.line_gap
	feed.outline_size = window.outline_size
	var tall := float(rows) * (window.line_height + window.line_gap)
	anchor_bottom_strip(feed, -(tall + window.entry_height), -window.entry_height)
	return feed


## The prompt and the line being typed in, in one row along the bottom.
static func make_entry_row(window: GSChatWindow) -> Dictionary:
	var row := HBoxContainer.new()
	row.name = "Entry"
	anchor_bottom_strip(row, -window.entry_height, 0.0)

	var prompt := Label.new()
	prompt.name = "Prompt"
	row.add_child(prompt)

	var entry := LineEdit.new()
	entry.name = "Line"
	entry.max_length = window.max_length
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.caret_blink = true
	row.add_child(entry)
	return {"row": row, "prompt": prompt, "entry": entry}


## Fills [param view] with the window of [param rows] the scroll position says. [b]Rebuilt, not shifted[/b]: twelve `add_line` calls cost
## nothing next to a frame, and a view built from the history each time cannot drift out of step with it.
static func show_history(window: GSChatWindow, view: GSFeedView, rows: Array, scroll: int) -> void:
	var end := rows.size() - scroll
	var start := maxi(0, end - window.history_lines)

	view.clear()

	for i in range(start, end):
		view.add_line(rows[i])

	# A reader scrolled back is told there is more below, in the last row.
	if scroll > 0 and view.line_count() > 0:
		var lines := view.lines()
		lines[lines.size() - 1] = {
			"parts": [{"text": "▼ %d newer — Page Down" % scroll, "colour": Color(0.70, 0.72, 0.78)}],
			"at_ms": Time.get_ticks_msec(),
		}

	# Sized to its rows: GSFeedView draws from its top edge, so a view twelve rows tall
	# holding five drew them at the top with a gap over the entry.
	var shown := maxi(view.line_count(), 1)
	view.offset_top = -(float(shown) * (window.line_height + window.line_gap) + window.entry_height)
	window.place_tabs(shown)
	view.queue_redraw()


## The shared block list: registry `gs_self_mute`, else GameSpice Chat's script by path, else null.
static func find_self_mute() -> Object:
	var found: Object = GSRegistry.get_service(SELF_MUTE_SERVICE)

	if found == null and ResourceLoader.exists(SELF_MUTE_SCRIPT):
		var script: Variant = load(SELF_MUTE_SCRIPT)
		if script is Script and (script as Script).can_instantiate():
			var shared: Variant = (script as Script).call(&"shared")
			found = shared if shared is Object else null

	return found


const DEFAULT_COLOUR := Color(0.88, 0.90, 0.94)


static func index_of(channels: Array[Dictionary], id: StringName) -> int:
	for i in range(channels.size()):
		if StringName(str(channels[i].get("id", &""))) == id:
			return i
	return -1


static func label_of(channels: Array[Dictionary], id: StringName) -> String:
	var index := index_of(channels, id)
	return "Say" if index < 0 else str(channels[index].get("label", "Say"))


static func colour_of(channels: Array[Dictionary], id: StringName) -> Color:
	var index := index_of(channels, id)
	var colour: Variant = DEFAULT_COLOUR if index < 0 else channels[index].get("colour", DEFAULT_COLOUR)
	return colour if colour is Color else DEFAULT_COLOUR


## The first channel's id, or `all` for a box with none.
static func first_channel(channels: Array[Dictionary]) -> StringName:
	return &"all" if channels.is_empty() else StringName(str(channels[0].get("id", &"all")))


## The channel marked `"team": true`, or [param fallback] for a game with no teams.
static func team_channel(channels: Array[Dictionary], fallback: StringName) -> StringName:
	for entry in channels:
		if bool(entry.get("team", false)):
			return StringName(str(entry.get("id", &"all")))
	return fallback


## Creates the open, team and cycle actions the project lacks, at the window's default bindings.
static func register_actions(window: GSChatWindow) -> void:
	if window.open_action != &"":
		GSInputBinding.ensure_action(window.open_action, window.default_open_binding)
	if window.team_action != &"" and window.default_team_binding != "":
		GSInputBinding.ensure_action(window.team_action, window.default_team_binding)
	if window.cycle_action != &"" and window.default_cycle_binding != "":
		GSInputBinding.ensure_action(window.cycle_action, window.default_cycle_binding)

	# What the keys ENDED UP as, not what was asked for: ensure_action keeps a binding the
	# project or the player already has, so "Y does not open chat" is answered by this line.
	GSLog.debug(CHANNEL, "chat keys", {
		"open": GSInputBinding.describe_action(window.open_action),
		"team": GSInputBinding.describe_action(window.team_action),
		"cycle": GSInputBinding.describe_action(window.cycle_action),
	})


## [param rows] whose channel is [param channel] or none (a system line shows under every tab).
static func filtered(rows: Array, row_channel: Array[StringName], channel: StringName) -> Array: # perf-lint: allow all event-driven (a line arrives or a key is pressed), not per frame
	var out: Array = [] # perf-lint: allow all event-driven (a line arrives or a key is pressed), not per frame
	for i in rows.size():
		var c: StringName = row_channel[i] if i < row_channel.size() else &""
		if c == &"" or c == channel:
			out.append(rows[i])
	return out


## The font the feeds draw with: the theme's default with an emoji face behind it. The plain default when emoji are off.
static func chat_font(window: GSChatWindow) -> Font:
	var base := window.get_theme_default_font()
	if not window.emoji_enabled:
		return base
	var face: Font = window.get_theme_font(&"emoji", &"GSChat") if window.has_theme_font(&"emoji", &"GSChat") else null
	return GSChatEmoji.font_for(base, face)


## Gives both feeds the chat font and the entry the console line edit's look (field fill, edge, themed radius, mono face).
static func apply_look(window: GSChatWindow, feed: GSFeedView, history: GSFeedView, entry: LineEdit, prompt: Label, font: Font) -> void:
	var t := Theme.new()
	t.default_font = font
	for f in [feed, history]:
		if f != null:
			f.theme = t
	if entry == null:
		return
	var box := StyleBoxFlat.new()
	box.bg_color = GSHudPiece.theme_colour(window, &"field")
	box.border_color = GSHudPiece.theme_colour(window, &"plate_edge")
	box.set_border_width_all(GSHudPiece.theme_number(window, &"plate_border", 1))
	box.set_corner_radius_all(maxi(0, GSHudPiece.theme_number(window, &"plate_radius", 6)))
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	for state in ["normal", "focus", "read_only"]:
		entry.add_theme_stylebox_override(state, box)
	entry.add_theme_color_override("font_color", GSHudPiece.theme_colour(window, &"text"))
	entry.add_theme_color_override("caret_color", GSHudPiece.theme_colour(window, &"accent"))
	entry.add_theme_font_override("font", font)
	entry.placeholder_text = ""
	prompt.add_theme_font_override("font", font)


## Draws the open box's panel under [param view]: the plate fill and edge, rounded as the theme says, or [member GSChatWindow.open_backdrop]
## when a game set one. Returns the reused box.
static func draw_panel(window: GSChatWindow, view: GSFeedView, box: StyleBoxFlat) -> StyleBoxFlat:
	if view == null:
		return box
	if box == null:
		box = StyleBoxFlat.new()
		box.anti_aliasing = true
	var fill := GSHudPiece.themed(window, window.open_backdrop, &"plate")
	box.bg_color = fill
	box.border_color = GSHudPiece.theme_colour(window, &"plate_edge")
	box.set_border_width_all(GSHudPiece.theme_number(window, &"plate_border", 1))
	box.set_corner_radius_all(maxi(0, GSHudPiece.theme_number(window, &"plate_radius", 6)))
	var top := -window.line_gap * 2.0 - 4.0
	view.draw_style_box(box, Rect2(-8.0, top, view.size.x + 16.0, view.size.y - top + window.entry_height + 4.0))
	return box


## The first link in the history row under the mouse, or "" (links off, no row, no link).
static func link_at(window: GSChatWindow, view: GSFeedView) -> String:
	if view == null or not view.visible or not window.links_allowed or not window.make_links:
		return ""
	var at := view.get_local_mouse_position()
	if at.x < 0.0 or at.x > view.size.x or at.y < 0.0 or at.y > view.size.y:
		return ""
	var index := int(at.y / (window.line_height + window.line_gap))
	var lines := view.lines()
	if index < 0 or index >= lines.size():
		return ""
	var text := ""
	for part in lines[index]["parts"]:
		text += str(part.get("text", "")) # perf-lint: allow all event-driven (a line arrives or a key is pressed), not per frame
	return GSChatStyle.first_link(text)


## Runs `!sm` / `/sm` on the block list and says whether it did. [param say] gets each reply line.
static func ran_locally(mutes: Object, text: String, say: Callable) -> bool:
	if mutes == null or not mutes.has_method(&"claims_chat") or not bool(mutes.call(&"claims_chat", text)): # perf-lint: allow all event-driven (a line arrives or a key is pressed), not per frame
		return false
	var reply: Variant = mutes.call(&"handle_chat", text) # perf-lint: allow all event-driven (a line arrives or a key is pressed), not per frame
	if reply is PackedStringArray or reply is Array:
		for line in reply:
			say.call(str(line)) # perf-lint: allow all event-driven (a line arrives or a key is pressed), not per frame
	return true


## Appends [param text] to the recall list, deduplicated at the head only and bounded by [param limit] (0 = nothing kept).
static func remember_sent(sent: PackedStringArray, text: String, limit: int) -> void:
	if limit <= 0 or (sent.size() > 0 and sent[sent.size() - 1] == text):
		return
	sent.append(text)
	while sent.size() > limit:
		sent.remove_at(0)


## Appends a row and its channel to the history, bounded by [param limit].
static func keep_row(history: Array, row_channel: Array[StringName], row: Array, channel: StringName, limit: int) -> void: # perf-lint: allow all event-driven (a line arrives or a key is pressed), not per frame
	if limit <= 0:
		return
	history.append(row)
	row_channel.append(channel)
	while history.size() > limit:
		history.remove_at(0)
		row_channel.remove_at(0)


static func describe_lines(state: Dictionary) -> PackedStringArray: # perf-lint: allow all event-driven (a line arrives or a key is pressed), not per frame
	var out := PackedStringArray() # perf-lint: allow all event-driven (a line arrives or a key is pressed), not per frame
	for key in state:
		out.append("%s: %s" % [key, str(state[key])])
	return out


## The "Say: " label beside the entry, in the channel's colour; rebuilt only when the channel (or its label) changed.
static func set_prompt(prompt: Label, channels: Array[Dictionary], channel: StringName) -> void:
	var label := label_of(channels, channel)
	var colour := colour_of(channels, channel)
	if prompt.has_meta(&"label") and prompt.get_meta(&"label") == label and prompt.get_theme_color(&"font_color") == colour:
		return
	prompt.set_meta(&"label", label)
	prompt.text = label + ": "  # perf-lint: allow string_build only when the channel changed
	prompt.add_theme_color_override("font_color", colour)
