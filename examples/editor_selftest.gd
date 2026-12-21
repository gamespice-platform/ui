extends Node
## The editor widgets: activity log states, roster filter and confirm, pick list.

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	var activity := GSActivityLog.new()
	add_child(activity)
	var first: int = activity.pending("kick bob")
	activity.pending("map dust")
	activity.resolve_oldest("needs 'kick'", true)
	_check(activity.entries()[0]["state"] == GSActivityLog.REFUSED and activity.entries()[0]["id"] == first, "oldest pending is refused first")
	_check(activity.entries()[0]["reason"] == "needs 'kick'", "the reason is kept")
	activity.clear()
	_check(activity.entries().size() == 1 and activity.count(GSActivityLog.PENDING) == 1, "clear keeps pending")
	activity.limit = 2
	activity.note("refused", true)
	activity.note("plain")
	activity.note("plain two")
	_check(activity.count(GSActivityLog.PENDING) == 1 and activity.entries().size() == 2, "the limit drops plain lines first")

	var roster := GSRosterList.new()
	add_child(roster)
	var got: Array = []
	roster.action.connect(func(id: String, row: Dictionary) -> void: got.append([id, row["name"]]))
	roster.set_actions([{"id": "kick", "label": "Kick", "danger": true}])
	roster.set_rows([{"id": 1, "name": "Alice", "ping": 30}, {"id": 2, "name": "Botty", "bot": true}])
	_check(roster.visible_rows().size() == 2, "both rows show")
	roster.set_filter("ali")
	_check(roster.visible_rows().size() == 1, "search narrows the rows")
	roster.press("kick", roster.visible_rows()[0], true)
	_check(got.is_empty(), "a danger action waits for a second click")
	roster.press("kick", roster.visible_rows()[0], true)
	_check(got == [["kick", "Alice"]], "the second click sends it")

	var pick := GSPickList.new()
	add_child(pick)
	var chosen: PackedStringArray = []
	pick.picked.connect(func(id: String) -> void: chosen.append(id))
	pick.set_choices(["dust", {"id": "nuke", "label": "Nuke"}])
	pick.select("nuke")
	_check(pick.selected() == "nuke" and pick.visible_ids().size() == 2, "a choice is selected")
	pick._on_submitted("zz")
	_check(pick.visible_ids().size() == 2 and chosen.size() == 2, "enter picks")

	print("editor selftest: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
