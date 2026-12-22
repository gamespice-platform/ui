class_name GSChatStyle
extends RefCounted

## Turns a chat line into the coloured fragments [GSFeedView] draws: a dim timestamp, an accent channel chip, the speaker, then the
## text with `@mentions` and (only when the server allows them) links picked out. Every colour is a [GSHudPiece] theme token, so the
## look is the console's by default and follows a runtime theme change; a colour the game passes in wins.
##
## Built when a line arrives, never per frame: the feeds only draw what is made here.

const LINK_PATTERN := "https?://[^\\s]+"

static var _link: RegEx = null


## A chat line's text as the player typed it. A server's chat filter sends brackets as `[lb]` and `[rb]`, for boxes that
## read markup; this box draws plain text, so a player named "[TMC] Ann" would otherwise read "[lb]TMC[rb] Ann".
static func plain(text: String) -> String:
	return text.replace("[lb]", "[").replace("[rb]", "]") if text.contains("[") else text


## The fragments for one said line. [param grouped] drops the timestamp, chip and name (the previous line was the same speaker),
## leaving an indent so the text still lines up. [param own] marks the reader's own line.
static func said(
	w: GSChatWindow, speaker: String, text: String, speaker_colour: Color, text_colour: Color,
	channel: StringName, own: bool, grouped: bool
) -> Array:
	var out: Array = []
	var dim := GSHudPiece.theme_colour(w, &"faint")
	var accent := GSHudPiece.theme_colour(w, &"accent")

	if grouped:
		out.append({"text": "    ", "colour": dim})
	else:
		if w.show_timestamps:
			out.append({"text": "%s " % _clock(), "colour": dim})
		if w.show_channel_tags and channel != &"" and channel != GSChatParts.first_channel(w.channels):
			out.append({"text": "[%s] " % GSChatParts.label_of(w.channels, channel).to_upper(), "colour": GSChatParts.colour_of(w.channels, channel)})
		out.append({"text": "%s:" % speaker, "colour": accent if own and w.highlight_own else speaker_colour})

	var body := text_colour
	if own and w.highlight_own:
		body = GSHudPiece.theme_colour(w, &"text")
	_body(w, text, body, out)
	return out


## The text split into plain, mention and link fragments, appended to [param out].
static func _body(w: GSChatWindow, text: String, colour: Color, out: Array) -> void:
	var mention := w.mention_name.strip_edges()
	var links := w.links_allowed and w.make_links
	if mention == "" and not links:
		out.append({"text": text, "colour": colour})
		return

	var at := 0
	var n := text.length()
	var accent := GSHudPiece.theme_colour(w, &"accent")
	var pick := GSHudPiece.theme_colour(w, &"highlight")
	var tag := "@" + mention
	while at < n:
		var m := -1 if mention == "" else text.findn(tag, at)
		var l := -1
		var link_end := -1
		if links:
			var hit := _links().search(text, at)
			if hit != null:
				l = hit.get_start()
				link_end = hit.get_end()
		var use_link := l >= 0 and (m < 0 or l < m)
		var next := l if use_link else m
		if next < 0:
			out.append({"text": text.substr(at), "colour": colour})
			return
		if next > at:
			out.append({"text": text.substr(at, next - at), "colour": colour})
		if use_link:
			out.append({"text": text.substr(l, link_end - l), "colour": accent})
			at = link_end
		else:
			out.append({"text": tag, "colour": pick})
			at = m + tag.length()


## The first link in [param text], or "".
static func first_link(text: String) -> String:
	var hit := _links().search(text)
	return "" if hit == null else hit.get_string()


static func mentions(text: String, name_: String) -> bool:
	return name_.strip_edges() != "" and text.findn("@" + name_.strip_edges()) >= 0


static func _links() -> RegEx:
	if _link == null:
		_link = RegEx.new()
		_link.compile(LINK_PATTERN)
	return _link


static func _clock() -> String:
	var t := Time.get_time_dict_from_system()
	return "%02d:%02d" % [t["hour"], t["minute"]]
