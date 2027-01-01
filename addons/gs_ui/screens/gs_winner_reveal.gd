class_name GSWinnerReveal
extends GSSimWinnerRevealNode

## The end-of-match announcement: the winner's name revealed under a title, then a podium of the
## top three rising, then [signal finished]. Skippable; [member reduced_motion] shows the final
## frame at once, with nothing moving. Driven by [method advance], so a test steps it exactly.

const CHANNEL := "gs_ui.winner"

## Podium layout per place (first, second, third): column height as a share of the screen, offset from centre in column widths and gaps, and rise start time.
const PLACE_NODES: Array[String] = ["column", "rank", "name", "score"]

## The reveal is over (its time ran out, or [param skipped]).
signal finished(skipped: bool)

## Seconds it stays up when not skipped.
@export_range(1.0, 30.0, 0.5) var hold_seconds: float = 5.0

## Everything in its final place from the first frame, and no confetti.
@export var reduced_motion: bool = false

## Advance from [method Node._process]; a test turns this off and calls [method advance].
@export var auto_process: bool = true

## Input actions that skip it. Missing actions are ignored.
@export var skip_actions: PackedStringArray = ["ui_cancel", "ui_accept"]

## Seconds after [method present] that [member skip_actions] are ignored, so a player still firing or jumping does not
## end it unseen (the button and [method skip] work at once). 0 for none (API 39).
@export_range(0.0, 5.0, 0.1) var skip_grace: float = 1.0

## Colours. Null uses [method GSUiTheme.dark].
@export var palette: GSUiTheme = null

## Podium colours for first, second and third.
@export var medal_colours: Array[Color] = [Color(1.0, 0.8, 0.22), Color(0.78, 0.8, 0.86), Color(0.8, 0.52, 0.3)]

## Metres of a place's "figure" its stage frames, feet to a little over the head (API 32).
@export_range(0.5, 6.0, 0.1) var figure_height: float = 2.1

var root: Control = null
var backdrop: ColorRect = null
## See [method _refresh_cover].
var _cover_left := INF
var _cover_timer: Timer = null
var title_label: Label = null
var name_label: Label = null
var subtitle_label: Label = null
var stripe: ColorRect = null
var hint_label: Label = null
var skip_button: Button = null
var confetti: CPUParticles2D = null
## One per podium place: {column: ColorRect, rank: Label, name: Label, score: Label, avatar: TextureRect,
## stage: SubViewport (its own world, built for the first figure), figure: Node3D or null}.
var places: Array[Dictionary] = []

var _t: float = -1.0
var _burst := false


func _init() -> void:
	layer = 95
	visible = false


func _ready() -> void:
	_build()


func is_active() -> bool:
	return _t >= 0.0


## Seconds since [method present], or -1 when idle.
func elapsed() -> float:
	return _t


## Shows [param entries] (best first: `name`, optional `score` text, `colour` and `avatar`, a Texture2D drawn over
## that place's name; a place without one shows no picture). A `figure` (API 32), a [Node3D] model standing at its
## origin and facing -Z, is stood on the place instead, drawn in a small 3D stage of its own (camera and key light)
## where the picture would be; the reveal owns it from then on and frees it at the next present or when it ends.
## The game animates it (an idle, [method emote]). [param options]:
## `title` (default "WINNER"), `subtitle` (default the winner's score), `hint`.
func present(entries: Array, options: Dictionary = {}) -> GSResult:
	if entries.is_empty() or not (entries[0] is Dictionary):
		return GSResult.fail(GSError.CODE_INVALID, "A winner reveal needs at least one entry.")
	if root == null:
		_build()
	var winner: Dictionary = entries[0]
	var theme := palette if palette != null else GSUiTheme.default_theme()
	title_label.text = String(options.get("title", "WINNER"))
	name_label.text = String(winner.get("name", "?"))
	name_label.add_theme_color_override("font_color", winner.get("colour", theme.text))
	subtitle_label.text = String(options.get("subtitle", winner.get("score", "")))
	hint_label.text = String(options.get("hint", "Press Esc to skip"))
	stripe.color = theme.highlight
	for i in places.size():
		_fill_place(i, entries[i] if i < entries.size() else null)
	_t = 0.0
	_burst = false
	visible = true
	_refresh_cover()
	_cover_timer.start()
	_pose()
	GSLog.debug(CHANNEL, "winner reveal", {"winner": name_label.text, "places": mini(entries.size(), 3)})
	return GSResult.success()


