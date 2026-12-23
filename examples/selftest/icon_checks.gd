extends "scoreboard_title_checks.gd"
## GSIconSet and the stock weapon icons: tags, aliases, overrides, flat and our own sheet.


func _test_icon_set() -> void:
	_section("icon set: tags, aliases, overrides, flat")

	var set := GSWeaponIcons.stock()
	var pistol := set.texture_for(&"pistol") as AtlasTexture
	_check(pistol != null and pistol.region.size.x > 0.0 and pistol.region.size.x <= 48.0, "a stock tag is a trimmed sprite")
	_check(pistol != null and pistol.region.size.x / pistol.region.size.y < 1.6, "the pistol sprite is a compact handgun, not the long-barrelled machine pistol cell")
	_check(set.texture_for(&"nonsense") == null and not set.has_icon(&"nonsense"), "an unknown id has no icon, so the caller draws the name")
	_check(set.texture_for(&"zz", &"shotgun") != null, "an unknown id falls back to its type tag")
	set.alias(&"sidearm", &"revolver")
	_check(set.texture_for(&"sidearm") == set.texture_for(&"revolver"), "an alias draws what its target draws")
	var plain := GradientTexture2D.new()
	set.override(&"sidearm", plain)
	_check(set.texture_for(&"sidearm") == plain, "an override beats the stock sprite")
	var mine := GradientTexture2D.new()
	set.override(&"sidearm", mine, &"retro")
	_check(set.texture_for(&"sidearm") == plain, "another profile's override is not used")
	set.profile = &"retro"
	_check(set.texture_for(&"sidearm") == mine, "the active profile's override wins over the shared one")
	set.profile = &""
	set.load_overrides({"knife": plain, "retro": {"pistol": mine}})
	_check(set.texture_for(&"knife") == plain, "a document's flat entry is a shared override")
	set.profile = &"retro"
	_check(set.texture_for(&"pistol") == mine, "a document's nested entry is that profile's")
	set.profile = &""
	set.flat = true
	set.flat_colour = Color(1.0, 0.5, 0.0)
	var flat := set.texture_for(&"smg")
	var image := flat.get_image()
	var lit := 0
	var other := 0
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.0:
				if absf(c.r - 1.0) < 0.01 and absf(c.g - 0.5) < 0.01 and c.b < 0.01:
					lit += 1
				else:
					other += 1
	_check(lit > 20 and other == 0, "flat redraws every opaque pixel in one colour")
	var canvas := Control.new()
	GSIconSet.pixel_perfect(canvas)
	_check(canvas.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "pixel_perfect sets nearest filtering")
	canvas.free()
	for tag: StringName in GSWeaponIcons.OWN_TAGS:
		var own := GSWeaponIcons.stock().texture_for(tag) as AtlasTexture
		_check(own != null and own.atlas.resource_path == GSWeaponIcons.OWN_SHEET and own.region.size.y >= 7.0 and own.region.size.x <= 48.0, "%s draws its own sprite" % tag)
	set.flat = false
	set.map_from(load(GSWeaponIcons.OWN_SHEET) as Texture2D, &"pistol", Vector2i(3, 0)).map(&"pistol", GSWeaponIcons.TAGS[&"pistol"])
	set.profile = &""
	_check((set.texture_for(&"pistol") as AtlasTexture).atlas.resource_path == GSWeaponIcons.SHEET, "map puts a key back on the set's own sheet")
	_check(GSWeaponIcons.TAGS.size() == 36 and GSWeaponIcons.stock().texture_for(&"rpg") != null and GSWeaponIcons.stock().texture_for(&"smoke_grenade") != null and GSWeaponIcons.stock().texture_for(&"grenade_launcher") != null and GSWeaponIcons.stock().texture_for(&"quad_launcher") != null and GSWeaponIcons.stock().texture_for(&"launcher") != null and GSWeaponIcons.stock().texture_for(&"scoped_bolt_steel") != null, "every stock tag is mapped")
	_done()
