@tool
class_name GSTagName
extends MeshInstance3D

## One line of text as a flat mesh, centred on the node, for a shader of the caller's: a [Label3D] draws with a material of its own, which can
## neither take another depth nor stop growing on screen. The glyphs come out of the font's atlas (the shader's `atlas`); one surface for each
## atlas page used. Built again only when [member text] changes; colour and opacity are shader parameters. [GSHealthTag] writes its name with it.

## The line drawn.
var text: String = "":
	set(value):
		if value != text:
			text = value
			_build()
## How wide the line is, metres.
var width: float = 0.0
## A material for each surface. [method set_param] writes them all, and a surface added later starts with the same values.
var materials: Array[ShaderMaterial] = []
var _shader: Shader = null
var _font: Font = null
var _font_size: int = 64
var _pixel: float = 0.0036
var _priority: int = 0
var _ink: Color = Color.WHITE


func _init(shader: Shader = null, font: Font = null, font_size: int = 64, pixel_size: float = 0.0036) -> void:
	_shader = shader
	_font = font
	_font_size = font_size
	_pixel = pixel_size
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = ArrayMesh.new()
	materials.append(_material_new())


## The render priority of every surface.
func set_priority(priority: int) -> void:
	_priority = priority
	for material: ShaderMaterial in materials:
		material.render_priority = priority


## Writes a shader parameter of every surface.
func set_param(param: StringName, value: Variant) -> void:
	for material: ShaderMaterial in materials:
		material.set_shader_parameter(param, value)


## Colours the glyphs; writes only a change.
func set_ink(ink: Color) -> void:
	if ink != _ink:
		_ink = ink
		set_param(&"ink", ink)


# hot-script: once a tag, and again for a name that needs a second atlas page.
func _material_new() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new() if materials.is_empty() else materials[0].duplicate()  # perf-lint: allow alloc once a surface
	material.shader = _shader
	material.render_priority = _priority
	return material


# hot-script: once for each name a tag is given.
func _build() -> void:
	var drawn: ArrayMesh = mesh
	drawn.clear_surfaces()
	width = 0.0
	if text.is_empty() or _font == null:
		return
	var line := TextLine.new()  # perf-lint: allow alloc once a changed name
	line.add_string(text, _font, _font_size)
	width = line.get_size().x * _pixel
	var pages: Dictionary[RID, SurfaceTool] = {}  # perf-lint: allow alloc once a changed name
	var server := TextServerManager.get_primary_interface()
	var size := Vector2i(_font_size, 0)
	var pen := Vector2(-line.get_size().x * 0.5, (line.get_line_descent() - line.get_line_ascent()) * 0.5)
	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		var font: RID = glyph["font_rid"]
		var index: int = glyph["index"]
		var step: float = glyph["advance"]
		var shift: Vector2 = glyph["offset"]
		if font.is_valid() and index != 0:
			var box := server.font_get_glyph_size(font, size, index)
			var page := server.font_get_glyph_texture_rid(font, size, index)
			var sheet := server.font_get_glyph_texture_size(font, size, index)
			if page.is_valid() and box.x > 0.0 and box.y > 0.0 and sheet.x > 0.0 and sheet.y > 0.0:
				if not pages.has(page):
					pages[page] = SurfaceTool.new()  # perf-lint: allow alloc once a changed name
					pages[page].begin(Mesh.PRIMITIVE_TRIANGLES)
				var hang := server.font_get_glyph_offset(font, size, index) + shift
				var uv := server.font_get_glyph_uv_rect(font, size, index)
				for turn: int in int(glyph["repeat"]):
					var corner := Vector2(pen.x + step * turn + hang.x, pen.y - hang.y) * _pixel
					_quad(pages[page], Rect2(corner, box * _pixel), Rect2(uv.position / sheet, uv.size / sheet))
		pen.x += step * int(glyph["repeat"])
	for page: RID in pages:
		var surface := drawn.get_surface_count()
		if surface >= materials.size():
			materials.append(_material_new())
		pages[page].commit(drawn)
		materials[surface].set_shader_parameter(&"atlas", page)
		drawn.surface_set_material(surface, materials[surface])


## One glyph: [param at] has its top left corner and its size, y down from there; [param uv] its place in the atlas.
# hot-script: a glyph of a changed name.
func _quad(into: SurfaceTool, at: Rect2, uv: Rect2) -> void:
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:  # perf-lint: allow alloc once a changed name
		into.set_uv(uv.position + uv.size * corner)
		into.add_vertex(Vector3(at.position.x + at.size.x * corner.x, at.position.y - at.size.y * corner.y, 0.0))
