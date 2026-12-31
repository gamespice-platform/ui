class_name GSChatLook
extends GSSimHudNode

## The modern-chat settings and server policy of [GSChatWindow], kept apart so the window stays behaviour. Every colour is a
## [GSHudPiece] theme token (the console look by default), so a game restyles the chat with a [GSUiTheme] and nothing here.
## [b]No number is a hard cap[/b]: a count of 0 means unlimited.

## A link in a line was clicked (open history, links allowed by the server and [member make_links]). The window never opens it.
signal link_clicked(url: String)

## A line that names [member mention_name] arrived.
signal mentioned(speaker: String, text: String)

@export_group("Look")

## A dim `HH:MM` before each line.
@export var show_timestamps: bool = true

## An accent `[TEAM]` chip before a line on any channel but the first.
@export var show_channel_tags: bool = true

## The reader's own lines get the accent for the name and the full text colour.
@export var highlight_own: bool = true

## The reader's name, to know which lines are their own. Empty means none is.
@export var own_name: String = ""

## A name to highlight as `@name` in other people's lines (and raise [signal mentioned] for). Empty turns it off.
@export var mention_name: String = ""

## Consecutive lines from one speaker show the name and time once.
@export var group_by_sender: bool = true

## Seconds a group stays open; 0 groups by speaker alone.
@export_range(0.0, 3600.0, 1.0) var group_window_sec: float = 60.0

## One tab per channel over the open history, and an All tab, filtering what it shows. Hidden for a single channel.
@export var show_tabs: bool = true

## Hovering the closed log shows the full history (when the mouse is visible).
@export var hover_history: bool = true

@export_group("Emoji and links")

## Emoji in this box: the font fallback, `:shortcode:` expansion, the suggest strip and the picker. The server's policy
## ([method set_policy]) can still turn them off; this is the game's own switch.
@export var emoji_enabled: bool = true

## The picker button and popup in the entry row.
@export var show_picker: bool = true

## How many shortcodes the suggest strip lists; 0 lists every match.
@export_range(0, 200, 1) var suggest_max: int = 6

## Makes a link in a line clickable and coloured, [b]when the server allows it[/b] ([method set_policy]). Off by default on the server.
@export var make_links: bool = true

## Whether the server allows links; set by [method set_policy]. False until told, as an older server never says.
var links_allowed: bool = false

var _emoji_policy: bool = true


## Takes the server's policy: [code]set_policy(client.emoji_allowed, client.links_allowed)[/code] with GameSpice Chat, or the booleans
## from any other source. Emoji default to allowed and links to refused until this is called, so an older server changes nothing.
func set_policy(emoji: bool, links: bool) -> void:
	_emoji_policy = emoji
	links_allowed = links


## Follows a GameSpice Chat client (duck-typed: [code]emoji_allowed[/code], [code]links_allowed[/code], [signal policy_changed]):
## the policy the server hands a joining client reaches this box with no call from the game. Call it once.
func follow_client(client: Object) -> void:
	if client == null or not client.has_signal(&"policy_changed"):
		return
	var apply := func() -> void: # perf-lint: allow all event-driven, once per policy change
		set_policy(bool(client.get(&"emoji_allowed")), bool(client.get(&"links_allowed")))
	client.connect(&"policy_changed", apply)
	apply.call()


## Whether emoji may be typed and picked now: this box's own switch AND the server's policy.
func emoji_allowed() -> bool:
	return emoji_enabled and _emoji_policy
