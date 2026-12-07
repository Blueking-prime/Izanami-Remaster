extends Node2D

class_name TownDungeon

@export var dungeon_data: DungeonData

var dungeon: Dungeon
var cur_layout: int
var _floor: int

func main():
	Global.players.freeze(Party.FREEZE_TYPE.SHOP)
	Global.exit_button.show()

	if not Global.exit_signal.is_connected(_on_exit_button_pressed): Global.exit_signal.connect(_on_exit_button_pressed)

	var choices := []
	if not Checks.dungeon_levels.has(dungeon_data.dungeon_title.to_lower()):
		Checks.dungeon_levels[dungeon_data.dungeon_title.to_lower()] = 1

	for i in mini(Checks.dungeon_levels[dungeon_data.dungeon_title.to_lower()], dungeon_data.no_of_floors - 1):
		choices.append(str(i + 1))

	_floor = await Global.show_text_choice('System', 'Select dungeon floor', choices)

	cur_layout = dungeon_data.get_layout(_floor)

	var confirm: bool = await Global.show_confirmation_box("Confirm: ")

	if confirm:
		Global.players.freeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
		await LoadingScreen.show()
		if dungeon_data.dungeon_fixed[cur_layout]:
			dungeon = dungeon_data.dungeon_fixed_layouts[cur_layout].instantiate()
		else:
			dungeon = Global.dungeon_scene.instantiate()
		load_dungeon()
		get_parent().queue_free()
	else :
		_on_exit_button_pressed()

func load_dungeon():
	dungeon.town = get_parent().name
	dungeon.cur_floor = _floor
	dungeon.dungeon_data = dungeon_data
	get_parent().disconnect_signals()
	get_parent().remove_players()
	dungeon.add_players()
	get_parent().add_sibling(dungeon)
	get_tree().current_scene = dungeon
	dungeon.connect_signals()

func _on_exit_button_pressed():
	if is_instance_valid(Global.text_box):
		Global.text_box.queue_free()
	Global.exit_signal.disconnect(_on_exit_button_pressed)
	Global.exit_button.hide()
	Global.players.unfreeze(Party.FREEZE_TYPE.SHOP)
	get_parent().overlay.show()
