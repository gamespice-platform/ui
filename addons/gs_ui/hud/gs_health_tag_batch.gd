class_name GSHealthTagBatch
extends RefCounted

## Draws a crowd's [GSHealthTag]s in one native call. A game hands over each tag that shows with [method add], then calls
## [method flush] once a frame: every tag is put at its place, turned to the camera and drawn with its bar and its name, as
## [method GSHealthTag.face] and [method GSHealthTag.update] would. Client side, drawing only.

var _tags: Array[GSHealthTag] = []
var _places := PackedVector3Array()
var _fractions := PackedFloat64Array()
var _names := PackedStringArray()
var _friends := PackedByteArray()
var _drawn: Object = GSNativeHooks.make(&"GSSimHealthTag", "no name or health bar shows over a head")


## Queues [param tag], hung at [param at] in the world, for the next [method flush].
func add(tag: GSHealthTag, at: Vector3, fraction: float, player_name: String, friend: bool) -> void:
	_tags.append(tag)
	_places.append(at)
	_fractions.append(fraction)
	_names.append(player_name)
	_friends.append(int(friend))


## Draws the queued tags for [param camera], [param delta] seconds after the last call. Without a camera they stay as they were.
func flush(camera: Camera3D, delta: float) -> void:
	if camera != null and not _tags.is_empty() and _drawn != null:
		_drawn.call(&"present", _tags, _places, _fractions, _names, _friends, camera, delta)  # perf-lint: allow dynamic_call one native call draws the whole crowd
	_tags.clear()
	_places.clear()
	_fractions.clear()
	_names.clear()
	_friends.clear()
