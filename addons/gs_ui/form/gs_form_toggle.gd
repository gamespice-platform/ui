class_name GSFormToggle
extends GSSimFormToggleNode

## A pill switch whose knob slides; clicks, touch, Enter and Space all flip it.

signal toggled(on: bool)

var tokens: GSFormTokens = GSFormTokens.new()
var pressed := false
## 0 (off) to 1 (on); the knob and colour follow it.
var t := 0.0:
	set(v):
		t = v
		queue_redraw()
var _hover := false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: _hover = true; queue_redraw())
	mouse_exited.connect(func() -> void: _hover = false; queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _get_minimum_size() -> Vector2:
	return Vector2(tokens.px(46.0), tokens.px(26.0 if not tokens.touch else 30.0))


## Sets the state without emitting; [param animated] slides the knob.
func set_pressed_no_signal(on: bool, animated: bool = false) -> void:
	pressed = on
	if animated:
		tokens.go(self, self, "t", 1.0 if on else 0.0, 0.16)
	else:
		t = 1.0 if on else 0.0


func flip() -> void:
	pressed = not pressed
	tokens.go(self, self, "t", 1.0 if pressed else 0.0, 0.16)
	toggled.emit(pressed)
