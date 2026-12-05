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
