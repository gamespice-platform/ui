class_name GSIconSet
extends GSSimIconSet

## Icons by id or type tag, drawn from sprite sheets, with per-profile overrides.

## A tag (`pistol`, `shotgun`) the stock sheet answers when an id has no icon of its own.
var _cells: Dictionary = {}
## Keys whose cell is cut from a sheet other than [member _sheet].
var _own_sheets: Dictionary[StringName, Texture2D] = {}
var _sheet: Texture2D
var _cell_size := Vector2i(48, 24)
var _by_id: Dictionary = {}
var _overrides: Dictionary = {}
var _cache: Dictionary = {}
var _flat_cache: Dictionary = {}

## Profile whose overrides win over the shared ones; empty is none.
var profile: StringName = &""
## Draw every icon as a flat silhouette in [member flat_colour] instead of the sheet's own pixels.
var flat := false
var flat_colour := Color.WHITE


## Uses [param sheet] cut into [param cell_size] cells; [method map] names cells by column and row.
func use_sheet(sheet: Texture2D, cell_size: Vector2i) -> GSIconSet:
	_sheet = sheet
	_cell_size = cell_size
	_cache.clear()
	_flat_cache.clear()
	return self


## [param key] (an id or a tag) is the sprite in cell [param cell] (column, row).
func map(key: StringName, cell: Vector2i) -> GSIconSet:
	_own_sheets.erase(key)
	_cells[key] = cell
	_cache.erase(key)
	_flat_cache.erase(key)
	return self


## As [method map], with [param cell] cut from [param sheet] instead of the set's own (the same cell size).
func map_from(sheet: Texture2D, key: StringName, cell: Vector2i) -> GSIconSet:
	map(key, cell)
	if sheet != null:
		_own_sheets[key] = sheet
	return self


## Weapon [param id] is drawn as whatever [param key] draws (another id or a tag).
func alias(id: StringName, key: StringName) -> GSIconSet:
	_by_id[id] = key
	return self


## [param id]'s icon is [param source] (a Texture2D or a resource path), for [param for_profile] only when given.
func override(id: StringName, source: Variant, for_profile: StringName = &"") -> void:
	_overrides[[for_profile, id]] = source
	_flat_cache.erase(id)


## Overrides from a document: `{id: path}` shared, or `{profile: {id: path}}` when a value is a Dictionary.
func load_overrides(doc: Dictionary) -> void:
	for key in doc:
		var value: Variant = doc[key]
		if value is Dictionary:
			for id in value:
				override(StringName(str(id)), value[id], StringName(str(key)))
		else:
			override(StringName(str(key)), value)


func has_icon(id: StringName, tag: StringName = &"") -> bool:
	return texture_for(id, tag) != null


## Pixel art blurs under the default filter; call this on whatever draws these icons.
static func pixel_perfect(canvas: CanvasItem) -> void:
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func describe() -> String:
	return "GSIconSet(%d sprites, %d aliases, %d overrides, profile=%s, flat=%s)" % [
		_cells.size(), _by_id.size(), _overrides.size(), profile, flat]
