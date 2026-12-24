@tool
class_name GSHealthTag
extends Node3D

## The tag over another player's head: their name on a plate and an easing health bar under it. Friend and enemy differ by shape as well as colour.
## The plate and name draw through walls ([member friend_through_walls] off stops a team-mate's) but never over what is held in front of the eye. The bar is tested where it hangs.
## A tag stops growing at [member screen_max] of the screen; [GSTagDeclutter] keeps tags off each other. Drawing only: [method face] turns the node to the main camera, [method update] says what to show.

const BAR_SIZE := Vector2(1.0, 0.115)
const FILL_FULL := Color(0.30, 0.88, 0.50)
const FILL_MID := Color(1.0, 0.78, 0.22)
const FILL_LOW := Color(1.0, 0.27, 0.27)
## The plate colours when [method update] is given no tone: an enemy's fill ([member enemy_plate]'s default), a team-mate's border.
const ENEMY_PLATE := Color(0.92, 0.02, 0.02)
const FRIEND_EDGE := Color(0.20, 0.66, 1.0)
const FRIEND_PLATE := Color(0.02, 0.07, 0.14, 0.86)
## The name's size in font units and metres per unit, and the plate round it (metres).
const FONT_SIZE := 64
const PIXEL_SIZE := 0.0036
const PLATE_HEIGHT := 0.28
const PLATE_PAD := 0.08
## The pointer under an enemy's plate, metres; drawn only when no bar is under the plate.
const POINTER := 0.09
## A longer name is cut to this many characters, the last an ellipsis: the plate is as wide as the name.
const NAME_MAX := 24
## A name on an enemy plate brighter than this (orange) is written dark, white on it is hard to read.
const DARK_INK_ABOVE := 0.45
const DARK_INK := Color(0.07, 0.03, 0.0)
## How far the name is pulled toward the camera when tags are sorted, so it draws over its own plate and under a nearer tag's.
const NAME_SORT := 0.06
## The depth, metres, the plate and name are tested at: past the hands and the gun of a first-person view, short of nearly every wall.
const NEAR_AT := 1.0
## [member screen_max]'s default: 38 pixels of plate on a 1080-line screen.
const SCREEN_MAX := 0.035
## How long a tag takes to fade out of another's way, and back, seconds.
const CLUTTER_SEC := 0.15

## Faces whichever camera draws it (a second viewport, a spectator), keeping the node's place and scale: face() turns only to one camera.
## Every part shrinks toward the tag's own origin, by the same amount, once the plate would be taller than `screen_max` of the screen; worked
## out here because only the GPU knows the zoom of the camera drawing it. `near_at` above 0 replaces the depth the part is tested at.
const FACING_CODE := """
uniform float screen_max = 0.035;
uniform float lift = 0.0;
uniform float part_scale = 1.0;
uniform float near_at = 0.0;
uniform float clutter = 1.0;
void vertex() {
	float wide = length(MODEL_MATRIX[0].xyz);
	float high = length(MODEL_MATRIX[1].xyz);
	float tag = high / max(part_scale, 0.0001);
	vec3 raised = MODEL_MATRIX[1].xyz / max(high, 0.0001) * lift * tag;
	vec4 origin = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz - raised, 1.0);
	bool flat_view = PROJECTION_MATRIX[3][3] > 0.5;
	float reach = flat_view ? 1.0 : max(-origin.z, 0.01);
	float k = screen_max > 0.0 ? min(1.0, screen_max * 2.0 * reach / max(abs(PROJECTION_MATRIX[1][1]) * 0.28 * tag, 0.0001)) : 1.0;
	vec3 at = origin.xyz + mat3(VIEW_MATRIX) * raised * k + vec3(VERTEX.x * wide, VERTEX.y * high, 0.0) * k;
	VERTEX = at;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
	if (near_at > 0.0) {
		vec4 held = PROJECTION_MATRIX * vec4(0.0, 0.0, -clamp(-at.z, 0.01, near_at), 1.0);
		POSITION.z = held.z / held.w * POSITION.w;
	}
}
float box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - (half_size - vec2(r));
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
"""

