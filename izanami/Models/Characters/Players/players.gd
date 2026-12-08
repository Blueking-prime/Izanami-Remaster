extends Node2D

class_name Party

@export var action_menu: Control
@export var skill_panel: Control
@export var source: String
@export var battle_sprite_scene: PackedScene
@export var player_section: Control
@export var player_scene: PackedScene
@export var camera: Camera2D

@export var gold: int
@export var mag: int
@export var dungeon_level: int = 0
const MAX_PARTY_SIZE: int = 4

@export var inventory: Inventory

var party: Array = []
var leader: Player
var index: int = 0

enum FREEZE_TYPE {
	UNFROZEN,
	MENU,
	SHOP,
	CUTSCENE,
	SCENE_TRANSITION
}

var frozen: FREEZE_TYPE
var chased: bool = false

var party_panels: Dictionary = {}
var stored_pos: Vector2

signal dead
#var sprites: Array = []

#func _input(event: InputEvent) -> void:
	#if event.is_action_pressed('freecam_key'):
		#if frozen:
			#unfreeze()
		#else:
			#freeze()

func _ready() -> void:
	load_party()
	#inventory.load_stock(inventory.item_group, false)
	#inventory.load_stock(inventory.gear_group, false)

func load_party():
	party = get_children().filter(func(x): if x is Player and is_instance_valid(x): return x)
	#sprites.clear()
	for i in party:
		## Store battle sprites in array to recall
		#sprites.append(i.battle_sprite)
		i.hide()
		i.detector.monitoring = false
		i.hitbox.disabled = true
		if not i.dead.is_connected(die): i.dead.connect(die)
		#i.listener.clear_current()

	#Checks if there are nodes in the party array, and then checks if there is no leader or if the current leader has been removed from the party
	if len(party) and (not leader or leader not in party):
		leader = party[0]

	if leader:
		leader.show()
		leader.detector.monitoring = true
		leader.hitbox.disabled = false
		leader.listener.make_current()
	#if camera: camera.init_camera()

func switch_leader(_index: int):
	if party[_index] == leader: return

	#for i in leader.detector.get_signal_list():
		#for j in leader.detector.get_signal_connection_list(i.name):
			#print(leader.character_name, j)
	#for i in leader.get_signal_list():
		#for j in leader.get_signal_connection_list(i.name):
			#print(leader.character_name, j)

	var old_leader = leader
	leader = party[_index]

	# Transfer signal connections on old leader to new leader
	for i in old_leader.get_signal_list():
		if i in party[_index].get_signal_list(): continue

		for j in old_leader.get_signal_connection_list(i.name):
			old_leader.disconnect(i.name, j.callable)
			party[_index].connect(i.name, j.callable, j.flags)

	# Transfer signal connections on old leader's detector to new leader
	for i in old_leader.detector.get_signal_list():
		if i in party[_index].detector.get_signal_list(): continue

		for j in old_leader.detector.get_signal_connection_list(i.name):
			old_leader.detector.disconnect(i.name, j.callable)
			party[_index].detector.connect(i.name, j.callable, j.flags)

	#for i in leader.detector.get_signal_list():
		#for j in leader.detector.get_signal_connection_list(i.name):
			#print(leader.character_name, j)
	#for i in leader.get_signal_list():
		#for j in leader.get_signal_connection_list(i.name):
			#print(leader.character_name, j)

	leader.global_position = old_leader.global_position
	old_leader.global_position += Vector2.ONE * 20

	load_party()

func is_party_full() -> bool:
	if party.size() < MAX_PARTY_SIZE:
		return false
	else:
		return true

func add_to_party(player: Player):
	if is_party_full(): return

	add_child(player)
	#player.global_position.x += 20 * len(party) # Offset the player to prevent overlap
	load_party()
	player.gear.load_stock()

func remove_from_party(player: Player):
	if player.lock:
		print("Can't remove, Locked party Member")
		return
	if len(party) < 2:
		print("Can't remove, party too small")
		return

	if player == leader:
		if player == party[0]:
			switch_leader(1)
		else:
			switch_leader(0)

	player.gear.unequip_gear('head')
	player.gear.unequip_gear('weapon')
	player.gear.unequip_gear('body')
	remove_child(player)
	load_party()
	player.gear.inventory = null

func warp_players(area: WarpPoint):
	freeze(FREEZE_TYPE.SCENE_TRANSITION)
	var confirm = await Global.show_confirmation_box("Go to %s" % [area.destination])
	if confirm:
		Global.warp(get_tree().current_scene, Global.town_scenes[area.destination])
	else :
		unfreeze(FREEZE_TYPE.SCENE_TRANSITION)

func clear_party(exceptions: Array = []):
	for i in party:
		if i not in exceptions:
			remove_from_party(i)

