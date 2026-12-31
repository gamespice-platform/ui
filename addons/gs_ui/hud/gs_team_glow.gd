@tool
class_name GSTeamGlow
extends RefCounted

## A soft glow round a team-mate's figure, drawn through walls when asked. [method apply] dresses every mesh under a node
## with a material overlay and [method clear] takes it off; nothing runs per frame after that. Client side, drawing only.
##
## Three passes per mesh. The first writes the figure's silhouette into the stencil buffer and draws nothing; the next two
## draw the figure grown by a few screen pixels (a bright rim) and by more (a faint halo). Each marks the stencil as it
## draws, so a pixel is blended once: no inner lines and no blotches where limbs overlap. The order is render priority's,
## below the name tags, which stay on top.
## Works in all renderers (stencil, Godot 4.5).

## The rim and the halo: width in pixels of a 1080-pixel-high view, its cap in metres (a distant figure is not swallowed)
## and strength.
const WIDTH_PX := 3.5
const WIDTH_MAX_M := 0.05
const STRENGTH := 0.9
const HALO_PX := 10.0
const HALO_MAX_M := 0.14
const HALO_STRENGTH := 0.28
const _MARK := &"gs_team_glow"
const _CACHE := &"gs_team_glow_materials"

const MASK_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled, fog_disabled%s;
stencil_mode write, compare_always, 1;
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
"""

const GLOW_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, shadows_disabled, fog_disabled%s;
stencil_mode read, write, compare_not_equal, 1;
uniform vec4 colour : source_color = vec4(0.2, 0.66, 1.0, 1.0);
uniform float width_px = 4.5;
uniform float width_max = 0.07;
uniform float strength = 0.85;
void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 n = MODELVIEW_NORMAL_MATRIX * NORMAL;
	// The normal's direction on screen, in pixels.
	vec2 along = vec2(n.x * PROJECTION_MATRIX[0][0], n.y * PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE;
	float len = length(along);
	if (len > 0.0001) {
		float px = width_px * VIEWPORT_SIZE.y / 1080.0;
		// Metres one pixel covers at this depth; the outline never grows past width_max in the world.
		float metres = 2.0 * clip.w / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		px = min(px, width_max / max(metres, 0.000001));
		clip.xy += along / len * px * 2.0 / VIEWPORT_SIZE * clip.w;
	}
	POSITION = clip;
}
void fragment() {
	float facing = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = colour.rgb;
	ALPHA = colour.a * strength * mix(0.35, 1.0, smoothstep(0.0, 0.55, facing));
}
"""


## The overlay for [param colour]: one per colour and depth rule, kept on the root window (a static var would still hold
## them at exit and the suites' leak check would count them).
static func material(colour: Color, through_walls: bool) -> ShaderMaterial:
	if ClassDB.class_exists(&"GSSimFcGlow"):
		return GSSimFcGlow.glow_material(colour, through_walls)
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	if not root.has_meta(_CACHE):
		root.set_meta(_CACHE, {})
	var cache: Dictionary = root.get_meta(_CACHE)
	var key := "%s %s" % [colour.to_html(), through_walls]
	if not cache.has(key):
		var depth := ", depth_test_disabled" if through_walls else ""
		var mask_shader := Shader.new()
		mask_shader.code = MASK_CODE % depth
		var glow_shader := Shader.new()
		glow_shader.code = GLOW_CODE % depth
		var rim := _shell(glow_shader, colour, WIDTH_PX, WIDTH_MAX_M, STRENGTH, 0)
		rim.next_pass = _shell(glow_shader, colour, HALO_PX, HALO_MAX_M, HALO_STRENGTH, 1)
		var mask := ShaderMaterial.new()
		mask.shader = mask_shader
		mask.render_priority = -1
		mask.next_pass = rim
		mask.set_meta(_MARK, true)
		cache[key] = mask
	return cache[key]


static func _shell(shader: Shader, colour: Color, width_px: float, width_max: float, strength: float, priority: int) -> ShaderMaterial:
	var shell := ShaderMaterial.new()
	shell.shader = shader
	shell.render_priority = priority
	shell.set_shader_parameter("colour", colour)
	shell.set_shader_parameter("width_px", width_px)
	shell.set_shader_parameter("width_max", width_max)
	shell.set_shader_parameter("strength", strength)
	return shell


## Outlines every mesh at and under [param root] in [param colour], through walls when [param through_walls] (those
## meshes then also ignore occlusion culling). Subtrees in [param skip] (a held weapon), shadow-only meshes and meshes that
## already wear another overlay are left alone. Call again after the figure is rebuilt.
static func apply(root: Node, colour: Color, through_walls: bool, skip: Array[Node] = []) -> void:
	if ClassDB.class_exists(&"GSSimFcGlow"):
		GSSimFcGlow.apply_overlay(root, colour, through_walls, skip)
		return
	if root == null:
		return
	var overlay := material(colour, through_walls)
	for mesh in _meshes(root, skip):
		if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if mesh.material_overlay != null and not mesh.material_overlay.has_meta(_MARK):
			continue
		mesh.material_overlay = overlay
		mesh.ignore_occlusion_culling = through_walls


## Takes the outline off every mesh at and under [param root].
static func clear(root: Node) -> void:
	if ClassDB.class_exists(&"GSSimFcGlow"):
		GSSimFcGlow.clear_overlay(root)
		return
	if root == null:
		return
	for mesh in _meshes(root, []):
		if mesh.material_overlay != null and mesh.material_overlay.has_meta(_MARK):
			mesh.material_overlay = null
			mesh.ignore_occlusion_culling = false


static func _meshes(root: Node, skip: Array[Node]) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var open: Array[Node] = [root]
	while not open.is_empty():
		var node: Node = open.pop_back()
		if skip.has(node):
			continue
		if node is MeshInstance3D:
			out.append(node as MeshInstance3D)
		open.append_array(node.get_children())
	return out
