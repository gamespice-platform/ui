class_name GSChatEmoji
extends RefCounted

## Emoji for the chat box: `:shortcode:` expansion, the matches for the suggest strip, the picker's set, and the font that draws
## them. No art ships: an emoji is a Unicode character, drawn by a font.
##
## [b]Which font[/b], in order: the theme's `emoji_font` ([member GSUiTheme.emoji_font], a game's own colour or monochrome face),
## else a [SystemFont] over the platform's emoji faces (Noto Color Emoji, Apple Color Emoji, Segoe UI Emoji, Twemoji Mozilla). A
## native build finds one on the machine. [b]A web export has no system fonts[/b], so there a game ships a font and sets
## `emoji_font`; without one an emoji draws as an empty box, which is why [member GSChatWindow.emoji_enabled] can be turned off.
##
## [b]Whether they may be used at all is the server's call[/b] (GameSpice Chat's `allow_emoji`): see [method GSChatWindow.set_policy].

## Shortcode and the code points it expands to, hex, `+` between points. The set is the ones people type in a game's chat.
const TABLE := [
	"smile:1F604", "grin:1F601", "joy:1F602", "laugh:1F606", "wink:1F609", "blush:1F60A", "heart_eyes:1F60D",
	"cool:1F60E", "thinking:1F914", "neutral:1F610", "unamused:1F612", "sweat:1F613", "cry:1F622", "sob:1F62D",
	"angry:1F620", "rage:1F621", "scream:1F631", "sleepy:1F634", "sick:1F922", "skull:1F480", "ghost:1F47B",
	"clown:1F921", "poop:1F4A9", "eyes:1F440", "rofl:1F923", "slight_smile:1F642", "upside_down:1F643",
	"sunglasses:1F60E", "tongue:1F61B", "zany:1F92A", "salute:1FAE1", "pleading:1F97A", "hot:1F975", "cold:1F976",
	"thumbsup:1F44D", "thumbsdown:1F44E", "clap:1F44F", "wave:1F44B", "ok_hand:1F44C", "pray:1F64F", "muscle:1F4AA",
	"point_up:261D+FE0F", "raised_hands:1F64C", "handshake:1F91D", "fist:270A", "v:270C+FE0F", "facepalm:1F926",
	"shrug:1F937", "heart:2764+FE0F", "broken_heart:1F494", "blue_heart:1F499", "fire:1F525", "100:1F4AF",
	"star:2B50", "sparkles:2728", "boom:1F4A5", "zap:26A1", "snowflake:2744+FE0F", "sun:2600+FE0F", "rain:1F327+FE0F",
	"tada:1F389", "trophy:1F3C6", "medal:1F3C5", "crown:1F451", "gem:1F48E", "gift:1F381", "balloon:1F388",
	"gun:1F52B", "bomb:1F4A3", "dagger:1F5E1+FE0F", "shield:1F6E1+FE0F", "sword:2694+FE0F", "target:1F3AF",
	"rocket:1F680", "car:1F697", "airplane:2708+FE0F", "tank:1FA96", "crown2:1F451", "flag:1F3F3+FE0F", "checkered:1F3C1",
	"warning:26A0+FE0F", "x:274C", "check:2705", "question:2753", "exclamation:2757", "no_entry:26D4", "stop:1F6D1",
	"gg:1F91D", "pizza:1F355", "beer:1F37A", "coffee:2615", "cake:1F370", "burger:1F354", "apple:1F34E",
	"dog:1F436", "cat:1F431", "bear:1F43B", "fox:1F98A", "panda:1F43C", "unicorn:1F984", "snake:1F40D", "chicken:1F414",
	"gamepad:1F3AE", "joystick:1F579+FE0F", "dice:1F3B2", "headphones:1F3A7", "music:1F3B5", "mic:1F3A4",
	"clock:1F552", "hourglass:231B", "lock:1F512", "key:1F511", "bulb:1F4A1", "mag:1F50D", "pin:1F4CC",
]

const _SYSTEM_FACES := ["Noto Color Emoji", "Apple Color Emoji", "Segoe UI Emoji", "Twemoji Mozilla", "EmojiOne Color", "Noto Emoji"]

static var _names: PackedStringArray = PackedStringArray()
static var _glyphs: PackedStringArray = PackedStringArray()
static var _pattern: RegEx = null
static var _system: SystemFont = null


