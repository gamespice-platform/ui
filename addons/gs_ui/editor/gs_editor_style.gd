## The Console look for editor screens (workbench, map editor): plates, header bands, rows and chips,
## every colour read from a [GSUiTheme].
class_name GSEditorStyle
extends RefCounted


## A floating plate: the look's surface at its panel opacity, hairline edge and shadow.
static func plate(look: GSUiTheme, pad: float = 12.0) -> StyleBoxFlat:
	var box := box_of(Color(look.surface, look.panel_opacity), look.corner, pad)
	box.set_border_width_all(int(look.border))
	box.border_color = look.outline
	box.shadow_color = look.shadow_color
	box.shadow_size = int(look.shadow_size)
	return box


## The title band over a plate: a hover wash with an accent rule under it.
static func header(look: GSUiTheme, pad: float = 10.0) -> StyleBoxFlat:
	var box := box_of(look.surface_hover, look.radius_chip, pad)
	box.border_width_bottom = int(look.border_bottom)
	box.border_color = look.accent
	return box


## One list row; [param hovered] is the look's row wash.
static func row(look: GSUiTheme, hovered: bool = false) -> StyleBoxFlat:
	return box_of(look.row_hover if hovered else Color(look.surface_hover, look.surface_hover.a * 0.5), look.radius_chip, 6.0)


## A tinted chip for [param colour] (a state or a tag).
static func chip(look: GSUiTheme, colour: Color) -> StyleBoxFlat:
	var box := box_of(Color(colour, look.chip_alpha), look.radius_chip, 6.0)
	box.content_margin_top = 1.0
	box.content_margin_bottom = 1.0
	return box


static func box_of(fill: Color, radius: float, pad: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(int(radius))
	box.set_content_margin_all(pad)
	return box


static func text(value: String, colour: Color, size: int = 0, face: Font = null) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", colour)
	if size > 0:
		label.add_theme_font_size_override("font_size", size)
	if face != null:
		label.add_theme_font_override("font", face)
	return label


static func tag(look: GSUiTheme, value: String, colour: Color) -> Label:
	var label := text(value, colour, look.font_size - 3, look.table_font())
	label.add_theme_stylebox_override("normal", chip(look, colour))
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


static func button(look: GSUiTheme, value: String, colour: Color = Color.TRANSPARENT) -> Button:
	var b := Button.new()
	b.text = value
	if colour.a > 0.0:
		b.add_theme_color_override("font_color", colour)
		b.add_theme_color_override("font_hover_color", colour)
	b.add_theme_font_size_override("font_size", look.font_size - 1)
	return b
