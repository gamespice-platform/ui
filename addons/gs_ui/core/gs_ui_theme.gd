@tool
class_name GSUiTheme
extends Resource

## Builds a whole [Theme] out of a palette and a scale, with no art assets.
##
## [b]GameSpice UI ships no textures, no fonts and no nine-patches, and that is the point.[/b]
## An addon that shipped art would impose its art on every game that installed it, and
## the first thing anyone does is replace it — so the theme is generated from
## [StyleBoxFlat]s at runtime. A game that wants a real theme assigns one and this
## class is never used; a game that wants to ship *today* gets something legible.
##
## The palette is deliberately flat and high-contrast, which is what a dev-textured
## arena shooter wants anyway.

# No log channel: a value object. It turns a palette into a Theme and cannot fail
# against anything outside the process.

## The Console palette as constants, for styles that must be constant expressions.
const CONSOLE_BACKGROUND := Color(0.055, 0.062, 0.078, 1.0)
const CONSOLE_ACCENT := Color(0.36, 0.78, 1.0, 1.0)
const CONSOLE_TEXT := Color(0.93, 0.95, 0.98, 1.0)
const CONSOLE_TEXT_DIM := Color(0.62, 0.67, 0.75, 1.0)
const CONSOLE_TEXT_FAINT := Color(0.42, 0.47, 0.55, 1.0)
const CONSOLE_DANGER := Color("ff7a7a")
const CONSOLE_GOOD := Color(0.40, 0.84, 0.55, 1.0)

@export_group("Palette")

@export var background: Color = Color(0.08, 0.09, 0.11, 0.92)
@export var surface: Color = Color(0.14, 0.15, 0.18, 0.95)
@export var surface_hover: Color = Color(0.20, 0.22, 0.26, 0.95)
@export var surface_pressed: Color = Color(0.10, 0.11, 0.13, 0.95)
@export var outline: Color = Color(0.32, 0.35, 0.40, 1.0)
@export var accent: Color = Color(0.35, 0.70, 1.0, 1.0)
@export var text: Color = Color(0.92, 0.93, 0.95, 1.0)
@export var text_dim: Color = Color(0.62, 0.65, 0.70, 1.0)
@export var danger: Color = Color(0.90, 0.30, 0.28, 1.0)
@export var good: Color = Color(0.35, 0.80, 0.45, 1.0)
## What a HUD piece draws to say "yours" or "special": your own row, a headshot's number.
@export var highlight: Color = Color(1.0, 0.8, 0.22, 1.0)

@export_group("Metrics")

@export_range(0.0, 24.0, 1.0) var corner: float = 3.0
@export_range(0.0, 6.0, 1.0) var border: float = 1.0
@export_range(2.0, 32.0, 1.0) var padding: float = 8.0
@export_range(8, 48, 1) var font_size: int = 15
@export_range(8, 64, 1) var heading_size: int = 22

@export_group("Font")

## Optional. Left null the engine default is used, which is legible everywhere and is
## the only font guaranteed to exist on a web export.
@export var font: Font = null

## A face for emoji in chat ([GSChatEmoji]). Null uses the platform's emoji font; a web export has none, so a game ships one here.
@export var emoji_font: Font = null

## A monospace face for tables and numbers ([method mono_font]). Null uses [member font].
@export var mono_font: Font = null

@export_group("Chrome")

