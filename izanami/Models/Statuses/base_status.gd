extends Resource

class_name Status

@export var duration: int = 1
@export var elapsed: int
@export var delay: int = 0
@export var desc: String
@export var name: StringName
@export var icon: Texture2D = load("res://addons/godot_resource_groups/resource_group.svg")
@export var extra_prop: Variant

func _init() -> void:
	desc = name

func trigger(_victim: Base_Character):
	if delay > 0:
		delay -= 1
	else:
		elapsed += 1

	if is_instance_valid(_victim.statuses.status_effect_display):
		_victim.statuses.status_effect_display.update_info(_victim)
