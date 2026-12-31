class_name GSFormSlider
extends GSSimFormSliderNode

## A rounded slider: drag, touch, arrow keys and gamepad d-pad; the knob grows while held or focused.

signal value_changed(v: float)

var tokens: GSFormTokens = GSFormTokens.new()
var min_value := 0.0
var max_value := 1.0
var step := 0.01
var value := 0.0
var lift := 0.0:
	set(v):
		lift = v
		queue_redraw()
var _drag := false
var _hover := false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: _hover = true; _refresh())
	mouse_exited.connect(func() -> void: _hover = false; _refresh())
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)


func _get_minimum_size() -> Vector2:
	return Vector2(tokens.px(80.0), tokens.px(26.0 if not tokens.touch else 34.0))


## Sets the value (snapped, clamped) without emitting.
func set_value_no_signal(v: float) -> void:
	value = _snap(v)
	queue_redraw()


func fraction() -> float:
	return 0.0 if max_value <= min_value else clampf((value - min_value) / (max_value - min_value), 0.0, 1.0)


func _snap(v: float) -> float:
	var s := snappedf(v - min_value, step) + min_value
	return clampf(snappedf(s, 0.0000001), min_value, max_value)


func _refresh() -> void:
	tokens.go(self, self, "lift", 1.0 if (_drag or has_focus() or _hover) else 0.0, 0.12)


func _set_from_x(x: float) -> void:
	var pad := _pad()
	var f := clampf((x - pad) / maxf(1.0, size.x - pad * 2.0), 0.0, 1.0)
	_commit(min_value + f * (max_value - min_value))


func _commit(v: float) -> void:
	var nv := _snap(v)
	if is_equal_approx(nv, value):
		return
	value = nv
	queue_redraw()
	value_changed.emit(value)


func _pad() -> float:
	return float(tokens.px(10.0))
