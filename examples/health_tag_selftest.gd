extends Node

## GSHealthTag, offline and headless.
##
## godot --headless --path . res://examples/health_tag_selftest.tscn

const CHECKS := 50

var _passed := 0
var _failed := 0


func _ready() -> void:
	GSLog.set_level(GSLog.Level.ERROR)
	_run.call_deferred()


func _check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		print("  FAIL  %s" % what)


## GSHealthTag.friend_through_walls and GSTeamGlow.
func _check_walls_and_glow(tag: GSHealthTag) -> void:
	tag.friend_through_walls = false
	tag.update(1.0, false, true, "Bo", true, 0.016)
	_check(_param(tag, "near_at") == 0.0 and _plate_param(tag, "near_at") == 0.0, "a team-mate's name is depth-tested with friend_through_walls off")
	tag.update(1.0, false, true, "Bo", false, 0.016)
	_check(_param(tag, "near_at") == GSHealthTag.NEAR_AT and _plate_param(tag, "near_at") == GSHealthTag.NEAR_AT, "an enemy's still draws over")
	var figure := Node3D.new()
	var body := MeshInstance3D.new()
	var gun := Node3D.new()
	var barrel := MeshInstance3D.new()
	gun.add_child(barrel)
	figure.add_child(body)
	figure.add_child(gun)
	add_child(figure)
	GSTeamGlow.apply(figure, Color.BLUE, true, [gun])
	_check(body.material_overlay != null and body.ignore_occlusion_culling and barrel.material_overlay == null, "the glow dresses the figure, not what is skipped")
	_check(body.material_overlay.render_priority < body.material_overlay.next_pass.render_priority, "every silhouette is written before any outline")
	var rim := body.material_overlay.next_pass as ShaderMaterial
	_check(rim.render_priority < rim.next_pass.render_priority and rim.render_priority == 0 and rim.next_pass.render_priority == 1, "the rim sorts with water and glass, the halo after it, both under the name tags (2)")
	GSTeamGlow.apply(figure, Color.BLUE, false, [gun])
	_check(not body.ignore_occlusion_culling and not "depth_test_disabled" in (body.material_overlay.next_pass as ShaderMaterial).shader.code, "without through walls the outline is depth-tested")
	GSTeamGlow.clear(figure)
	_check(body.material_overlay == null and not body.ignore_occlusion_culling, "clear takes it off")
	var own := StandardMaterial3D.new()
	body.material_overlay = own
	GSTeamGlow.apply(figure, Color.BLUE, true)
	_check(body.material_overlay == own, "another overlay is left alone")
	figure.queue_free()


func _param(tag: GSHealthTag, param: String) -> Variant:
	return tag._label.materials[0].get_shader_parameter(param)


func _plate_param(tag: GSHealthTag, param: String) -> Variant:
	return tag._plate_material.get_shader_parameter(param)


## The name's glyphs: one quad each, centred, as wide as the font says.
func _check_name_mesh(tag: GSHealthTag) -> void:
	tag.update(1.0, false, true, "Bob", false, 0.016)
	var font: Font = tag._label._font
	_check(is_equal_approx(tag._label.width, font.get_string_size("Bob", HORIZONTAL_ALIGNMENT_LEFT, -1, GSHealthTag.FONT_SIZE).x * GSHealthTag.PIXEL_SIZE), "the name is as wide as its font draws it")
	var drawn: ArrayMesh = tag._label.mesh
	var points := 0
	for i: int in drawn.get_surface_count():
		points += drawn.surface_get_array_len(i)
	_check(points == 18, "three letters are three quads (%d points)" % points)
	var box := drawn.get_aabb()
	_check(absf(box.get_center().x) < 0.02 and absf(box.get_center().y) < 0.04 and box.size.y > 0.1 and box.size.y < GSHealthTag.PLATE_HEIGHT, "the letters are centred and fit the plate (%s)" % box)
	tag._label.text = ""
	_check(drawn.get_surface_count() == 0, "no text draws nothing")
	tag.update(1.0, false, true, "Bob", false, 0.016)