## Podium place [param i] from [param source], its entry; anything but a Dictionary hides it, picture and all.
func _fill_place(i: int, source: Variant) -> void:
	var place := places[i]
	var shown := source is Dictionary
	var entry := {}  # perf-lint: allow alloc (once per present, not per frame)
	if shown:
		entry = source
	for key: String in PLACE_NODES:
		(place[key] as CanvasItem).visible = shown
	var pic: TextureRect = place["avatar"]
	var avatar: Variant = entry.get("avatar")
	_set_figure(place, entry.get("figure") as Node3D if entry.get("figure") is Node3D else null)
	if place["figure"] != null:
		pic.texture = (place["stage"] as SubViewport).get_texture()
	else:
		pic.texture = avatar as Texture2D if avatar is Texture2D else null
	pic.visible = pic.texture != null
	if shown:
		(place["name"] as Label).text = String(entry.get("name", ""))
		(place["score"] as Label).text = String(entry.get("score", ""))


## Puts [param figure] (or nothing) on [param place]'s stage, freeing the one before; the stage renders only while it holds one.
func _set_figure(place: Dictionary, figure: Node3D) -> void:  # perf-lint: allow untyped_array a place row of mixed values, as _make_place builds
	var old: Node3D = place["figure"]
	if old == figure:
		return
	if is_instance_valid(old):
		old.queue_free()
	place["figure"] = null
	var stage: SubViewport = place["stage"]
	if figure == null:
		if stage != null:
			stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if stage == null:
		stage = _make_stage(place)
	if figure.get_parent() != null:
		figure.get_parent().remove_child(figure)
	figure.position = Vector3.ZERO
	figure.rotation = Vector3.ZERO
	stage.add_child(figure)
	place["figure"] = figure
	stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


## A transparent 3D stage for one figure: its own world, a camera at the figure's front (-Z) a little above the
## waist, and a key light from that side; sized and framed in [method _pose_places]. Kept in [param place]'s `stage` and
## `camera`.
func _make_stage(place: Dictionary) -> SubViewport:  # perf-lint: allow untyped_array a place row, as _set_figure
	var stage := SubViewport.new()
	stage.name = "Stage"
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.size = Vector2i(64, 96)
	stage.positional_shadow_atlas_size = 0
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.87, 0.95)
	env.environment.ambient_light_energy = 0.65
	stage.add_child(env)
	var key := DirectionalLight3D.new()
	key.name = "Key"
	key.rotation_degrees = Vector3(-35.0, 155.0, 0.0)
	key.light_energy = 1.15
	stage.add_child(key)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.05
	camera.far = 20.0
	stage.add_child(camera)
	camera.current = true
	add_child(stage)
	place["stage"] = stage
	place["camera"] = camera
	return stage


## The figure standing on [param place] (0 first), or null.
func figure_of(place: int) -> Node3D:
	if place < 0 or place >= places.size():
		return null
	var figure: Node3D = places[place]["figure"]
	return figure if is_instance_valid(figure) else null


## Plays the emote [param id] on [param place]'s figure: its `play_action(id)` (GameSpice Player Char's people, the
## emotes GameSpice User Avatar registers), else its `emote(id)`. False when there is no figure or it has neither.
func emote(place: int, id: StringName) -> bool:
	var figure := figure_of(place)
	if figure == null:
		return false
	if figure.has_method(&"play_action"):  # perf-lint: allow dynamic_call once per emote press, duck typed over the avatar addons
		return bool(figure.call(&"play_action", id))  # perf-lint: allow dynamic_call see above
	if figure.has_method(&"emote"):  # perf-lint: allow dynamic_call see above
		figure.call(&"emote", id)  # perf-lint: allow dynamic_call see above
		return true
	return false


