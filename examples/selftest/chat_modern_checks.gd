extends "console_theme_checks.gd"

## The modern chat box (API 35): emoji and links policy, shortcodes, mentions, grouping, tabs, theme tokens.


func _fresh_chat() -> GSChatWindow:
	var chat := GSChatWindow.new()
	chat.place_bottom_left = false
	chat.register_actions = false
	chat.self_mute_enabled = false
	add_child(chat)
	chat._ensure_built()
	return chat


func _all_text(chat: GSChatWindow) -> String:
	var out := ""
	for row in chat.history():
		for part in (row as Array):
			out += str((part as Dictionary).get("text", ""))
		out += "\n"
	return out


func _test_chat_modern() -> void:
	_section("modern chat")

	# Shortcodes.
	_check(GSChatEmoji.glyph("smile") != "" and GSChatEmoji.expand("hi :smile: there") == "hi %s there" % GSChatEmoji.glyph("smile"),
		"a :shortcode: expands to its character")
	_check(GSChatEmoji.expand(":nosuchcode:") == ":nosuchcode:", "an unknown shortcode is left as typed")
	_check(GSChatEmoji.matches("smi", 5).size() > 0 and GSChatEmoji.partial_at("hello :smi", 10) == "smi",
		"a half-typed shortcode is found and suggested")
	_check(GSChatEmoji.strip("a%sb" % GSChatEmoji.glyph("smile")) == "ab", "strip removes emoji characters")

	# Emoji policy.
	var chat := _fresh_chat()
	_check(chat.emoji_allowed() and not chat.links_allowed, "with no policy sent (an older server) emoji are on and links off")
	chat.set_policy(false, false)
	_check(not chat.emoji_allowed(), "set_policy(false, ...) turns emoji off")
	var sent: Array = []
	chat.submitted.connect(func(text: String, _c: StringName) -> void: sent.append(text))
	chat.open()
	chat._on_submitted("hi :smile: %s" % GSChatEmoji.glyph("smile"))
	_check(sent.size() == 1 and not GSChatEmoji.is_emoji(String(sent[0]).unicode_at(String(sent[0]).length() - 1)),
		"with emoji off the line leaves without any")
	chat.set_policy(true, false)
	chat.open()
	chat._on_submitted("go :smile:")
	_check(sent.size() == 2 and String(sent[1]).contains(GSChatEmoji.glyph("smile")), "with emoji on a shortcode leaves as the character")

	# Links.
	var accent := GSHudPiece.theme_colour(chat, &"accent")
	var off := GSChatStyle.said(chat, "bob", "see https://example.com now", Color.WHITE, Color.WHITE, &"", false, true)
	chat.set_policy(true, true)
	var on := GSChatStyle.said(chat, "bob", "see https://example.com now", Color.WHITE, Color.WHITE, &"", false, true)
	_check(off.size() == 2 and chat.links_allowed and on.size() == 4 and (on[2] as Dictionary)["colour"] == accent,
		"a link is plain text until the policy allows links, then an accent fragment")

	# Mentions and own messages.
	chat.own_name = "me"
	chat.mention_name = "me"
	var heard: Array = []
	chat.mentioned.connect(func(speaker: String, _t: String) -> void: heard.append(speaker))
	chat.add_said("bob", "hey @me look")
	chat.add_said("me", "talking to @me")
	_check(heard == ["bob"], "an @mention of the player is signalled, their own line is not")

	# Grouping.
	chat.clear()
	chat.group_by_sender = true
	chat.group_window_sec = 0.0
	chat.add_said("ann", "one")
	chat.add_said("ann", "two")
	var text := _all_text(chat)
	_check(text.count("ann") == 1, "a second line from the same sender carries no repeated name (%d)" % text.count("ann"))
	chat.group_by_sender = false
	chat.add_said("ann", "three")
	_check(_all_text(chat).count("ann") == 2, "grouping off names every line")

	# Tab filter.
	chat.clear()
	chat.add_said("ann", "to all", Color.WHITE, Color.WHITE, &"all")
	chat.add_said("ann", "to team", Color.WHITE, Color.WHITE, &"team")
	chat.set_filter(&"team")
	var filtered := _all_text(chat)
	_check(filtered.contains("to team") and not filtered.contains("to all") and chat.filter() == &"team", "a tab shows one channel")
	chat.set_filter(&"")
	_check(_all_text(chat).contains("to all"), "and the all tab shows everything")

	_test_theme_tokens(chat)
	_test_bracket_names()
	_test_follow_client(chat)

	chat.queue_free()
	_done()