## The size cap: how tall a plate is on screen near, far and zoomed, and that a tag takes a new cap.
func _check_screen_size(tag: GSHealthTag, cam: Camera3D) -> void:
	var tall := func(metres: float, fov: float) -> float:
		cam.fov = fov
		return tag.screen_box(Vector3(0.0, 0.0, -metres), cam.get_camera_projection().y.y).size.y * 0.5 * GSHealthTag.PLATE_HEIGHT / tag._plate.scale.y
	tag.scale = Vector3.ONE
	_check(is_equal_approx(tall.call(1.0, 75.0), GSHealthTag.SCREEN_MAX) and is_equal_approx(tall.call(10.0, 20.0), GSHealthTag.SCREEN_MAX), "a tag a metre off, or zoomed in on, stops at screen_max")
	_check(tall.call(20.0, 75.0) < GSHealthTag.SCREEN_MAX * 0.5, "a far tag still shrinks with distance")
	_check("* %s *" % GSHealthTag.PLATE_HEIGHT in GSHealthTag.FACING_CODE and "screen_max = %s;" % GSHealthTag.SCREEN_MAX in GSHealthTag.FACING_CODE, "the shader holds the same plate height and cap")
	GSHealthTag.screen_max = 0.0
	tag.sync_screen_max()
	_check(_param(tag, "screen_max") == 0.0 and _plate_param(tag, "screen_max") == 0.0 and tall.call(1.0, 75.0) > 0.15, "screen_max 0 is no limit")
	GSHealthTag.screen_max = GSHealthTag.SCREEN_MAX
	tag.sync_screen_max()
	await get_tree().process_frame


func _named(player_name: String, friend: bool, at: Vector3) -> GSHealthTag:
	var tag := GSHealthTag.new()
	add_child(tag)
	tag.position = at
	tag.update(1.0, false, true, player_name, friend, 0.016)
	return tag


func _sweep(declutter: GSTagDeclutter, tags: Array[GSHealthTag], cam: Camera3D) -> void:
	for tag: GSHealthTag in tags:
		declutter.add(tag)
	declutter.sweep(cam)


## GSTagDeclutter: who keeps the place, that it holds, and that everyone comes back.
func _check_declutter(cam: Camera3D) -> void:
	cam.position = Vector3.ZERO
	cam.rotation = Vector3.ZERO
	cam.fov = 75.0
	var near := _named("Near", false, Vector3(0.0, 0.0, -8.0))
	var behind := _named("Behind", false, Vector3(0.1, 0.0, -9.0))
	var aside := _named("Aside", false, Vector3(4.0, 0.0, -9.0))
	var mate := _named("Mate", true, Vector3(4.1, 0.0, -5.0))
	var tags: Array[GSHealthTag] = [behind, near, mate, aside]
	var declutter := GSTagDeclutter.new()
	_check(declutter.due(0.0) and not declutter.due(0.01) and declutter.due(GSTagDeclutter.EVERY_SEC), "a sweep is due at once, then every EVERY_SEC")
	mate.position.x = 4.0 * 5.0 / 9.0
	_sweep(declutter, tags, cam)
	_check(not near.cluttered and behind.cluttered, "of two enemies in one place the nearer keeps its tag")
	_check(not aside.cluttered and mate.cluttered, "an enemy's tag goes before a nearer team-mate's")
	await get_tree().create_timer(GSHealthTag.CLUTTER_SEC + 0.2).timeout
	_check(_param(behind, "clutter") == 0.0 and _plate_param(behind, "clutter") == 0.0 and _param(near, "clutter") == 1.0, "the hidden tag has faded out, plate and name, and the other has not")
	behind.position.z = -7.8
	_sweep(declutter, tags, cam)
	_check(not near.cluttered and behind.cluttered, "a tag a little nearer does not take the place of the one shown")
	behind.position.z = -5.0
	_sweep(declutter, tags, cam)
	_check(near.cluttered and not behind.cluttered, "one clearly nearer does")
	near.position.x = -4.0
	_sweep(declutter, tags, cam)
	_check(not near.cluttered and not behind.cluttered, "both show once they are apart")
	declutter.enabled = false
	_sweep(declutter, tags, cam)
	_check(not mate.cluttered, "off shows every tag")
	for tag: GSHealthTag in tags:
		tag.queue_free()
	_check_own_box(cam)
	_check_batch(cam)