## The left edge of the nearest visible node of the `gs_hud_cover` group right of the screen middle (a ballot
## a shell draws on the right), or INF. Looked up when the reveal starts and a few times a second after,
## not every frame: a ballot opens after the reveal does.
func _refresh_cover() -> void:
	_cover_left = INF
	if not is_inside_tree() or root == null:
		return
	var centre := root.size.x * 0.5
	var tree := get_tree()  # perf-lint: allow singleton_lookup a few times a second, not per frame
	for n: Node in tree.get_nodes_in_group(&"gs_hud_cover"):  # perf-lint: allow node_lookup see above
		var c := n as Control
		if c != null and c.is_visible_in_tree() and c.get_global_rect().position.x > centre:
			_cover_left = minf(_cover_left, c.get_global_rect().position.x)


func _label(align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	root.add_child(l)
	return l


func _build() -> void:
	_cover_timer = Timer.new()
	_cover_timer.wait_time = 0.25
	_cover_timer.timeout.connect(_refresh_cover)
	add_child(_cover_timer)
	if root != null:
		return
	var theme := palette if palette != null else GSUiTheme.default_theme()
	root = Control.new()
	root.name = "WinnerReveal"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	backdrop = ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.05, 0.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	for i in 3:
		var col := ColorRect.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(col)
		var rank := _label()
		rank.text = str(i + 1)
		rank.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
		var name_l := _label()
		name_l.add_theme_color_override("font_color", theme.text)
		name_l.clip_text = true
		var score_l := _label()
		score_l.add_theme_color_override("font_color", theme.text_dim)
		var pic := TextureRect.new()
		pic.name = "Avatar%d" % (i + 1)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.visible = false
		root.add_child(pic)
		# Drawn over the picture: a whole person's legs stand where the name and score are.
		root.move_child(name_l, -1)
		root.move_child(score_l, -1)
		places.append({"column": col, "rank": rank, "name": name_l, "score": score_l, "avatar": pic,
			"stage": null, "camera": null, "figure": null})

	confetti = CPUParticles2D.new()
	confetti.emitting = false
	confetti.one_shot = true
	confetti.amount = 140
	confetti.lifetime = 2.6
	confetti.explosiveness = 0.9
	confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	confetti.direction = Vector2(0, -1)
	confetti.spread = 55.0
	confetti.angular_velocity_min = -540.0
	confetti.angular_velocity_max = 540.0
	confetti.angle_max = 360.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	ramp.colors = PackedColorArray([theme.highlight, theme.accent, theme.good, theme.danger])
	confetti.color_initial_ramp = ramp
	root.add_child(confetti)

	title_label = _label()
	title_label.add_theme_color_override("font_color", theme.highlight)
	name_label = _label()
	stripe = ColorRect.new()
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stripe)
	subtitle_label = _label()
	subtitle_label.add_theme_color_override("font_color", theme.text_dim)
	hint_label = _label(HORIZONTAL_ALIGNMENT_RIGHT)
	hint_label.add_theme_color_override("font_color", theme.text_dim)
	skip_button = Button.new()
	skip_button.text = "Skip"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.pressed.connect(skip)
	root.add_child(skip_button)


func describe() -> Dictionary:
	return {"active": call(&"is_active"), "elapsed": snappedf(_t, 0.01), "winner": name_label.text if name_label != null else "",
		"reduced_motion": reduced_motion}


func describe_lines() -> PackedStringArray:
	var d := describe()
	return PackedStringArray(["GSWinnerReveal: %s, %s" % [
		"showing %s at %.2f s" % [d["winner"], d["elapsed"]] if d["active"] else "idle",
		"reduced motion" if reduced_motion else "animated"]])
