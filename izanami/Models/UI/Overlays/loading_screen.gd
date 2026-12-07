extends Node

@export var canvas_layer: CanvasLayer
@export var animation_player: AnimationPlayer

func show():
	if canvas_layer.visible: return

	if is_instance_valid(Global.players): Global.players.freeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
	canvas_layer.show()
	animation_player.play("fade_to_black")
	await animation_player.animation_finished

func hide():
	if not canvas_layer.visible: return

	if is_instance_valid(Global.players): Global.players.unfreeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
	animation_player.play("fade_out")
	await animation_player.animation_finished
	canvas_layer.hide()
