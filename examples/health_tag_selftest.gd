extends Node

## GSHealthTag, offline and headless.
##
## godot --headless --path . res://examples/health_tag_selftest.tscn

const CHECKS := 36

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
	_check(not tag._label.no_depth_test and not "depth_test_disabled" in tag._plate_material.shader.code, "a team-mate's name is depth-tested with friend_through_walls off")
	tag.update(1.0, false, true, "Bo", false, 0.016)
	_check(tag._label.no_depth_test and "depth_test_disabled" in tag._plate_material.shader.code, "an enemy's still draws over")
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
	_check(GSHealthTag.fill_for(1.0) == GSHealthTag.FILL_FULL and GSHealthTag.fill_for(0.0) == GSHealthTag.FILL_LOW, "fill runs green to red")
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
	_check(tag._label.billboard == BaseMaterial3D.BILLBOARD_ENABLED and "INV_VIEW_MATRIX" in GSHealthTag.SHADER_CODE, "the name and the bar face every camera, not only the one face() was given")
	_check(tag._label.no_depth_test and tag._label.outline_size == 0 and tag._label.render_priority == tag._material.render_priority and tag._label.render_priority == tag._plate_material.render_priority and tag._label.sorting_offset > tag._plate.sorting_offset, "the name draws over its own plate, and tags sort against each other by depth")
	_check("depth_test_disabled" in GSHealthTag.PLATE_CODE and not "depth_test_disabled" in GSHealthTag.SHADER_CODE, "the plate draws through walls, the bar does not")
	tag.configure(0.6, 0.06, true)
	_check(is_equal_approx(tag._bar.scale.x, 0.6) and is_equal_approx(tag._bar.scale.y, 0.06 / GSHealthTag.BAR_SIZE.y), "configure sizes the bar")
	_check(tag._material.get_shader_parameter("modern") == 1.0 and tag._label_gap < 0.2, "configure picks the modern look and a tighter name gap")
	tag.update(0.5, true, true, "Ann", true, 0.016, Color(0, 0, 0, 0), 1.0, 0.25)
	tag._instance_fade_works = true
	tag.update(0.5, true, true, "Ann", true, 0.016, Color(0, 0, 0, 0), 1.0, 0.25)
	_check(is_equal_approx(tag._material.get_shader_parameter("opacity"), 0.25) and is_equal_approx(tag._label.transparency, 0.75) and tag._label.modulate.a == 1.0, "opacity fades the bar and the whole name (transparency, no glyph rebuild)")
	tag.fade(0.4)
	_check(is_equal_approx(tag._material.get_shader_parameter("opacity"), 0.4) and is_equal_approx(tag._label.transparency, 0.6) and tag.visible, "fade changes the opacity alone")
	GSHealthTag.label_fade_transparency = false
	tag.update(0.5, true, true, "Ann", true, 0.016, Color(0, 0, 0, 0), 1.0, 0.25)
	_check(is_equal_approx(tag._label.modulate.a, 0.25) and tag._label.transparency == 0.0, "label_fade_transparency off fades the text colour")
	tag.fade(0.4)
	_check(is_equal_approx(tag._label.modulate.a, 0.4), "fade goes into the text colour with label_fade_transparency off")
	GSHealthTag.label_fade_transparency = true
	tag.update(0.5, true, true, "Ann", true, 0.016, Color(0, 0, 0, 0), 1.0, 1.0)
	_check(tag._label.transparency == 0.0 and tag._label.modulate.a == 1.0, "full opacity leaves the name opaque")
	tag.update(0.5, true, true, "Ann", true, 0.016)
	_check(is_equal_approx(tag._material.get_shader_parameter("opacity"), 1.0), "opacity defaults to opaque")
	tag._instance_fade_works = false
	tag.update(0.5, true, true, "Ann", true, 0.016, Color(0, 0, 0, 0), 1.0, 0.25)
	_check(is_equal_approx(tag._label.modulate.a, 0.25) and tag._label.transparency == 0.0, "a renderer without instance transparency fades the text colour")
	tag.update(1.0, false, true, "Bo", false, 0.016)
	_check(tag._plate.visible and tag._plate_material.get_shader_parameter("plate_colour") == GSHealthTag.ENEMY_PLATE and tag._plate_material.get_shader_parameter("pointer") > 0.0 and tag._label.modulate == Color.WHITE, "an enemy with no bar: a red plate, a pointer, a white name")
	tag.update(1.0, false, true, "Bo", true, 0.016)
	_check(tag._plate_material.get_shader_parameter("plate_colour") == GSHealthTag.FRIEND_PLATE and tag._plate_material.get_shader_parameter("border_colour") == GSHealthTag.FRIEND_EDGE and tag._plate_material.get_shader_parameter("pointer") == 0.0, "a team-mate: a dark plate with a blue border, no pointer")
	tag.enemy_plate = Color(1.0, 0.55, 0.1)
	tag.update(1.0, false, true, "Bo", false, 0.016)
	_check(tag._plate_material.get_shader_parameter("plate_colour") == tag.enemy_plate and tag._label.modulate == GSHealthTag.DARK_INK, "enemy_plate colours an untoned enemy, with a dark name on orange")
	tag.fade(0.5)
	_check(is_equal_approx(tag._plate_material.get_shader_parameter("opacity"), 0.5), "fade takes the plate with it")
	tag.update(1.0, false, true, "x".repeat(80), false, 0.016)
	_check(tag._label.text.length() == GSHealthTag.NAME_MAX and tag._label.text.ends_with("…"), "a long name is cut")
	tag.update(1.0, false, true, "", false, 0.016)
	_check(not tag._plate.visible and not tag.visible, "no name and no bar hides the tag, plate and all")
	_check_walls_and_glow(tag)
	var other := GSHealthTag.new()
	_check(other._bar.mesh == tag._bar.mesh, "tags share one mesh")
	other.free()
	tag.queue_free()
	print("%d checks of %d, %d failed" % [_passed + _failed, CHECKS, _failed])
	get_tree().quit(0 if _failed == 0 and _passed + _failed == CHECKS else 1)
