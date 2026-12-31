@tool
class_name GSHitMarker
extends GSHudPiece

## Four ticks round the middle of this control: white on a hit, warm on a headshot, larger
## and in the theme's `low` colour on a kill, with a short pop outward as it appears and a
## fade. Placed full-rect over the HUD, so the middle is the crosshair's.
##
## [b]Flash it only for a hit the server confirmed.[/b] A marker drawn from the local
## prediction says "hit" for shots the server then refused, and a player learns to
## distrust it in a minute; the host calls [method flash] from the confirmation.
##
## A later non-lethal hit does not turn a fresh kill marker white: a shotgun's pellets land
## after the lethal one in the same burst, and the kill is the news.

@export_range(0.05, 2.0, 0.01) var hit_sec: float = 0.28
@export_range(0.05, 2.0, 0.01) var kill_sec: float = 0.6
## Transparent (the default) takes the theme: text for a hit, highlight for a headshot.
@export var hit_colour: Color = Color(0, 0, 0, 0)
@export var headshot_colour: Color = Color(0, 0, 0, 0)

var age: float = 99.0
var life: float = 0.28
var kill: bool = false
var headshot: bool = false


func _init() -> void:
	super()
	# The middle of the screen is never under a ballot's column, and this control's rect is
	# the whole HUD, which always is.
	cover_mode = CoverMode.IGNORE


## 1 when it has just flashed, 0 when it is gone.
func alpha() -> float:
	return clampf(1.0 - age / life, 0.0, 1.0)


func flash(p_kill: bool = false, p_headshot: bool = false) -> void:
	_flash_marker(p_kill, p_headshot)


func advance(delta: float) -> void:
	_advance_marker(delta)


func footprint() -> Rect2:
	if alpha() <= 0.0:
		return Rect2()
	var reach := 9.0 + 16.0 + 14.0
	return Rect2(size * 0.5 - Vector2(reach, reach), Vector2(reach, reach) * 2.0)


func describe() -> Dictionary:
	var out := super()
	out.merge({"alpha": alpha(), "kill": kill, "headshot": headshot})
	return out