## A tag that measures itself its own way.
class WideTag:
	extends GSHealthTag

	func screen_box(_local: Vector3, _focal: float) -> Rect2:
		return Rect2(-10.0, -10.0, 20.0, 20.0)


func _check_own_box(cam: Camera3D) -> void:
	cam.position = Vector3.ZERO
	cam.rotation = Vector3.ZERO
	var wide := WideTag.new()
	add_child(wide)
	wide.position = Vector3(0.0, 0.0, -3.0)
	wide.update(1.0, false, true, "Wide", false, 0.016)
	var far := _named("Far", false, Vector3(4.0, 0.0, -9.0))
	_sweep(GSTagDeclutter.new(), [wide, far], cam)
	_check(not wide.cluttered and far.cluttered, "a tag's own screen_box counts in the sweep")
	wide.queue_free()
	far.queue_free()


func _check_batch(cam: Camera3D) -> void:
	cam.position = Vector3.ZERO
	cam.rotation = Vector3.ZERO
	var batch := GSHealthTagBatch.new()
	var tags: Array[GSHealthTag] = []
	for i in 3:
		var tag := GSHealthTag.new()
		add_child(tag)
		tags.append(tag)
		batch.add(tag, Vector3(i, 0.0, -5.0), 0.25 * (i + 1), "Bot %d" % i, i == 0)
	batch.flush(cam, 10.0)
	var right := 0
	for i in 3:
		var tag := tags[i]
		var turned := tag.global_basis.z.dot((cam.global_position - tag.global_position).normalized()) > 0.99
		right += int(turned and tag.visible and tag.position.is_equal_approx(Vector3(i, 0.0, -5.0)) and tag._label.text == "Bot %d" % i
			and tag.is_friend() == (i == 0) and is_equal_approx(tag.shown_fraction, 0.25 * (i + 1)))
	_check(right == 3, "a batch places, turns and draws every tag (%d of 3)" % right)
	for tag: GSHealthTag in tags:
		tag.queue_free()