static func _ensure() -> void:
	if not _names.is_empty():
		return
	for entry in TABLE:
		var split := String(entry).split(":")
		var text := ""
		for hex in split[1].split("+"):
			text += String.chr(hex.hex_to_int())
		_names.append(split[0])
		_glyphs.append(text)
	_pattern = RegEx.new()
	_pattern.compile(":([a-z0-9_]+):")


## How many shortcodes there are.
static func count() -> int:
	_ensure()
	return _names.size()


## The shortcode at [param index], for the picker.
static func name_at(index: int) -> String:
	_ensure()
	return _names[index]


## The character(s) at [param index].
static func glyph_at(index: int) -> String:
	_ensure()
	return _glyphs[index]


## The characters for [param shortcode] (no colons), or "" when there is none.
static func glyph(shortcode: String) -> String:
	_ensure()
	var i := _names.find(shortcode)
	return "" if i < 0 else _glyphs[i]


## [param text] with every known `:shortcode:` replaced by its emoji; an unknown one is left as typed.
static func expand(text: String) -> String:
	if not text.contains(":"):
		return text
	_ensure()
	var out := text
	# Last match first, so the offsets of the ones before it still hold.
	var found := _pattern.search_all(text)
	for i in range(found.size() - 1, -1, -1):
		var m := found[i]
		var g := glyph(m.get_string(1))
		if g != "":
			out = out.substr(0, m.get_start()) + g + out.substr(m.get_end())
	return out


## Shortcodes that start with [param prefix], at most [param limit] (0 = all). A prefix that is a substring later in the name still
## counts, after the true prefixes.
static func matches(prefix: String, limit: int = 0) -> PackedStringArray:
	_ensure()
	var out := PackedStringArray()
	var later := PackedStringArray()
	for n in _names:
		if n.begins_with(prefix):
			out.append(n)
		elif prefix != "" and n.contains(prefix):
			later.append(n)
	out.append_array(later)
	if limit > 0 and out.size() > limit:
		out.resize(limit)
	return out


## The shortcode being typed just before [param caret] (`:smi` gives `smi`), or null-like "" when the caret is not in one. A token
## needs [param min_chars] letters first, so a time like `12:30` or a lone colon suggests nothing.
static func partial_at(text: String, caret: int, min_chars: int = 2) -> String:
	var start := caret - 1
	while start >= 0:
		var c := text.unicode_at(start)
		var word := (c >= 97 and c <= 122) or (c >= 48 and c <= 57) or c == 95
		if not word:
			break
		start -= 1
	if start < 0 or text.unicode_at(start) != 58 or caret - start - 1 < min_chars:
		return ""
	if start > 0 and text.unicode_at(start - 1) > 32 and text.unicode_at(start - 1) != 58:
		return ""
	return text.substr(start + 1, caret - start - 1)


## Whether [param c] is an emoji code point (or part of one). Matches what GameSpice Chat strips, kept here so this addon does not need it.
static func is_emoji(c: int) -> bool:
	if c < 0xA9:
		return false
	return (c >= 0x1F000 and c <= 0x1FAFF) or (c >= 0x2600 and c <= 0x27BF) or (c >= 0x2300 and c <= 0x23FF) \
		or (c >= 0x2B05 and c <= 0x2B55) or (c >= 0xE0020 and c <= 0xE007F) or c == 0xFE0F or c == 0x20E3 \
		or c == 0xA9 or c == 0xAE or c == 0x203C or c == 0x2049 or c == 0x2122 or c == 0x2139 or c == 0x200D

static func strip(text: String) -> String:
	var out := ""
	for i in text.length():
		var c := text.unicode_at(i)
		if not is_emoji(c):
			out += String.chr(c)
	return out


## [param base] with an emoji face behind it. [param theme_face] is the theme's `emoji_font`; null takes the platform's.
static func font_for(base: Font, theme_face: Font = null) -> Font:
	var face: Font = theme_face if theme_face != null else system_face()
	var variation := FontVariation.new()
	variation.base_font = base if base != null else ThemeDB.fallback_font
	variation.fallbacks = [face]  # perf-lint: allow alloc built once per window
	return variation


static func system_face() -> Font:
	if _system == null:
		_system = SystemFont.new()
		_system.font_names = PackedStringArray(_SYSTEM_FACES)
		_system.allow_system_fallback = true
	return _system
