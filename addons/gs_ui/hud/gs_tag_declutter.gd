class_name GSTagDeclutter
extends RefCounted

## Keeps the [GSHealthTag]s of a crowd off each other: of tags that overlap on screen only the first is drawn, an enemy's before a team-mate's,
## then the nearest; the rest fade out until they have room. A game asks [method due] each frame and, when it answers true, hands over
## the tags with [method add] and calls [method sweep]. Client side, drawing only.

## Seconds between sweeps: the fade hides the wait, and a sweep costs script time.
const EVERY_SEC := 0.1
## A tag that is shown keeps its place until another overlaps it by this part of its size, and one that is hidden needs this much
## room to spare, so two tags side by side do not blink.
const SLACK := 0.1
## A shown tag ranks as if it were this much nearer: two players at one distance do not trade places.
const HOLD := 0.9
## Added to a team-mate's rank, millimetres: behind every enemy.
const FRIEND_RANK := 1 << 24
const INDEX_BITS := 10
## GameSpice Sim's sweep, found by name; without it [method _sweep_script] runs.
const SWEEP_CLASS := &"GSSimTagDeclutter"

## Off: the script sweeps (the parity suite).
static var native := true

## Off shows every tag again.
var enabled: bool = true
var _wait: float = 0.0
var _tags: Array[GSHealthTag] = []
var _boxes: Array[Rect2] = []
var _order := PackedInt64Array()
var _kept: Array[Rect2] = []
## The native sweep; null without the library, or for a subclass of this script.
var _sweeper: Object = null
## Whether every tag since the last sweep has the stock script: a subclass may measure its box its own way.
var _stock: bool = true


func _init() -> void:
	if get_script() == GSTagDeclutter and ClassDB.class_exists(SWEEP_CLASS):
		_sweeper = ClassDB.instantiate(SWEEP_CLASS)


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
		_stock = _stock and tag.get_script() == GSHealthTag


## Shows and hides the tags added since the last sweep, as [param camera] sees them.
func sweep(camera: Camera3D) -> void:
	var focal := camera.get_camera_projection().y.y if camera != null else 0.0
	var view := camera.get_camera_transform().affine_inverse() if camera != null else Transform3D.IDENTITY
	if native and _stock and _sweeper != null:
		_sweeper.call(&"sweep", _tags, view, focal, enabled and camera != null, GSHealthTag.screen_max)  # perf-lint: allow dynamic_call optional native class, once a sweep
	else:
		_sweep_script(view, focal, enabled and camera != null)
	_tags.clear()
	_stock = true


# native-twin: GSSimTagDeclutter.sweep
func _sweep_script(view: Transform3D, focal: float, ranked: bool) -> void:
	_order.clear()
	_boxes.clear()
	_kept.clear()
	for i: int in _tags.size():
		var tag := _tags[i]
		tag.sync_screen_max()
		var local := view * tag.global_position
		_boxes.append(tag.screen_box(local, focal))
		if not ranked or local.z >= 0.0:
			tag.declutter(false)
			continue
		var rank := int(-local.z * (1.0 if tag.cluttered else HOLD) * 1000.0) + (FRIEND_RANK if tag.is_friend() else 0)
		_order.append(rank << INDEX_BITS | i)
	_order.sort()
	for key: int in _order:
		var at := key & ((1 << INDEX_BITS) - 1)
		var tag := _tags[at]
		var box := _boxes[at]
		var slack := box.size * (SLACK if tag.cluttered else -SLACK) * 0.5
		var tested := box.grow_individual(slack.x, slack.y, slack.x, slack.y)
		var hide := false
		for kept: Rect2 in _kept:
			if kept.intersects(tested):
				hide = true
				break
		tag.declutter(hide)
		if not hide:
			_kept.append(box)