func _run() -> void:
	print("gs-ui health tag self-test")
	var tag := GSHealthTag.new()
	add_child(tag)
	tag.update(1.0, false, false, "", true, 0.016)
	_check(not tag.visible, "hidden with neither bar nor name")
	tag.update(0.5, true, true, "Ann", true, 0.016)
	_check(tag.visible, "shown with a bar and a name")
	tag.update(0.2, true, false, "Ann", true, 10.0)
	_check(is_equal_approx(tag.shown_fraction, 0.2), "the bar eases to its mark")
	_check(tag.trail_fraction >= tag.shown_fraction, "the trail never trails below the fill")
	tag.update(0.2, true, false, "Ann", true, 0.016, Color(0.2, 0.4, 1.0, 1.0), 0.7)
	_check(is_equal_approx(tag.scale.x, 0.7), "tag_scale sizes the tag")
	tag.update(1.0, true, false, "", true, 10.0)
	var full: Color = tag._material.get_shader_parameter("fill_colour")
	tag.update(0.0, true, false, "", true, 10.0)
	_check(full.is_equal_approx(GSHealthTag.FILL_FULL) and GSHealthTag.FILL_LOW.is_equal_approx(tag._material.get_shader_parameter("fill_colour")), "fill runs green to red")
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0.0, 0.0, 5.0)
	tag.face(cam)
	_check(tag.global_transform.basis.z.normalized().dot(Vector3.BACK) > 0.99, "faces a camera along +Z")
	cam.position = Vector3(0.0, 5.0, 0.0)
	tag.face(cam)
	_check(tag.global_transform.basis.is_finite() and absf(tag.global_transform.basis.z.normalized().dot(Vector3.UP)) > 0.99, "faces a camera straight above without a degenerate basis")
	tag.face(null)
	_check(true, "a null camera is ignored")
	_check(GSHealthTag.FACING_CODE in GSHealthTag.NAME_CODE and GSHealthTag.FACING_CODE in GSHealthTag.SHADER_CODE and GSHealthTag.FACING_CODE in GSHealthTag.PLATE_CODE, "the name and the bar face every camera, not only the one face() was given")
	_check(tag._label.materials[0].render_priority == tag._material.render_priority and tag._label.materials[0].render_priority == tag._plate_material.render_priority and tag._label.sorting_offset > tag._plate.sorting_offset, "the name draws over its own plate, and tags sort against each other by depth")
	_check(_plate_param(tag, "near_at") == GSHealthTag.NEAR_AT and _param(tag, "near_at") == GSHealthTag.NEAR_AT and tag._material.get_shader_parameter("near_at") == null, "the plate and name draw through walls, the bar does not")
	tag.configure(0.6, 0.06, true)
	_check(is_equal_approx(tag._bar.scale.x, 0.6) and is_equal_approx(tag._bar.scale.y, 0.06 / GSHealthTag.BAR_SIZE.y), "configure sizes the bar")
	_check(tag._material.get_shader_parameter("modern") == 1.0 and tag._label_gap < 0.2, "configure picks the modern look and a tighter name gap")
	tag.update(0.5, true, true, "Ann", true, 0.016, Color(0, 0, 0, 0), 1.0, 0.25)
	_check(is_equal_approx(tag._material.get_shader_parameter("opacity"), 0.25) and is_equal_approx(_param(tag, "opacity"), 0.25), "opacity fades the bar and the name")
	tag.fade(0.4)
	_check(is_equal_approx(tag._material.get_shader_parameter("opacity"), 0.4) and is_equal_approx(_param(tag, "opacity"), 0.4) and tag.visible, "fade changes the opacity alone")
	tag.update(0.5, true, true, "Ann", true, 0.016)
	_check(is_equal_approx(tag._material.get_shader_parameter("opacity"), 1.0), "opacity defaults to opaque")
	tag.update(1.0, false, true, "Bo", false, 0.016)
	_check(tag._plate.visible and tag._plate_material.get_shader_parameter("plate_colour") == GSHealthTag.ENEMY_PLATE and tag._plate_material.get_shader_parameter("pointer") > 0.0 and tag._label._ink == Color.WHITE, "an enemy with no bar: a red plate, a pointer, a white name")
	tag.update(1.0, false, true, "Bo", true, 0.016)
	_check(tag._plate_material.get_shader_parameter("plate_colour") == GSHealthTag.FRIEND_PLATE and tag._plate_material.get_shader_parameter("border_colour") == GSHealthTag.FRIEND_EDGE and tag._plate_material.get_shader_parameter("pointer") == 0.0, "a team-mate: a dark plate with a blue border, no pointer")
	tag.enemy_plate = Color(1.0, 0.55, 0.1)
	tag.update(1.0, false, true, "Bo", false, 0.016)
	_check(tag._plate_material.get_shader_parameter("plate_colour") == tag.enemy_plate and tag._label._ink == GSHealthTag.DARK_INK and _param(tag, "ink") == GSHealthTag.DARK_INK, "enemy_plate colours an untoned enemy, with a dark name on orange")
	tag.fade(0.5)
	_check(is_equal_approx(tag._plate_material.get_shader_parameter("opacity"), 0.5), "fade takes the plate with it")
	tag.update(1.0, false, true, "x".repeat(80), false, 0.016)
	_check(tag._label.text.length() == GSHealthTag.NAME_MAX and tag._label.text.ends_with("…"), "a long name is cut")
	tag.update(1.0, false, true, "", false, 0.016)
	_check(not tag._plate.visible and not tag.visible, "no name and no bar hides the tag, plate and all")
	_check_walls_and_glow(tag)
	_check_name_mesh(tag)
	await _check_screen_size(tag, cam)
	await _check_declutter(cam)
	var other := GSHealthTag.new()
	_check(other._bar.mesh == tag._bar.mesh, "tags share one mesh")
	other.free()
	tag.queue_free()
	print("%d checks of %d, %d failed" % [_passed + _failed, CHECKS, _failed])
	get_tree().quit(0 if _failed == 0 and _passed + _failed == CHECKS else 1)
