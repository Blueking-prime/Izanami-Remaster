extends StaticBody2D

class_name TownDemonitarium

@export var collision_shape: CollisionShape2D

func main():
	Global.players.freeze(Party.FREEZE_TYPE.SHOP)
	Global.push_back_player(global_position, 20)
	var confirm: bool = await Global.show_confirmation_box('Go to Demonitarium?')
	if confirm:
		#await get_tree().create_timer(0.1).timeout
		Global.warp.call_deferred(get_parent(), Global.demonitarium_scene)
	else:
		Global.players.unfreeze(Party.FREEZE_TYPE.SHOP)
		get_parent().overlay.show()
