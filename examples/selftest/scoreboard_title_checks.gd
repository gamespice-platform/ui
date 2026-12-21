extends "chat_modern_checks.gd"
## The scoreboard screen's title, as [member GSUiTheme.title_bar] asks for it.


func _check_title_bar(board: GSScoreboardScreen) -> void:
	_check(board._title.uppercase and board._count.visible and board._count.text == "2 players",
		"the console look heads it with a title bar and a player count")
	board.look = GSUiTheme.dark()
	board.refresh()
	_check(not board._title.uppercase and not board._count.visible
		and board._title.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER,
		"a theme without title_bar keeps the centred line")
	board.look = null
	board.refresh()
