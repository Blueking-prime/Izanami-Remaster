extends Dungeon

@export var boss: NPC

@export var final_fights: Dictionary [Flags.ENDINGS, EnemySet]

func _post_north_tower():
	if Checks.get_flag('ending') and not Checks.check_flags(['post_final_battle']):
		boss.battles[Checks.state] = final_fights[Checks.ending].enemies