const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
""" + FACING_CODE + """
uniform float fraction = 1.0;
uniform float trail = 1.0;
uniform vec4 fill_colour : source_color = vec4(0.3, 0.88, 0.5, 1.0);
uniform vec4 accent : source_color = vec4(1.0);
uniform vec2 size = vec2(1.0, 0.115);
uniform float edge = 0.018;
uniform float opacity = 1.0;
uniform float modern = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * size;
	float px = max(fwidth(p.x), 0.0005);
	float r = size.y * 0.22;
	float outer = box(p, size * 0.5, r);
	float inner = box(p, size * 0.5 - vec2(edge), max(r - edge, 0.0));
	float body = 1.0 - smoothstep(-px, px, outer);
	float well = 1.0 - smoothstep(-px, px, inner);
	float width = size.x - 2.0 * edge;
	float u = (p.x + width * 0.5) / width;
	float v = clamp((p.y + size.y * 0.5 - edge) / max(size.y - 2.0 * edge, 0.001), 0.0, 1.0);
	float fill_on = 1.0 - smoothstep(fraction - px, fraction + px, u);
	float trail_on = 1.0 - smoothstep(trail - px, trail + px, u);
	vec3 back = vec3(0.01, 0.012, 0.018);
	// The track keeps a dim cast of the fill, so an empty bar still says whose it is.
	vec3 track = mix(vec3(0.008, 0.009, 0.013), fill_colour.rgb, 0.035);
	vec3 col = mix(back, track, well);
	col = mix(col, vec3(1.0), trail_on * (1.0 - fill_on) * well);
	// Flat and bright, a lit top edge and a shaded foot; a classic bar adds a gloss and an accent rim.
	vec3 lit = fill_colour.rgb * mix(1.0, 0.72, smoothstep(0.55, 1.0, v));
	lit = mix(lit, vec3(1.0), (1.0 - smoothstep(0.08, 0.3, v)) * mix(0.45, 0.28, modern));
	col = mix(col, lit, fill_on * well);
	float k = u * 4.0;
	float to_tick = min(fract(k), 1.0 - fract(k)) * width * 0.25;
	float ticks = (1.0 - smoothstep(0.004, 0.004 + px, to_tick)) * step(0.1, u) * step(u, 0.9) * well;
	col = mix(col, back, ticks * 0.8);
	col = mix(col, accent.rgb, (1.0 - well) * 0.35 * (1.0 - modern));
	ALBEDO = col;
	ALPHA = body * mix(0.92, 1.0, well * max(fill_on, trail_on)) * opacity * clutter;
}
"""

## The plate behind the name, and under an enemy's the pointer down at its head.
const PLATE_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
""" + FACING_CODE + """
uniform vec4 plate_colour : source_color = vec4(0.92, 0.02, 0.02, 1.0);
uniform vec4 border_colour : source_color = vec4(0.1, 0.0, 0.0, 1.0);
uniform vec2 size = vec2(0.6, 0.25);
uniform float pointer = 0.0;
uniform float opacity = 1.0;
void fragment() {
	vec2 quad = vec2(size.x, size.y + pointer);
	vec2 p = (UV - 0.5) * quad;
	p.y += pointer * 0.5;
	float px = max(fwidth(p.x), 0.0005);
	float d = box(p, size * 0.5, 0.045);
	float t = (p.y - size.y * 0.5) / max(pointer, 0.0001);
	float tip = (pointer > 0.0 && t >= 0.0) ? 1.0 - smoothstep(-px, px, abs(p.x) - (1.0 - t) * pointer) : 0.0;
	float body = 1.0 - smoothstep(-px, px, d);
	float rim = smoothstep(-px, px, d + 0.022);
	vec4 col = mix(plate_colour, border_colour, rim * body);
	col = mix(col, vec4(plate_colour.rgb, 1.0), tip * (1.0 - body));
	ALBEDO = col.rgb;
	ALPHA = col.a * max(body, tip) * opacity * clutter;
}
"""

