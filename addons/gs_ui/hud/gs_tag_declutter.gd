class_name GSTagDeclutter
extends RefCounted

## Keeps the [GSHealthTag]s of a crowd off each other: of tags that overlap on screen only the first is drawn, an enemy's before a team-mate's,
## then the nearest; the rest fade out until they have room. A game asks [method due] each frame and, when it answers true, hands over
## the tags with [method add] and calls [method sweep]. Client side, drawing only.

## Seconds between sweeps: the fade hides the wait.
const EVERY_SEC := 0.1
## Tags one sweep can hold, in bits; the native sweep's own number.
const INDEX_BITS := 10
## GameSpice Sim's sweep. A shown tag gives way only to a real overlap and a hidden one waits for room to spare, so two
## tags side by side do not blink; every enemy ranks before a team-mate, then the nearer.
const SWEEP_CLASS := &"GSSimTagDeclutter"

## Off shows every tag again.
var enabled: bool = true
var _wait: float = 0.0
var _tags: Array[GSHealthTag] = []
var _sweeper: Object = GSNativeHooks.make(SWEEP_CLASS, "name tags cover each other")


## Whether it is time to sweep, [param delta] seconds after the last call.
func due(delta: float) -> bool:
	_wait -= delta
	if _wait > 0.0:
		return false
	_wait = EVERY_SEC
	return true


## Hands [param tag] to the next [method sweep]. Null and hidden tags are passed over.
func add(tag: GSHealthTag) -> void:
	if tag != null and tag.is_visible_in_tree() and _tags.size() < 1 << INDEX_BITS:
		_tags.append(tag)


## Shows and hides the tags added since the last sweep, as [param camera] sees them.
func sweep(camera: Camera3D) -> void:
	var focal := camera.get_camera_projection().y.y if camera != null else 0.0
	var view := camera.get_camera_transform().affine_inverse() if camera != null else Transform3D.IDENTITY
	if _sweeper != null:
		_sweeper.call(&"sweep", _tags, view, focal, enabled and camera != null, GSHealthTag.screen_max)  # perf-lint: allow dynamic_call one native call does the whole sweep
	_tags.clear()