## Panel look: the fill's alpha is multiplied by this, so one token dims every panel
## without touching the palette. 1.0 leaves [member background] and [member surface] as set.
@export_range(0.0, 1.0, 0.01) var panel_opacity: float = 1.0
## Width of the bottom edge of a panel, in pixels. 0 keeps it the same as [member border].
## The console's panel has a 2px bottom edge under a 1px frame.
@export_range(0.0, 8.0, 1.0) var border_bottom: float = 0.0
## Corner radius of the top corners of a panel; -1 uses [member corner]. The console's
## panel is square on top (it hangs from the screen edge) and round underneath.
@export_range(-1.0, 32.0, 1.0) var corner_top: float = -1.0
## Radius of buttons, fields and chips; -1 uses [member corner].
@export_range(-1.0, 32.0, 1.0) var radius_chip: float = -1.0
## Radius of a solid (primary) button and a pill; -1 uses [member radius_chip].
@export_range(-1.0, 32.0, 1.0) var radius_pill: float = -1.0
## Drop shadow under a panel; a transparent colour or a size of 0 draws none.
@export var shadow_color: Color = Color(0, 0, 0, 0)
@export_range(0, 64, 1) var shadow_size: int = 0
## True draws a button as a ghost: no fill or frame at rest, [member row_hover] under the
## mouse, an [member accent] wash when pressed. False is the filled button of [method dark].
@export var ghost_buttons: bool = false
## A screen's title is a header bar, the console's: small accent capitals on the left, a dim
## count on the right and a hairline under them. Off: a centred dim line.
@export var title_bar: bool = false
## Fill of a text field and a slider track; transparent uses [member surface_pressed].
@export var field_fill: Color = Color(0, 0, 0, 0)
## The frame of a field; transparent uses [member outline].
@export var field_outline: Color = Color(0, 0, 0, 0)

@export_group("HUD")

## Corner radius of a HUD piece's main plate (ammo, vitals, key prompt, status lines); -1 keeps each piece's own.
@export_range(-1, 32, 1) var hud_plate_radius: int = -1
## True draws a HUD piece's numbers in [member mono_font] (the console's face) instead of the bold fallback.
@export var hud_mono: bool = false
## Fill of the bar tracks and the screen dimmer behind a ballot or the open chat. Transparent derives them from the palette.
@export var hud_track: Color = Color(0, 0, 0, 0)
@export var hud_shade: Color = Color(0, 0, 0, 0)

@export_group("Rows and text")

## Under the mouse: a table row, a ghost button, a list entry. Transparent draws nothing.
@export var row_hover: Color = Color(1, 1, 1, 0.07)
## The accent chip behind your own row or the selected one, as a wash of [member accent]
## at this alpha; its frame is the accent at about twice it.
@export_range(0.0, 1.0, 0.01) var chip_alpha: float = 0.0
## A table's header row and a caption; transparent uses [member text_dim].
@export var header_text: Color = Color(0, 0, 0, 0)
## The quietest text: a placeholder, a timestamp, a count.
@export var text_faint: Color = Color(0.45, 0.48, 0.55, 1.0)
## Ink on a solid accent button or chip.
@export var text_on_accent: Color = Color(0.04, 0.07, 0.14, 1.0)

@export_group("Tags")

## The level colours: a ping, an error line, a warning. The console's ERR / WRN / DBG / TRC.
@export var tag_error: Color = Color("ff7a7a")
@export var tag_warn: Color = Color("ffc857")
@export var tag_debug: Color = Color("7c879a")
@export var tag_trace: Color = Color("667184")
@export var tag_stamp: Color = Color("4b5466")
## A good level (a low ping); the same green as [member good] unless a theme sets it.
@export var tag_good: Color = Color(0.35, 0.80, 0.45, 1.0)
## Ink on a search-highlight chip.
@export var tag_chip_ink: Color = Color("0b0e14")
## A suggestion line and its "+N more".
@export var tag_hint: Color = Color(0.553, 0.596, 0.671, 1.0)
@export var tag_more: Color = Color(0.337, 0.376, 0.459, 1.0)


static func dark() -> GSUiTheme:
	return GSUiTheme.new()


static func light() -> GSUiTheme:
	var theme := GSUiTheme.new()
	theme.background = Color(0.94, 0.94, 0.96, 0.96)
	theme.surface = Color(0.99, 0.99, 1.0, 1.0)
	theme.surface_hover = Color(0.92, 0.93, 0.96, 1.0)
	theme.surface_pressed = Color(0.86, 0.88, 0.92, 1.0)
	theme.outline = Color(0.72, 0.74, 0.78, 1.0)
	theme.text = Color(0.10, 0.11, 0.13, 1.0)
	theme.text_dim = Color(0.38, 0.40, 0.44, 1.0)
	return theme


const UI_FONT_PATH := "res://addons/gs_core/fonts/InterVariable.ttf"


