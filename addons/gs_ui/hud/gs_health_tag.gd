@tool
class_name GSHealthTag
extends Node3D

## The tag over another player's head: their name on a plate and a health bar under it (one shader quad each). The bar has a dark
## outline and track, a solid fill that eases, a white trail that drains behind a hit and quarter marks. Friend and enemy differ by
## shape as well as colour: a team-mate's plate is dark with a coloured border, an enemy's is solid red with a pointer under it.
## The plate and name draw through walls (the name is how a player is found); the bar is depth-tested.
## With [member friend_through_walls] off, a team-mate's plate and name are depth-tested too.
## Client side, drawing only. The bar and the name face every camera that draws them; [method face] turns the node to the main one; [method update] says what to show.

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

## Faces whichever camera draws it (a second viewport, a spectator), keeping the node's place and scale: face() turns only to one camera.
const FACING_CODE := """
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
float box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - (half_size - vec2(r));
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
"""

const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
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
	ALPHA = body * mix(0.92, 1.0, well * max(fill_on, trail_on)) * opacity;
}
"""

## The plate behind the name, and under an enemy's the pointer down at its head.
const PLATE_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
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
	ALPHA = col.a * max(body, tip) * opacity;
}
"""

## The shader and the mesh are the same for every tag: kept in the root window's metadata, not a static var
## (a static would still hold them at exit and the suites' leak check would count them).
static func _shared() -> Dictionary:
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	if not root.has_meta(&"gs_health_tag_assets_3"):
		var shader := Shader.new()
		shader.code = SHADER_CODE
		var quad := QuadMesh.new()
		quad.size = BAR_SIZE
		var plate_shader := Shader.new()
		plate_shader.code = PLATE_CODE
		var walled_shader := Shader.new()
		walled_shader.code = PLATE_CODE.replace("depth_test_disabled, ", "")
		var plate := QuadMesh.new()
		plate.size = Vector2.ONE
		var bold := FontVariation.new()
		bold.base_font = ThemeDB.fallback_font
		bold.variation_embolden = 0.7
		root.set_meta(&"gs_health_tag_assets_3", {"shader": shader, "mesh": quad, "plate_shader": plate_shader, "walled_shader": walled_shader, "plate_mesh": plate, "font": bold})
	return root.get_meta(&"gs_health_tag_assets_3")

var _bar: MeshInstance3D = null
var _material: ShaderMaterial = null
var _label: Label3D = null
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
## Whether [member GeometryInstance3D.transparency] works here: Forward+ only, the other renderers ignore it.
var _instance_fade_works: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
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
## How [method update] fades the name. True (default): on Forward+ the whole label fades through [member GeometryInstance3D.transparency], applied
## per instance. False, or another renderer: opacity goes into the text colour, which Label3D bakes into glyph meshes, so every change rebuilds them
## (about 0.23 ms a frame at 32 players).
static var label_fade_transparency: bool = true


func _init() -> void:
	name = "HealthTag"
	var shared := _shared()
	_material = ShaderMaterial.new()
	_material.shader = shared["shader"]
	_material.render_priority = 1
	_bar = MeshInstance3D.new()
	_bar.name = "Bar"
	_bar.mesh = shared["mesh"]
	_bar.material_override = _material
	_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bar)

	_plate_material = ShaderMaterial.new()
	_plate_material.shader = shared["plate_shader"]
	_plate_material.render_priority = 1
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

	_label = Label3D.new()
	_label.name = "Name"
	_label.font = shared["font"]
	_label.font_size = FONT_SIZE
	_label.pixel_size = PIXEL_SIZE
	# No outline: it is a second surface with its own priority, and the plate already sets the name off.
	_label.outline_size = 0
	_label.shaded = false
	_label.double_sided = true
	# Read the right way round from every camera, not mirrored from one behind the camera face() turned it to.
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	# The glyphs are tiny and sit at the head: the depth test cut them against the body and the bar behind them at range (a name read
	# half-eaten at 2.4 m). Drawn over its plate through [constant NAME_SORT].
	_label.no_depth_test = true
	_label.render_priority = 1
	_label.sorting_use_aabb_center = false
	_label.sorting_offset = NAME_SORT
	_label.position = Vector3(0.0, BAR_SIZE.y * 0.5 + 0.175, 0.001)
	add_child(_label)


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
	_label.position.y = _label_gap if bar else 0.0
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
		if label_fade_transparency and _instance_fade_works:
			_label.transparency = 1.0 - opacity
		else:
			ink.a = opacity
			_label.transparency = 0.0
		_label.modulate = ink
		_wall(friend and not friend_through_walls)
		_dress_plate(_name_shown, friend, colour, bar)
		_plate_material.set_shader_parameter("opacity", opacity)
	_plate.visible = named


## Depth-tests the plate and name when [param walled], so a wall hides them.
func _wall(walled: bool) -> void:
	if walled == _walled:
		return
	_walled = walled
	_plate_material.shader = _shared()["walled_shader" if walled else "plate_shader"]
	_label.no_depth_test = not walled


## Sizes and colours the plate behind [param player_name].
func _dress_plate(player_name: String, friend: bool, colour: Color, bar: bool) -> void:
	var pointer := 0.0 if friend or bar else POINTER
	# The pointer hangs under the plate, so the quad's middle is half of it lower.
	_plate.position.y = _label.position.y - pointer * 0.5
	if _plate_built and player_name == _plate_name and friend == _plate_friend and colour == _plate_colour and bar == _plate_bar:
		return
	_plate_built = true
	_plate_name = player_name
	_plate_friend = friend
	_plate_colour = colour
	_plate_bar = bar
	var text := _label.font.get_string_size(player_name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * PIXEL_SIZE
	var size := Vector2(maxf(text + PLATE_PAD * 2.0, PLATE_HEIGHT), PLATE_HEIGHT)
	_plate.scale = Vector3(size.x, size.y + pointer, 1.0)
	_plate_material.set_shader_parameter("size", size)
	_plate_material.set_shader_parameter("pointer", pointer)
	_plate_material.set_shader_parameter("plate_colour", FRIEND_PLATE if friend else colour)
	_plate_material.set_shader_parameter("border_colour", colour if friend else colour.darkened(0.72))


## Fades the bar and the name to [param opacity] (0 to 1) as [method update] would, and changes nothing else.
func fade(opacity: float) -> void:
	_material.set_shader_parameter("opacity", opacity)
	_plate_material.set_shader_parameter("opacity", opacity)
	if label_fade_transparency and _instance_fade_works:
		_label.transparency = 1.0 - opacity
	else:
		_label.modulate.a = opacity


## Turns the whole tag to [param camera], so the fill stays on its background. Straight above or below, UP is colinear and the engine warns every frame: FORWARD stands in.
func face(camera: Camera3D) -> void:
	if camera == null or not is_inside_tree():
		return
	var to_eye := camera.global_position - global_position
	if to_eye.is_zero_approx():
		return
	var up := Vector3.UP if Vector2(to_eye.x, to_eye.z).length_squared() > 1e-4 else Vector3.FORWARD
	look_at(camera.global_position, up, true)