## The name's glyphs, out of the font's own atlas ([GSTagName]).
const NAME_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
""" + FACING_CODE + """
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 ink : source_color = vec4(1.0);
uniform float opacity = 1.0;
void fragment() {
	vec4 glyph = texture(atlas, UV);
	ALBEDO = glyph.rgb * ink.rgb;
	ALPHA = glyph.a * ink.a * opacity * clutter;
}
"""

## The shader and the mesh are the same for every tag: kept in the root window's metadata, not a static var
## (a static would still hold them at exit and the suites' leak check would count them).
static func _shared() -> Dictionary:
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	if not root.has_meta(&"gs_health_tag_assets_4"):
		var shader := Shader.new()
		shader.code = SHADER_CODE
		var quad := QuadMesh.new()
		quad.size = BAR_SIZE
		var plate_shader := Shader.new()
		plate_shader.code = PLATE_CODE
		var name_shader := Shader.new()
		name_shader.code = NAME_CODE
		var plate := QuadMesh.new()
		plate.size = Vector2.ONE
		var bold := FontVariation.new()
		bold.base_font = ThemeDB.fallback_font
		bold.variation_embolden = 0.7
		root.set_meta(&"gs_health_tag_assets_4", {"shader": shader, "mesh": quad, "plate_shader": plate_shader, "name_shader": name_shader, "plate_mesh": plate, "font": bold})
	return root.get_meta(&"gs_health_tag_assets_4")

var _bar: MeshInstance3D = null
var _material: ShaderMaterial = null
var _label: GSTagName = null
var _plate: MeshInstance3D = null
var _plate_material: ShaderMaterial = null
## What the plate was last built from; it is measured and written only when one of these changes.
var _plate_name: String = ""
var _plate_friend: bool = false
var _plate_colour: Color = Color(0, 0, 0, 0)
var _plate_bar: bool = false
var _plate_built: bool = false
## The name last handed to [method update], and as drawn (cut to [constant NAME_MAX]).
var _name_in: String = ""
var _name_shown: String = ""
## Whether another tag is in front of this one's place on the screen, as [method declutter] was last told.
var cluttered: bool = false
var _clutter_tween: Tween = null
## The [member screen_max] this tag's materials hold.
var _screen_max: float = SCREEN_MAX
## An enemy's plate colour when [method update] is given no tone.
var enemy_plate: Color = ENEMY_PLATE
## What the bar draws now: eased toward the health, with the trail lagging behind it.
var shown_fraction: float = 1.0
## Whether a team-mate's plate and name draw through walls. Read by [method update]; an enemy's always do.
var friend_through_walls: bool = true
## Whether the plate and name are depth-tested now.
var _walled: bool = false
var trail_fraction: float = 1.0
var _target: float = 1.0
## The size and look the bar was last [method configure]d to; [method configure] writes nothing when they are unchanged.
var _bar_size := BAR_SIZE
var _modern: bool = false
var _label_gap: float = BAR_SIZE.y * 0.5 + 0.175
## The tallest a name plate may be drawn, as a part of the screen's height, however close its player or strong the zoom; 0 is no limit.
## A tag takes a new value on its next [method sync_screen_max], which [GSTagDeclutter] calls.
static var screen_max: float = SCREEN_MAX


func _init() -> void:
	name = "HealthTag"
	var shared := _shared()
	_material = ShaderMaterial.new()
	_material.shader = shared["shader"]
	_material.render_priority = 2
	_bar = MeshInstance3D.new()
	_bar.name = "Bar"
	_bar.mesh = shared["mesh"]
	_bar.material_override = _material
	_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bar)

	_plate_material = ShaderMaterial.new()
	_plate_material.shader = shared["plate_shader"]
	_plate_material.render_priority = 2
	_plate = MeshInstance3D.new()
	_plate.name = "Plate"
	_plate.mesh = shared["plate_mesh"]
	_plate.material_override = _plate_material
	_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tags sort one against another by depth alone (all three parts share a render priority), by their origins:
	# a wide plate's box would sort by its nearest corner.
	_plate.sorting_use_aabb_center = false
	_bar.sorting_use_aabb_center = false
	_plate.visible = false
	add_child(_plate)

	_label = GSTagName.new(shared["name_shader"], shared["font"], FONT_SIZE, PIXEL_SIZE)
	_label.name = "Name"
	# All three parts share a render priority; the name draws over its own plate through [constant NAME_SORT].
	_label.set_priority(2)
	_label.sorting_use_aabb_center = false
	_label.sorting_offset = NAME_SORT
	_label.position = Vector3(0.0, _label_gap, 0.0)
	add_child(_label)
	_label.set_param(&"lift", _label_gap)
	_label.set_param(&"near_at", NEAR_AT)
	_plate_material.set_shader_parameter("near_at", NEAR_AT)
	# Written once, so the fades have a value to start from.
	_material.set_shader_parameter("clutter", 1.0)
	_plate_material.set_shader_parameter("clutter", 1.0)
	_label.set_param(&"clutter", 1.0)
	# The shader draws a held-back part nearer the tag's origin than its box is.
	_bar.extra_cull_margin = 0.5
	_plate.extra_cull_margin = 0.5
	_label.extra_cull_margin = 0.5
	sync_screen_max()


## Sizes the bar to [param width] by [param height] metres (the defaults are [constant BAR_SIZE]) and picks the look:
## [param modern] is a flat fill in a plain outline, a classic adds a gloss and an accent rim. Cheap to call every frame: it
## writes only when something changed. The corners stay round at any size (the shader works in metres).
func configure(width: float, height: float, modern: bool) -> void:
	var size := Vector2(maxf(width, 0.01), maxf(height, 0.005))
	if size == _bar_size and modern == _modern:
		return
	_bar_size = size
	_modern = modern
	_bar.scale = Vector3(size.x / BAR_SIZE.x, size.y / BAR_SIZE.y, 1.0)
	_material.set_shader_parameter("part_scale", _bar.scale.y)
	_material.set_shader_parameter("size", size)
	_material.set_shader_parameter("edge", size.y * (0.15 if modern else 0.18))
	_material.set_shader_parameter("modern", 1.0 if modern else 0.0)
	_label_gap = size.y * 0.5 + (0.16 if modern else 0.175)


## Colour of a fill at [param fraction]: green, through amber, to red.
static func fill_for(fraction: float) -> Color:
	var f := clampf(fraction, 0.0, 1.0)
	return FILL_MID.lerp(FILL_FULL, smoothf((f - 0.35) / 0.35)) if f > 0.35 else FILL_LOW.lerp(FILL_MID, smoothf(f / 0.35))


static func smoothf(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Draws what is asked: the bar at [param fraction] when [param bar], the [param player_name] when
## [param named] (on a team-mate's plate when [param friend], else an enemy's). Hidden when it has neither. A [param tone] with
## alpha above 0 replaces the health-graded fill and colours the plate (an enemy's fill, a team-mate's border); [param tag_scale] sizes the whole tag; [param opacity] (0 to 1) fades the bar and the name.
func update(fraction: float, bar: bool, named: bool, player_name: String, friend: bool, delta: float, tone: Color = Color(0, 0, 0, 0), tag_scale: float = 1.0, opacity: float = 1.0) -> void:
	named = named and not player_name.is_empty()
	visible = bar or named
	_bar.visible = bar
	_label.visible = named
	scale = Vector3.ONE * tag_scale
	var label_y := _label_gap if bar else 0.0
	if _label.position.y != label_y:
		_label.position.y = label_y
		_label.set_param(&"lift", label_y)
	_target = clampf(fraction, 0.0, 1.0)
	# The bar eases to its mark and the trail waits a beat, then drains; a heal lifts both at once.
	var ease_k := 1.0 - exp(-14.0 * delta)
	shown_fraction = _target if absf(shown_fraction - _target) < 0.002 else lerpf(shown_fraction, _target, ease_k)
	if trail_fraction < shown_fraction:
		trail_fraction = shown_fraction
	else:
		trail_fraction = maxf(shown_fraction, trail_fraction - 0.45 * delta)
	var accent := Color(0.55, 0.9, 1.0) if friend else Color(1.0, 0.55, 0.5)
	_material.set_shader_parameter("fraction", shown_fraction)
	_material.set_shader_parameter("trail", trail_fraction)
	_material.set_shader_parameter("fill_colour", fill_for(shown_fraction) if tone.a == 0.0 else tone)
	_material.set_shader_parameter("accent", accent)
	_material.set_shader_parameter("opacity", opacity)
	if named:
		if player_name != _name_in:
			_name_in = player_name
			_name_shown = player_name if player_name.length() <= NAME_MAX else player_name.left(NAME_MAX - 1) + "…"  # perf-lint: allow string_build once per changed name, and only for one over NAME_MAX
		_label.text = _name_shown
		var colour := tone if tone.a > 0.0 else (FRIEND_EDGE if friend else enemy_plate)
		var ink := Color(0.86, 0.95, 1.0) if friend else (DARK_INK if colour.get_luminance() > DARK_INK_ABOVE else Color.WHITE)
		_label.set_ink(ink)
		_label.set_param(&"opacity", opacity)
		_wall(friend and not friend_through_walls)
		_dress_plate(_name_shown, friend, colour, bar)
		_plate_material.set_shader_parameter("opacity", opacity)
	_plate.visible = named


## Depth-tests the plate and name where they hang when [param walled], so a wall hides them.
func _wall(walled: bool) -> void:
	if walled == _walled:
		return
	_walled = walled
	var near_at := 0.0 if walled else NEAR_AT
	_plate_material.set_shader_parameter("near_at", near_at)
	_label.set_param(&"near_at", near_at)


## Sizes and colours the plate behind [param player_name].
func _dress_plate(player_name: String, friend: bool, colour: Color, bar: bool) -> void:
	var pointer := 0.0 if friend or bar else POINTER
	# The pointer hangs under the plate, so the quad's middle is half of it lower.
	var middle := _label.position.y - pointer * 0.5
	if middle != _plate.position.y:
		_plate.position.y = middle
		_plate_material.set_shader_parameter("lift", middle)
	if _plate_built and player_name == _plate_name and friend == _plate_friend and colour == _plate_colour and bar == _plate_bar:
		return
	_plate_built = true
	_plate_name = player_name
	_plate_friend = friend
	_plate_colour = colour
	_plate_bar = bar
	var size := Vector2(maxf(_label.width + PLATE_PAD * 2.0, PLATE_HEIGHT), PLATE_HEIGHT)
	_plate.scale = Vector3(size.x, size.y + pointer, 1.0)
	_plate_material.set_shader_parameter("part_scale", size.y + pointer)
	_plate_material.set_shader_parameter("size", size)
	_plate_material.set_shader_parameter("pointer", pointer)
	_plate_material.set_shader_parameter("plate_colour", FRIEND_PLATE if friend else colour)
	_plate_material.set_shader_parameter("border_colour", colour if friend else colour.darkened(0.72))


## Fades the bar and the name to [param opacity] (0 to 1) as [method update] would, and changes nothing else.
func fade(opacity: float) -> void:
	_material.set_shader_parameter("opacity", opacity)
	_plate_material.set_shader_parameter("opacity", opacity)
	_label.set_param(&"opacity", opacity)


## Fades the tag out of the way ([param hide]) or back, on top of the opacity [method update] and [method fade] give it. [GSTagDeclutter] calls it.
# hot-script: writes only when a tag starts or stops overlapping another; the engine runs the fade.
func declutter(hide: bool) -> void:
	if hide == cluttered:
		return
	cluttered = hide
	var goal := 0.0 if hide else 1.0
	if _clutter_tween != null:
		_clutter_tween.kill()
		_clutter_tween = null
	if not is_inside_tree():
		_material.set_shader_parameter("clutter", goal)
		_plate_material.set_shader_parameter("clutter", goal)
		_label.set_param(&"clutter", goal)
		return
	_clutter_tween = create_tween().set_parallel()
	_ease_clutter(_material, goal)
	_ease_clutter(_plate_material, goal)
	for material: ShaderMaterial in _label.materials:
		_ease_clutter(material, goal)


# hot-script: three tweeners when a tag starts or stops overlapping another.
func _ease_clutter(material: ShaderMaterial, goal: float) -> void:
	_clutter_tween.tween_property(material, ^"shader_parameter/clutter", goal, CLUTTER_SEC)


## Whether the name is on a team-mate's plate.
func is_friend() -> bool:
	return _plate_friend


## Takes [member screen_max] into this tag's materials when it changed.
func sync_screen_max() -> void:
	if _screen_max == screen_max:
		return
	_screen_max = screen_max
	_material.set_shader_parameter("screen_max", screen_max)
	_plate_material.set_shader_parameter("screen_max", screen_max)
	_label.set_param(&"screen_max", screen_max)


## The box the tag covers on screen, in half screen heights from the middle, y up. [param local] is the tag's place in the camera's space
## (in front of it, so z is negative) and [param focal] the camera projection's y scale. The same sums as the shader's.
func screen_box(local: Vector3, focal: float) -> Rect2:
	var depth := maxf(-local.z, 0.01)
	var unit := scale.y * focal / depth
	if screen_max > 0.0:
		unit = minf(unit, screen_max * 2.0 / PLATE_HEIGHT)
	var wide := _bar_size.x if _bar.visible else 0.0
	var low := -_bar_size.y * 0.5
	var high := _bar_size.y * 0.5
	if _plate.visible:
		wide = maxf(wide, _plate.scale.x)
		high = _plate.position.y + _plate.scale.y * 0.5
		if not _bar.visible:
			low = _plate.position.y - _plate.scale.y * 0.5
	return Rect2(local.x * focal / depth - wide * 0.5 * unit, local.y * focal / depth + low * unit, wide * unit, (high - low) * unit)


## Turns the whole tag to [param camera], so the fill stays on its background. Straight above or below, UP is colinear and the engine warns every frame: FORWARD stands in.
func face(camera: Camera3D) -> void:
	if camera == null or not is_inside_tree():
		return
	var to_eye := camera.global_position - global_position
	if to_eye.is_zero_approx():
		return
	var up := Vector3.UP if Vector2(to_eye.x, to_eye.z).length_squared() > 1e-4 else Vector3.FORWARD
	look_at(camera.global_position, up, true)
