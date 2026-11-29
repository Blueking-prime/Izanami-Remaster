extends Town

@export var guard: NPC

func _post_south_tower():
	if not Checks.check_flags(['guard_not_fought']):
		guard.hide()