## BATTLE SCENE
func battle_collision():
	freeze(FREEZE_TYPE.SCENE_TRANSITION)
	leader.hitbox.set_deferred('disabled', true)
	leader.detector.set_deferred('monitoring', false)
	leader.detector.set_deferred('monitorable', false)

func reset_battle_collision():
	leader.hitbox.set_deferred('disabled', false)
	leader.detector.set_deferred('monitoring', true)
	leader.detector.set_deferred('monitorable', true)


func battle_setup():
	stored_pos = leader.position
	#z_index += 1

	#for i in party:
		#i.show()
		#i.battle_display()

	freeze(FREEZE_TYPE.SCENE_TRANSITION)

	place_menu()
	place_characters_in_battle()

func battle_reset():
	for i in party:
		i.alive = true
		i.perma_dead = false
		if i.hp < 1:
			i.hp = 1

	leader.position = stored_pos
	#z_index -= 1

	for i in party:
		i.dungeon_display()
		i.hide()
		i.statuses.clear_status_all()

	unfreeze(FREEZE_TYPE.SCENE_TRANSITION)

	revert_menu()

	#var valid_sprites := []
	#for i in sprites:
		#if is_instance_valid(i):
			#valid_sprites.append(i)
##
	#sprites = valid_sprites
	##print(sprites)

	revert_sprites()

	leader.show()

func die():
	if party.all(func(x): return not x.alive):
		freeze(FREEZE_TYPE.SCENE_TRANSITION)
		dead.emit()

		Global.players = null
		queue_free()

func place_characters_in_battle():
	for i in party:
		var sprite: BattleSprite = battle_sprite_scene.instantiate()

		i.assign_ui_element_to_character(sprite)

		player_section.add_child(sprite)

		i.battle_display()

func revert_sprites():
	for i in party:
		i.reset_ui_elements()
		#party[i].battle_sprite = sprites[i]
		#party[i].pointer = sprites[i].pointer
		#party[i].indicator = sprites[i].indicator

func place_menu():
	for i in party:
		party_panels.get_or_add(i, [i.item_menu, i.skill_menu])
		#i.item_menu = skill_panel
		#i.skill_menu = skill_panel

func revert_menu():
	for i in party:
		if party_panels.has(i):
			i.item_menu = party_panels[i][0]
			i.skill_menu = party_panels[i][1]

func place_ui():
	pass

func _scale_xp_to_lvl(xp: int, enemy_lvl: int) -> int:
	var diff = clampf(enemy_lvl - avg_player_lvl(), -15, 15)
	if diff > 0:
		xp *= 1 + diff
	else:
		xp /= 1 + abs(diff)
	return xp

func level_up(xp: int, results: ResultsScreen = null):
	xp /= party.size()
	var _lvl: Array[int] = [0, 0]
	var _stats: Array[Dictionary] = [{}, {}]
	for i in party:
		_lvl[0] = i.lvl
		_stats[0] = i.base_stats.duplicate()
		await i.level_up(xp)
		_lvl[1] = i.lvl
		_stats[1] = i.base_stats.duplicate()

		if _lvl[1] > _lvl[0] and is_instance_valid(results):
			results.spawn_results(i.name, _lvl, _stats)

func avg_player_lvl() -> float:
	return party.reduce(func (acc: int, y): return acc + y.lvl, 0) / party.size()

# MOVEMENT HANDLING
func freeze(freeze_type: FREEZE_TYPE):
	frozen = freeze_type
	for i in party:
		i.freeze_movement = true

func unfreeze(freeze_type: FREEZE_TYPE):
	if frozen != freeze_type: return

	frozen = FREEZE_TYPE.UNFROZEN
	for i in party:
		i.freeze_movement = false

# SAVING AND LOADING
func save() -> PartySaveData:
	var save_data = PartySaveData.new()

	save_data.dungeon_level = dungeon_level
	save_data.gold = gold
	save_data.mag = mag
	save_data.inventory_data = inventory.save_stock()

	save_data.position = leader.position

	for i in party:
		save_data.players.append(i.save())

	return save_data

func load_state(save_data: PartySaveData):
	dungeon_level = save_data.dungeon_level
	gold = save_data.gold
	mag = save_data.mag

	inventory.load_stock(save_data.inventory_data)


	for i in party:
		remove_child(i)
		i.queue_free()

	for i in save_data.players:
		var player: Player
		if i.character_name in Global.playable_npcs:
			player = Global.load_packed_scene(i.character_name, 'NPC')
		else:
			player = Global.load_packed_scene(i.classname, 'Class')
		#player.gear.player_gear_data = null
		#player.items.item_group = null
		add_to_party(player)
		player.load_data(i)
		#player.freeze_movement = true
		#party[i].load_data(save_data.players[i])

	load_party()
	leader.position = save_data.position
