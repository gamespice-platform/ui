@tool
class_name GSFireModeIndicator
extends GSHudPiece

## The fire modes the held gun offers: "A" auto, one bullet semi, three burst; selected lit, others dim.
## A gun with one mode draws nothing. The host feeds it from `GSWeaponArsenal.fire_modes_available()`
## and `fire_mode()` (this addon does not depend on GameSpice Weapon).

const AUTO := &"auto"
const SEMI := &"semi"
const BURST := &"burst"

## Order the modes are drawn in, whatever order the gun lists them.
const ORDER: Array[StringName] = [AUTO, SEMI, BURST]

@export var cell_width: float = 44.0
@export var cell_height: float = 26.0

## Modes on offer, as [constant AUTO], [constant SEMI], [constant BURST].
var available: Array[StringName] = []
var active: StringName = &""


## Shows [param p_available] with [param p_active] lit.
func show_modes(p_available: Array, p_active: StringName) -> void:
	var list: Array[StringName] = []
	for m in ORDER:
		if p_available.has(m):
			list.append(m)
	if list != available or p_active != active:
		available = list
		active = p_active
		queue_redraw()


func clear() -> void:
	show_modes([], &"")


func _shown() -> bool:
	return available.size() > 1


func footprint() -> Rect2:
	if not _shown():
		return Rect2()
	var w := cell_width * float(available.size())
	return Rect2(size.x - w, 0.0, w, cell_height)


## One round standing up: a case and a rounded tip.
func _bullet(cx: float, cy: float, col: Color) -> void:
	draw_rect(Rect2(cx - 2.5, cy - 1.0, 5.0, 8.0), col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 2.5, cy - 1.0), Vector2(cx - 1.5, cy - 5.0), Vector2(cx, cy - 7.0),
		Vector2(cx + 1.5, cy - 5.0), Vector2(cx + 2.5, cy - 1.0),
	]), col)


func describe() -> Dictionary:
	var d := super.describe()
	d["modes"] = available.duplicate()
	d["active"] = active
	return d