## The look of the in-game console, and the default theme of every GameSpice screen.
##
## A near-black panel at 88% with a faint 1px frame and a 2px edge underneath, square on top
## and round below, a soft shadow, ghost buttons that wash with the accent when pressed,
## black-tinted fields, an ice-blue accent. [code]GSConsoleStyle[/code] in GameSpice Console
## holds the same numbers (it cannot import this class), and the selftests of both pin them.
static func console() -> GSUiTheme:
	var theme := GSUiTheme.new()
	theme.background = CONSOLE_BACKGROUND
	theme.surface = Color(0.055, 0.062, 0.078, 1.0)
	theme.surface_hover = Color(1, 1, 1, 0.07)
	theme.surface_pressed = Color(0.36, 0.78, 1.0, 0.2)
	theme.outline = Color(1, 1, 1, 0.07)
	theme.accent = CONSOLE_ACCENT
	theme.text = CONSOLE_TEXT
	theme.text_dim = CONSOLE_TEXT_DIM
	theme.text_faint = CONSOLE_TEXT_FAINT
	theme.text_on_accent = Color(0.04, 0.07, 0.10, 1.0)
	theme.header_text = Color(0.62, 0.67, 0.75, 1.0)
	theme.danger = CONSOLE_DANGER
	theme.good = CONSOLE_GOOD
	theme.tag_good = Color(0.40, 0.84, 0.55, 1.0)
	theme.corner = 12.0
	theme.corner_top = 0.0
	theme.radius_chip = 6.0
	theme.radius_pill = 14.0
	theme.border = 1.0
	theme.border_bottom = 2.0
	theme.padding = 8.0
	theme.font_size = 14
	theme.heading_size = 20
	theme.panel_opacity = 0.88
	theme.shadow_color = Color(0, 0, 0, 0.45)
	theme.shadow_size = 18
	theme.ghost_buttons = true
	theme.title_bar = true
	theme.field_fill = Color(0, 0, 0, 0.28)
	theme.field_outline = Color(1, 1, 1, 0.08)
	theme.row_hover = Color(1, 1, 1, 0.07)
	theme.chip_alpha = 0.2
	theme.hud_plate_radius = 6
	theme.font = default_face()
	return theme


## What a game gets when it names no theme: [method console]. One place, so changing the
## family's default look is one line. [method dark], [method light] and [method space] stay
## for a game that asks for them by name.
static func default_theme() -> GSUiTheme:
	return console()


## gs-core's Inter with even-width digits, the console look's UI face; null (the engine
## default) where gs-core has none. Fresh, like [method default_mono].
static func default_face(weight: int = 400) -> Font:
	var file: Font = null
	if ResourceLoader.exists(UI_FONT_PATH):
		file = load(UI_FONT_PATH) as Font
	elif FileAccess.file_exists(UI_FONT_PATH):
		var raw := FontFile.new()  # perf-lint: allow alloc built once per theme, never per frame
		if raw.load_dynamic_font(UI_FONT_PATH) == OK:
			file = raw
	if file == null:
		return null
	var face := FontVariation.new()  # perf-lint: allow alloc built once per theme
	face.base_font = file
	var server := TextServerManager.get_primary_interface()
	face.variation_opentype = {server.name_to_tag("wght"): weight}  # perf-lint: allow alloc built once per theme, never per frame
	face.opentype_features = {server.name_to_tag("tnum"): 1}  # perf-lint: allow alloc built once per theme, never per frame
	return face


## A fresh [SystemFont] over the usual monospace faces, for a theme that wants a mono table face. A fresh object
## rather than a cached one for the reason [method build] gives.
static func default_mono() -> Font:
	var face := SystemFont.new()  # perf-lint: allow alloc built once per theme, never per frame
	face.font_names = PackedStringArray([  # perf-lint: allow alloc built once per theme
		"JetBrains Mono", "Fira Code", "Cascadia Mono", "Consolas", "DejaVu Sans Mono", "Menlo", "monospace",
	])
	return face


## The font for tables and numbers: [member mono_font], else [member font], else null (the
## engine default).
func table_font() -> Font:
	return mono_font if mono_font != null else font


