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

## Off shows every tag again.
var enabled: bool = true
var _wait: float = 0.0
var _tags: Array[GSHealthTag] = []
var _boxes: Array[Rect2] = []
var _order := PackedInt64Array()
var _kept: Array[Rect2] = []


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
# hot-script: EVERY_SEC apart, over the tags on screen.
func sweep(camera: Camera3D) -> void:
	_order.clear()
	_boxes.clear()
	_kept.clear()
	var focal := camera.get_camera_projection().y.y if camera != null else 0.0
	var view := camera.get_camera_transform().affine_inverse() if camera != null else Transform3D.IDENTITY
	for i: int in _tags.size():
		var tag := _tags[i]
		tag.sync_screen_max()
		var local := view * tag.global_position
		_boxes.append(tag.screen_box(local, focal))
		if not enabled or camera == null or local.z >= 0.0:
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
	_tags.clear()
