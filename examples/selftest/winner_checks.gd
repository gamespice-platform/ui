extends "settings_binding_checks.gd"

## GSWinnerReveal avatars: a picture stood over a podium place (API 30).


func _test_winner_avatars() -> void:
	_section("GSWinnerReveal: avatars over the podium places")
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
	r.free()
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
	var fs := r._fit_font(probe, 64, 600.0)
	var fit_w := probe.get_theme_font("font").get_string_size(long_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_check(base > 600.0 and fit_w <= 600.0 and fs < 64 and r._fit_font(probe, 8, 600.0) == 8,
		"a long winner name is shrunk to its label instead of cut off, a short one is left (%d: %.0f of 600)" % [fs, fit_w])
	probe.free()
	var _shown := r.present([{"name": "Ada", "score": "1"}])
	var cover := Control.new()
	cover.add_to_group(&"gs_hud_cover")
	cover.position = Vector2(30, 0)
	cover.size = Vector2(30, 30)
	add_child(cover)
	r._refresh_cover()
	var clear_x: float = r._podium_centre(Vector2(64, 64), 10.0)
	cover.position = Vector2(40, 0)
	r._refresh_cover()
	_check(clear_x == 32.0 and r._podium_centre(Vector2(64, 64), 10.0) < 32.0,
		"a ballot on the right moves the podium left of it, and one off to the side leaves it centred")
	cover.free()
	r.free()
	_done()