## A level colour for a ping in milliseconds: good, plain, warn, error. The scoreboard's
## "level-style" ping; the thresholds are arguments so a game can move them.
func ping_colour(ms: float, good_ms: float = 60.0, warn_ms: float = 120.0, bad_ms: float = 200.0) -> Color:
	if ms <= good_ms:
		return tag_good
	if ms <= warn_ms:
		return text
	if ms <= bad_ms:
		return tag_warn
	return tag_error


## The header-row colour: [member header_text], else [member text_dim].
func header_colour() -> Color:
	return header_text if header_text.a > 0.0 else text_dim


## The chip behind your own or the selected row; null when [member chip_alpha] is 0, and the
## row is then only recoloured.
func row_chip_box(unit: float = 1.0) -> StyleBoxFlat:
	if chip_alpha <= 0.0:
		return null
	var box := StyleBoxFlat.new()
	box.bg_color = Color(accent, chip_alpha)
	box.border_color = Color(accent, minf(1.0, chip_alpha * 2.2))
	box.set_border_width_all(maxi(1, int(round(border * unit))))
	box.set_corner_radius_all(int(round(chip_radius() * unit)))
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


## The box under a hovered row; null when [member row_hover] is transparent.
func row_hover_box(unit: float = 1.0) -> StyleBoxFlat:
	if row_hover.a <= 0.0:
		return null
	var box := StyleBoxFlat.new()
	box.bg_color = row_hover
	box.set_corner_radius_all(int(round(chip_radius() * unit)))
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


## Dark, in deep blue, for a game that happens somewhere with stars in it.
##
## A palette and nothing more — same builder, same metrics discipline as [method dark].
## The reason it exists rather than each game hand-tinting nine colours: a neutral grey
## card in front of [GSStarfield] reads as a screenshot of a different program pasted over
## the game, and the fix for that is one palette shared by the menu and the HUD, not two
## that nearly agree.
static func space() -> GSUiTheme:
	var theme := GSUiTheme.new()
	theme.background = Color(0.055, 0.062, 0.100, 0.92)
	theme.surface = Color(0.075, 0.085, 0.135, 0.92)
	theme.surface_hover = Color(0.110, 0.130, 0.190, 0.95)
	theme.surface_pressed = Color(0.042, 0.048, 0.082, 0.95)
	theme.outline = Color(0.30, 0.44, 0.72, 0.45)
	theme.accent = Color(0.36, 0.68, 1.00, 1.0)
	theme.text = Color(0.90, 0.93, 0.98, 1.0)
	theme.text_dim = Color(0.55, 0.61, 0.72, 1.0)
	# Rounder than the default, which is 3px and deliberately utilitarian. A panel floating
	# on a starfield is a card, and a card with square corners looks like a crash dialog.
	theme.corner = 12.0
	theme.padding = 13.0
	theme.heading_size = 26
	return theme


## Builds a [Theme]. [param scale] multiplies every metric.
##
## A fresh object every call rather than a cached one: a [Theme] is mutable and shared,
## and handing the same instance to two windows means a game that tweaks one tweaks
## both.
func build(scale: float = 1.0) -> Theme:
	var theme := Theme.new()
	var unit := maxf(0.25, scale)

	theme.default_font_size = int(round(float(font_size) * unit))

	if font != null:
		theme.default_font = font
	if emoji_font != null:
		theme.set_font(&"emoji", &"GSChat", emoji_font)

	_style_panel(theme, unit)
	_style_button(theme, unit)
	_style_label(theme, unit)
	_style_line_edit(theme, unit)
	_style_ranges(theme, unit)
	_style_containers(theme, unit)
	_style_hud_pieces(theme)

	return theme


