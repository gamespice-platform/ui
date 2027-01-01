extends "settings_binding_checks.gd"

## GSWinnerReveal avatars: a picture stood over a podium place (API 30).


func _test_winner_avatars() -> void:
	_section("GSWinnerReveal: avatars over the podium places, and skip keys wait out the grace (API 39)")
	var r := GSWinnerReveal.new()
	r.auto_process = false
	r.reduced_motion = true
	add_child(r)
	var face := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	var _pictured := r.present([{"name": "Ada", "avatar": face}, {"name": "Bo"}])
	var pic0: TextureRect = r.places[0]["avatar"]
	var pic1: TextureRect = r.places[1]["avatar"]
	_check(pic0.visible and pic0.texture == face and not pic1.visible and pic1.texture == null,
		"a place with an avatar shows it; one without shows no picture")
	var col0: Control = r.places[0]["column"]
	_check(pic0.size.x > 0.0 and pic0.position.y + pic0.size.y <= col0.position.y
		and absf(pic0.position.x + pic0.size.x * 0.5 - (col0.position.x + col0.size.x * 0.5)) < 1.0,
		"the avatar stands centred above its own column")
	var _plain := r.present([{"name": "Ada"}, {"name": "Bo"}])
	_check(not pic0.visible and pic0.texture == null, "presenting again without avatars clears the old picture")
	var ended: Array[bool] = []
	r.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	var press := InputEventAction.new()
	press.action = &"ui_accept"
	press.pressed = true
	r._unhandled_input(press)
	_check(ended.is_empty() and r.call(&"is_active"), "a skip key on its first frame is ignored")
	r.advance(r.skip_grace)
	r._unhandled_input(press)
	_check(ended == [true] and not r.call(&"is_active"), "and ends it once the grace is over")
	r.free()
	_done()


## A stand-in for a person: counts the emotes it was asked to play.
class PodiumFigure extends Node3D:
	var played: Array[StringName] = []
	func play_action(id: StringName) -> bool:
		played.append(id)
		return true


func _test_winner_figures() -> void:
	_section("GSWinnerReveal: 3D figures stand on the podium places (API 32)")
	var r := GSWinnerReveal.new()
	r.auto_process = false
	r.reduced_motion = true
	# A 720p screen: a full-height winner would reach the score line.
	var screen := SubViewport.new()
	screen.size = Vector2i(1280, 720)
	add_child(screen)
	screen.add_child(r)
	var first := PodiumFigure.new()
	var face := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	var _shown := r.present([{"name": "Ada", "figure": first, "avatar": face}, {"name": "Bo", "avatar": face}])
	var pic0: TextureRect = r.places[0]["avatar"]
	var stage: SubViewport = r.places[0]["stage"]
	_check(stage != null and first.get_parent() == stage and r.figure_of(0) == first and r.figure_of(1) == null
		and pic0.visible and pic0.texture == stage.get_texture(),
		"a place with a figure stands it in its own stage and draws that, not the picture")
	_check(stage.own_world_3d and stage.transparent_bg and stage.get_node(^"Camera") is Camera3D
		and stage.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE,
		"the stage is a world of its own with a camera, drawn while it holds a figure")
	var col0: Control = r.places[0]["column"]
	_check(absf(pic0.position.y + pic0.size.y - col0.position.y) < 1.0 and pic0.size.y > pic0.size.x
		and absf(pic0.position.x - col0.position.x) < 1.0,
		"the figure's frame stands on its column's top, as wide as it and taller than wide")
	var line_end := r.subtitle_label.position.y + r.subtitle_label.size.y
	var name0: Label = r.places[0]["name"]
	var score0: Label = r.places[0]["score"]
	_check(pic0.position.y >= line_end, "the winner's head stays under the score line",
		"figure top %.0f, line ends %.0f" % [pic0.position.y, line_end])
	_check(name0.get_index() > pic0.get_index() and score0.get_index() > pic0.get_index(),
		"the name and score are drawn over the figure's legs")
	_check(r.emote(0, &"wave") and first.played.size() == 1 and first.played[0] == &"wave" and not r.emote(1, &"wave") and not r.emote(5, &"wave"),
		"emote plays on the place's figure; a place without one, or no place, says no")
	var second := PodiumFigure.new()
	_shown = r.present([{"name": "Ada", "figure": second}])
	_check(r.figure_of(0) == second and first.is_queued_for_deletion(), "presenting again frees the figure before")
	r.skip()
	_check(r.figure_of(0) == null and second.is_queued_for_deletion()
		and stage.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"ending the reveal frees its figures and stops the stage drawing")
	screen.free()
	_done()


func _test_winner_fit() -> void:
	_section("GSWinnerReveal: long names fit, the podium makes room for a ballot")
	var r := GSWinnerReveal.new()
	r.auto_process = false
	add_child(r)
	# The headless viewport is 64 px, so the poses are too small to say anything: fit at a real size.
	var long_name := "Pxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
	var probe := Label.new()
	probe.text = long_name
	var base := probe.get_theme_font("font").get_string_size(long_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
	var fs := GSSimWinnerRevealNode.fit_font(probe, 64, 600.0)
	var fit_w := probe.get_theme_font("font").get_string_size(long_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_check(base > 600.0 and fit_w <= 600.0 and fs < 64 and GSSimWinnerRevealNode.fit_font(probe, 8, 600.0) == 8,
		"a long winner name is shrunk to its label instead of cut off, a short one is left (%d: %.0f of 600)" % [fs, fit_w])
	probe.free()
	var _shown := r.present([{"name": "Ada", "score": "1"}])
	var cover := Control.new()
	cover.add_to_group(&"gs_hud_cover")
	cover.position = Vector2(30, 0)
	cover.size = Vector2(30, 30)
	add_child(cover)
	r._refresh_cover()
	var clear_x: float = r.podium_centre(Vector2(64, 64), 10.0)
	cover.position = Vector2(40, 0)
	r._refresh_cover()
	_check(clear_x == 32.0 and r.podium_centre(Vector2(64, 64), 10.0) < 32.0,
		"a ballot on the right moves the podium left of it, and one off to the side leaves it centred")
	cover.free()
	r.free()
	_done()
