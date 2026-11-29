extends Town

@export var yuan_dao_npcs: Node2D
@export var demonkin_npcs: Node2D

func _post_south_tower():
	if Checks.check_flags(['yuan_dao_side']):
		demonkin_npcs.hide()
	elif Checks.check_flags(['dragonkin_side']):
		yuan_dao_npcs.hide()