func _box(fill: Color, unit: float, line: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill

	var radius := int(round(corner * unit))
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius

	var inset := int(round(padding * unit))
	box.content_margin_left = inset
	box.content_margin_right = inset
	box.content_margin_top = int(round(padding * 0.6 * unit))
	box.content_margin_bottom = int(round(padding * 0.6 * unit))

	if line.a > 0.0 and border > 0.0:
		var width := maxi(1, int(round(border * unit)))
		box.border_color = line
		box.set_border_width_all(width)

	return box


## The radius of buttons, fields and chips in pixels (before scale).
func chip_radius() -> float:
	return corner if radius_chip < 0.0 else radius_chip


func _pill_radius() -> float:
	return chip_radius() if radius_pill < 0.0 else radius_pill


## A panel: [method _box] with the chrome tokens applied (opacity, the bottom edge, the
## square top, the shadow). Unchanged from [method _box] while those tokens are at their
## defaults, which is what keeps [method dark], [method light] and [method space] as they were.
func _panel_box(fill: Color, unit: float) -> StyleBoxFlat:
	var box := _box(Color(fill, fill.a * panel_opacity), unit, outline)
	if corner_top >= 0.0:
		var top := int(round(corner_top * unit))
		box.corner_radius_top_left = top
		box.corner_radius_top_right = top
	if border_bottom > 0.0 and outline.a > 0.0:
		box.border_width_bottom = maxi(1, int(round(border_bottom * unit)))
	if shadow_size > 0 and shadow_color.a > 0.0:
		box.shadow_color = shadow_color
		box.shadow_size = int(round(float(shadow_size) * unit))
	return box


## A control (button, field) box with the chip radius.
func _chip_box(fill: Color, unit: float, line: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := _box(fill, unit, line)
	box.set_corner_radius_all(int(round(chip_radius() * unit)))
	if ghost_buttons:
		box.content_margin_left = int(round(10.0 * unit))
		box.content_margin_right = int(round(10.0 * unit))
		box.content_margin_top = int(round(3.0 * unit))
		box.content_margin_bottom = int(round(3.0 * unit))
	return box


func _style_panel(theme: Theme, unit: float) -> void:
	theme.set_stylebox("panel", "Panel", _panel_box(background, unit))
	theme.set_stylebox("panel", "PanelContainer", _panel_box(surface, unit))

	var transparent := StyleBoxEmpty.new()
	theme.set_stylebox("panel", "GSHudPanel", transparent)


func _style_button(theme: Theme, unit: float) -> void:
	if ghost_buttons:
		_build_ghost_button(theme, unit)
		return

	theme.set_stylebox("normal", "Button", _box(surface, unit, outline))
	theme.set_stylebox("hover", "Button", _box(surface_hover, unit, accent))
	theme.set_stylebox("pressed", "Button", _box(surface_pressed, unit, accent))
	theme.set_stylebox("focus", "Button", _box(Color.TRANSPARENT, unit, accent))

	var disabled := _box(surface, unit, outline)
	disabled.bg_color.a *= 0.5
	theme.set_stylebox("disabled", "Button", disabled)

	theme.set_color("font_color", "Button", text)
	theme.set_color("font_hover_color", "Button", text)
	theme.set_color("font_pressed_color", "Button", accent)
	theme.set_color("font_disabled_color", "Button", text_dim)
	theme.set_font_size("font_size", "Button", int(round(float(font_size) * unit)))

	for variation in ["CheckBox", "CheckButton", "OptionButton", "MenuButton"]:
		theme.set_color("font_color", variation, text)
		theme.set_font_size(
			"font_size", variation, int(round(float(font_size) * unit))
		)


## The console's buttons: nothing at rest, [member row_hover] under the mouse, an accent wash
## pressed, and a solid [code]GSPrimary[/code] variation for the one button that matters.
func _build_ghost_button(theme: Theme, unit: float) -> void:
	var rest := _chip_box(Color.TRANSPARENT, unit)
	rest.border_color = Color.TRANSPARENT
	rest.set_border_width_all(maxi(1, int(round(border * unit))))
	theme.set_stylebox("normal", "Button", rest)
	var hover := _chip_box(row_hover, unit)
	hover.border_color = Color.TRANSPARENT
	hover.set_border_width_all(maxi(1, int(round(border * unit))))
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", _chip_box(Color(accent, 0.2), unit, Color(accent, 0.45)))
	theme.set_stylebox("hover_pressed", "Button", _chip_box(Color(accent, 0.28), unit, Color(accent, 0.55)))
	theme.set_stylebox("focus", "Button", _chip_box(Color.TRANSPARENT, unit, Color(accent, 0.7)))
	var disabled := _chip_box(Color.TRANSPARENT, unit)
	disabled.border_color = Color.TRANSPARENT
	disabled.set_border_width_all(maxi(1, int(round(border * unit))))
	theme.set_stylebox("disabled", "Button", disabled)

	var dim := header_colour()
	theme.set_color("font_color", "Button", dim)
	theme.set_color("font_hover_color", "Button", text)
	theme.set_color("font_focus_color", "Button", text)
	theme.set_color("font_pressed_color", "Button", accent)
	theme.set_color("font_hover_pressed_color", "Button", accent.lightened(0.2))
	theme.set_color("font_disabled_color", "Button", text_faint)
	theme.set_font_size("font_size", "Button", int(round(float(font_size - 3) * unit)))

	for variation in ["CheckBox", "CheckButton", "OptionButton", "MenuButton"]:
		theme.set_color("font_color", variation, dim)
		theme.set_color("font_hover_color", variation, text)
		theme.set_color("font_pressed_color", variation, accent)
		theme.set_font_size("font_size", variation, int(round(float(font_size - 3) * unit)))

	theme.set_type_variation(&"GSPrimary", &"Button")
	var solid_radius := int(round(_pill_radius() * unit))
	var fills := {&"normal": accent, &"hover": accent.lightened(0.15), &"pressed": accent.darkened(0.15)}
	for state in fills:
		var box := _chip_box(Color(fills[state], 0.92 if state == &"normal" else 1.0), unit)
		box.set_corner_radius_all(solid_radius)
		theme.set_stylebox(state, "GSPrimary", box)
	theme.set_stylebox("hover_pressed", "GSPrimary", theme.get_stylebox("pressed", "GSPrimary"))
	for colour_name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(colour_name, "GSPrimary", text_on_accent)


func _style_label(theme: Theme, unit: float) -> void:
	theme.set_color("font_color", "Label", text)
	theme.set_font_size("font_size", "Label", int(round(float(font_size) * unit)))

	# Type variations, so a heading is `theme_type_variation = &"GSHeading"` rather
	# than a hand-set font size that stops scaling.
	theme.set_type_variation(&"GSHeading", &"Label")
	theme.set_color("font_color", "GSHeading", text)
	theme.set_font_size(
		"font_size", "GSHeading", int(round(float(heading_size) * unit))
	)

	theme.set_type_variation(&"GSDim", &"Label")
	theme.set_color("font_color", "GSDim", header_colour())
	theme.set_font_size("font_size", "GSDim", int(round(float(font_size) * unit)))

	theme.set_type_variation(&"GSDanger", &"Label")
	theme.set_color("font_color", "GSDanger", danger)

	theme.set_type_variation(&"GSFaint", &"Label")
	theme.set_color("font_color", "GSFaint", text_faint)

	theme.set_type_variation(&"GSGood", &"Label")
	theme.set_color("font_color", "GSGood", good)

	theme.set_color("default_color", "RichTextLabel", text)
	theme.set_font_size(
		"normal_font_size", "RichTextLabel", int(round(float(font_size) * unit))
	)


func _style_line_edit(theme: Theme, unit: float) -> void:
	var fill := field_fill if field_fill.a > 0.0 else surface_pressed
	var frame := field_outline if field_outline.a > 0.0 else outline
	var ring := Color(accent, 0.7) if ghost_buttons else accent
	var normal := _chip_box(fill, unit, frame)
	var focus := _chip_box(fill, unit, ring)
	normal.set_corner_radius_all(int(round(chip_radius() * unit)))
	if ghost_buttons:
		normal.content_margin_top = int(round(3.0 * unit))
		normal.content_margin_bottom = int(round(3.0 * unit))
	theme.set_stylebox("normal", "LineEdit", normal)
	theme.set_stylebox("focus", "LineEdit", focus)
	theme.set_color("selection_color", "LineEdit", Color(accent, 0.35))
	theme.set_color("font_color", "LineEdit", text)
	theme.set_color("font_placeholder_color", "LineEdit", text_faint if ghost_buttons else text_dim)
	theme.set_color("caret_color", "LineEdit", accent)
	theme.set_font_size("font_size", "LineEdit", int(round(float(font_size) * unit)))


func _style_ranges(theme: Theme, unit: float) -> void:
	var track := _chip_box(field_fill if field_fill.a > 0.0 else surface_pressed, unit, field_outline if field_outline.a > 0.0 else outline)
	track.content_margin_top = 0
	track.content_margin_bottom = 0

	var fill := _chip_box(accent, unit)
	fill.content_margin_top = 0
	fill.content_margin_bottom = 0

	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)

	theme.set_stylebox("background", "ProgressBar", track)
	theme.set_stylebox("fill", "ProgressBar", fill)
	theme.set_color("font_color", "ProgressBar", text)


func _style_containers(theme: Theme, unit: float) -> void:
	var gap := int(round(padding * 0.75 * unit))
	theme.set_constant("separation", "VBoxContainer", gap)
	theme.set_constant("separation", "HBoxContainer", gap)
	theme.set_constant("h_separation", "GridContainer", gap)
	theme.set_constant("v_separation", "GridContainer", gap)
	theme.set_constant("margin_left", "MarginContainer", gap)
	theme.set_constant("margin_right", "MarginContainer", gap)
	theme.set_constant("margin_top", "MarginContainer", gap)
	theme.set_constant("margin_bottom", "MarginContainer", gap)


## The glance pieces' colours ([GSHudPiece]) from the palette. The plate is the
## background made see-through, because a HUD plate that hid the floor would be a panel;
## `ink` (the outline under every number) is the background too, so a light palette draws
## dark numbers ringed in light rather than in black. A dark palette gets dark key caps
## edged in its text and score plates tinted, not painted, with a side's colour; a light
## one keeps light caps and painted plates. Not [method GSHudPiece.theme_from], which also
## outlines every Label: right over a game, wrong in a menu built from this theme.
func _style_hud_pieces(theme: Theme) -> void:
	var t := GSHudPiece.THEME_TYPE
	var dark := background.get_luminance() < 0.5
	theme.set_color(&"plate", t, Color(background.darkened(0.3) if dark else background, 0.74 if dark else 0.62))
	theme.set_color(&"plate_edge", t, Color(outline, 0.35))
	theme.set_color(&"text", t, text)
	theme.set_color(&"dim", t, text_dim)
	theme.set_color(&"low", t, danger)
	theme.set_color(&"good", t, good)
	theme.set_color(&"highlight", t, highlight)
	theme.set_color(&"ink", t, Color(background.darkened(0.6) if dark else background, 0.88))
	theme.set_color(&"keycap", t, Color(surface.lightened(0.06), 0.96) if dark else Color(text, 0.95))
	theme.set_color(&"keycap_text", t, text if dark else surface)
	theme.set_color(&"keycap_edge", t, Color(text, 0.3) if dark else Color(0, 0, 0, 0))
	theme.set_constant(&"team_fill", t, 38 if dark else 100)
	theme.set_color(&"accent", t, accent)
	theme.set_color(&"faint", t, text_faint)
	theme.set_color(&"track", t, hud_track if hud_track.a > 0.0 else Color(0, 0, 0, 0.45 if dark else 0.18))
	theme.set_color(&"shade", t, hud_shade if hud_shade.a > 0.0 else Color(background.darkened(0.6) if dark else background, 0.45))
	theme.set_color(&"field", t, field_fill if field_fill.a > 0.0 else Color(surface_pressed, 0.6))
	theme.set_constant(&"plate_radius", t, hud_plate_radius)
	theme.set_constant(&"plate_border", t, maxi(0, int(round(border))))
	var face: Font = font if font != null else (table_font() if hud_mono else null)
	if face != null:
		theme.set_font(&"font", t, face)


func describe() -> Dictionary:
	return {
		"font_size": font_size,
		"heading_size": heading_size,
		"corner": corner,
		"custom_font": font != null,
		"ghost_buttons": ghost_buttons,
		"title_bar": title_bar,
		"panel_opacity": panel_opacity,
		"hud_plate_radius": hud_plate_radius,
		"hud_mono": hud_mono,
	}
