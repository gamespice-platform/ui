extends GSScoreStrip
## A score strip handed the same scores and clock every frame, as prop-hunt and murder-mystery do, timed in its draw.
## Rounds of ROUND frames alternate between that and forcing a redraw after the hand-over (what show_scores did before
## it skipped the same scores). Prints `STRIP_BENCH skip_us_per_frame= redraw_us_per_frame= draw_us=` (medians of rounds;
## draw_us is one full strip draw, its plates and outlined words). Args after `--`: --rounds N (default 10).

const ROUND := 60

var _rounds := 10
var _frame := 0
var _spent := 0
var _draws := 0
var _skip := PackedFloat64Array()
var _redraw := PackedFloat64Array()
var _draw_us := PackedFloat64Array()


func _ready() -> void:
	size = Vector2(1280, 94)
	var args := OS.get_cmdline_user_args()
	var at := args.find("--rounds")
	if at >= 0 and at + 1 < args.size():
		_rounds = args[at + 1].to_int()


func _process(delta: float) -> void:
	super(delta)
	var round_no := _frame / ROUND
	if _frame % ROUND == 0 and _frame > 0:
		var per := float(_spent) / ROUND
		# Round 0 warms up; odd rounds force the redraw.
		if round_no - 1 > 0:
			(_redraw if (round_no - 1) % 2 == 1 else _skip).append(per)
		if _draws > 0:
			_draw_us.append(float(_spent) / _draws)
		_spent = 0
		_draws = 0
	if round_no > _rounds:
		_finish()
		return
	_frame += 1
	var t0 := Time.get_ticks_usec()
	show_clock(GSScoreStrip.clock_text(95.0), false, "until props win", "Maple Grove School")
	show_scores(4, 6, "PROPS LEFT", "HUNTERS", Color(0.22, 0.5, 0.95), Color(0.9, 0.24, 0.32))
	if round_no % 2 == 1:
		queue_redraw()
	_spent += Time.get_ticks_usec() - t0


func _finish() -> void:
	_skip.sort()
	_redraw.sort()
	_draw_us.sort()
	print("STRIP_BENCH skip_us_per_frame=", snappedf(_skip[_skip.size() / 2], 0.01),
		" redraw_us_per_frame=", snappedf(_redraw[_redraw.size() / 2], 0.01),
		" draw_us=", snappedf(_draw_us[_draw_us.size() / 2], 0.01))
	get_tree().quit()


func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	super()
	_spent += Time.get_ticks_usec() - t0
	_draws += 1