## An emoji font and a runtime theme swap both reach the box.
func _test_theme_tokens(chat: GSChatWindow) -> void:
	var t := GSUiTheme.console()
	t.emoji_font = SystemFont.new()
	_check(t.build().get_font(&"emoji", &"GSChat") != null, "a theme's emoji_font reaches the built Theme")
	_check(GSUiTheme.console().emoji_font == null, "and no emoji font is set by default")
	var before := GSHudPiece.theme_colour(chat, &"accent")
	chat.theme = GSUiTheme.dark().build()
	_check(GSHudPiece.theme_colour(chat, &"accent") != before or GSUiTheme.dark().accent == GSUiTheme.console().accent,
		"a runtime theme swap changes the colours the chat draws with")


## A chat filter's bracket escapes are drawn and matched as the characters.
func _test_bracket_names() -> void:
	var chat := _fresh_chat()
	chat.own_name = "[TMC] me"
	chat.mention_name = "me"
	var heard: Array = []
	var hear := func(speaker: String, _t: String) -> void: heard.append(speaker)
	chat.mentioned.connect(hear)
	chat.add_said("[lb]TMC[rb] me", "a [lb]b[rb]lue[lb]/b[rb] door for @me")
	chat.mentioned.disconnect(hear)
	var tagged := _all_text(chat)
	_check(tagged.contains("[TMC] me") and tagged.contains("a [b]lue[/b] door") and not tagged.contains("[lb]"), "a bracketed name and text read as typed (%s)" % tagged)
	_check(heard.is_empty(), "and a bracketed name is still the player's own")
	chat.queue_free()


## follow_client: the policy a server hands a joining client reaches the box by itself.
func _test_follow_client(chat: GSChatWindow) -> void:
	var stub := _PolicyStub.new()
	chat.follow_client(stub)
	stub.emoji_allowed = false
	stub.policy_changed.emit()
	_check(not chat.emoji_allowed(), "follow_client: a client's policy_changed turns emoji off in the box")
	stub.emoji_allowed = true
	stub.links_allowed = true
	stub.policy_changed.emit()
	_check(chat.emoji_allowed() and chat.links_allowed, "and back on, with links")
	_test_picker_layout()


class _PolicyStub extends RefCounted:
	signal policy_changed()
	var emoji_allowed: bool = true
	var links_allowed: bool = false


## The emoji picker stays inside the box, over the history: never over the entry line or the channel tabs.
func _test_picker_layout() -> void:
	var chat := _fresh_chat()
	chat.channels = [{"id": &"all", "label": "Say"}, {"id": &"team", "label": "Say (TEAM)", "team": true}]
	chat.open(&"all")
	var assist: GSChatAssist = chat._assist
	for rows in [0, 3, chat.max_lines]:
		assist.size = Vector2(chat.width, float(chat.max_lines) * (chat.line_height + chat.line_gap) + chat.entry_height)
		chat.place_tabs(rows)
		if not chat.is_picker_open():
			chat.toggle_picker()
		chat.place_tabs(rows)
		var picker: Control = assist._picker
		var tabs: Control = assist._tabs
		var box := Rect2(Vector2.ZERO, assist.size)
		var label := "with %d rows in the log" % rows
		_check(chat.is_picker_open(), "the picker opens (%s)" % label)
		_check(picker.position.x >= 0.0 and picker.position.x + picker.size.x <= box.size.x + 0.5, "the picker is not wider than the box (%s)" % label)
		_check(picker.position.y + picker.size.y <= box.size.y - chat.entry_height, "the picker ends above the entry line (%s)" % label)
		_check(picker.position.y >= tabs.position.y + GSChatAssist.TAB_HEIGHT, "the picker starts below the channel tabs (%s)" % label)
	chat.queue_free()
