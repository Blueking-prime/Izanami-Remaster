extends Location

class_name Town

@export var church: TownChurch
@export var smithy: TownSmithy
@export var apothecary: TownApothecary
@export var dungeon: TownDungeon
@export var demonitarium: TownDemonitarium
@export var slave_market: TownSlaveMarket
@export var palace: Node
@export var test: Node

var locations = ["Palace", "Church", "Smithy", "Apothecary", "Demonitorium", "Dungeon", "SlaveMarket", "CustomTrigger"]
var disable_entrance: bool = false

func set_scene_state():
	super.set_scene_state()
	_disable_hidden_buildings()

func _disable_hidden_buildings():
	for i in get_children():
		if i is StaticBody2D and i.name in locations:
			i.get_child(0).disabled = not i.visible

func _check_building(node: Variant):
	super._check_building(node)
	match node:
		church: await church.main()
		dungeon: await dungeon.main()
		smithy: await smithy.main()
		apothecary: await apothecary.main()
		demonitarium: await demonitarium.main()
		palace: await palace.main()
		slave_market: await slave_market.main()
		test: await test.main()

#func _input(event: InputEvent) -> void:
	#if event.is_action_pressed("ui_end"):
		#func_church()

func reset_from_battle():
	Global.players.freeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
	super.reset_from_battle()
	show()
	await LoadingScreen.hide()
	Global.players.unfreeze(Party.FREEZE_TYPE.SCENE_TRANSITION)


func handle_out_of_bounds():
	disable_entrance = true
	Global.players.leader.tilemap_position = (Vector2i(entrance) / TILEMAP_CELL_SIZE) # + (Vector2i.DOWN * 2)
	await get_tree().create_timer(3).timeout
	disable_entrance = false

func save() -> TownSaveData:
	var save_data: TownSaveData = TownSaveData.new()

	save_data.location = name
	save_data.apothecary_stock = apothecary.stock
	save_data.smithy_stock = smithy.stock

	return save_data

func load_data(data: TownSaveData):
	apothecary.stock = data.apothecary_stock
	smithy.stock = data.smithy_stock


func _on_entrance_body_entered(_body: Node2D) -> void:
	if disable_entrance: return

	Global.players.freeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
	if await Global.show_confirmation_box('Go to overworld?'):
		Global.push_back_player(entrance, Location.TILEMAP_CELL_SIZE * 2)
		go_to_overworld()
	else :
		Global.players.unfreeze(Party.FREEZE_TYPE.SCENE_TRANSITION)
