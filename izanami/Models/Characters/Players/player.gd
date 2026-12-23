extends Base_Character

class_name Player

## CHILD NODES
@export var gear: PlayerGear
@export var detector: PlayerDetector
@export var listener: AudioListener2D
@export var light: PointLight2D

@export var skill_menu: Options
@export var item_menu: Options

## DYNAMIC PROPERTIES
@export var max_sp: int:
	get():
		var _max_sp = (stats['AGI'] + stats['END']) + (lvl * 5) + 30
		if _max_sp > 0:
			return _max_sp
		else:
			return 1

@export var sp: int:
	set(value):
		if value > max_sp: value = max_sp
		sp = value
		sp_signal.emit((float(sp) / max_sp) * 100, str(sp, ' / ', max_sp))

@export var level_up_xp: int:
	get():
		if lvl < level_cap:
			return 10 * (2 ** lvl)
		else:
			return 0

## STATIC PROPERTIES
@export var xp: int = 0
@export var mag: int = 0

## CONSTANTS
const SP_RESTORE_FRACTION: float = 0.05
const SPRINT_FACTOR: float = 2
@export var level_cap: int = 60
@export var speed: int = 50
@export var cost: int = 100
@export var classname: StringName
@export var lock: bool = false

signal player_moved
## STATES
var freeze_movement: bool = false:
	set(arg):
		freeze_movement = arg
		if arg:
			velocity = Vector2.ZERO
var sprint: bool = false

func load_character():
	ally = 1
	for i in lvl:
		_increase_stats()
	gear.load_stock()
	super.load_character()
	sp = max_sp
	_display_skills()
	_display_items()

func _get_maxhp_value(_value: int = 1) -> int:
	var _max_hp = (stats['END'] * 10) + (stats['WIS'] * 3) + (lvl * 15)
	if _max_hp > 0:
		return _max_hp
	else:
		return 1


func _physics_process(delta: float) -> void:
	if is_instance_valid(Global.players) and self != Global.players.leader: return

	#if freeze_movement and Input.get_vector('left', 'right', 'up', 'down').length():
		#print(Global.players.frozen)
	if not freeze_movement:
		var direction = Vector2()
		direction = Input.get_vector('left', 'right', 'up', 'down')


		if direction.length():
			velocity = direction * speed * delta * 1000
			if Input.is_action_pressed('sprint_key') and sprint:
				velocity *= SPRINT_FACTOR
			player_moved.emit()
		else:
			velocity.x = move_toward(velocity.x, 0, speed)
			velocity.y = move_toward(velocity.y, 0, speed)

		get_real_velocity()
		move_and_slide()

	super._physics_process(delta)

## MODIFY PROPERTIES
func update_stats():
	var current_max = [max_hp, max_sp]

	super.update_stats()

	for i in stats:
		stats[i] = base_stats[i] + $Gear.stats[i]

	update_derived_stats(current_max)

func update_derived_stats(current_max: Array):
	hp = int((float(hp)/current_max[0]) * max_hp)
	sp = int((float(sp)/current_max[1]) * max_sp)

func level_up(value):
	xp += value
	Global.print_to_log(character_name + " gained " + str(xp) + "EXP")

	if xp < level_up_xp or not level_up_xp:
		return

	while xp > level_up_xp and level_up_xp:
		if lvl >= level_cap:
			return

		Global.print_to_log(character_name + " leveled up!")

		xp -= level_up_xp
		lvl += 1

		_increase_stats()

		update_stats()
	skills.update_skills()
	_display_skills()

func _increase_stats():
	for i in level_stats:
		base_stats[i] += 1

	for i in Global.rand_spread(additional_stat_chance, 99):
		base_stats[base_stats.keys().pick_random()] += 1

func restore(value: float):
	sp += value

	if sp >= 0:
		statuses.exhausted = false
		for i in statuses.status_effects.duplicate():
			if i.name == 'ExExhaust': statuses.remove_status(i)

	Global.print_to_log(' %s restored %f SP' % [character_name, value])

func guard():
	super.guard()
	restore(max_sp * SP_RESTORE_FRACTION)

func ability_flags():
	if Checks.check_flags(['sprint_unlocked']):
		sprint = true

## CHILD NODE FUNCTIONS
### SP
func consume_sp(value: float) -> bool:
	if value == 0: return true

	if sp <= 0:
		Global.print_to_log('Out of SP')
		return false
	sp -= value
	return true


### SKILLS
func _display_skills():
	skill_menu.clear()
	for i in get_skills():
		skill_menu.add_item(i.name, [str(i.cost)])

func show_skill_menu(menu: Options):
	skill_menu = menu
	skill_menu.show()
	if not skill_menu.item_selected.is_connected(_on_skill_list_selected): skill_menu.item_selected.connect(_on_skill_list_selected)
	_display_skills()
	skill_menu.grab_focus()

func _on_skill_list_selected(index: int) -> void:
	Global.show_description(get_skill_by_id(index))
	Global.description_box.size_flags_stretch_ratio = 2


### ITEMS
func _display_items():
	item_menu.clear()
	var _items = get_items()
	for i in _items:
		item_menu.add_item(i, [str(len(_items[i]))])

func show_item_menu(menu: Options):
	item_menu = menu
	item_menu.show()
	if not item_menu.item_selected.is_connected(_on_item_list_selected): item_menu.item_selected.connect(_on_item_list_selected)
	_display_items()
	item_menu.grab_focus()

func use_item(item: Item, _target):
	super.use_item(item, _target)
	_display_items()

func _on_item_list_selected(index: int) -> void:
	Global.show_description(items.get_item(item_menu.get_item_text(index)))
	Global.description_box.size_flags_stretch_ratio = 2


### UI DISPLAYS
func assign_ui_element_to_character(ui_object: Control):
	super.assign_ui_element_to_character(ui_object)

	if 'lvl_tag' in ui_object and is_instance_valid(ui_object.lvl_tag):
		ui_object.lvl_tag.text = 'Lv ' + str(lvl)

	if 'sp_bar' in ui_object and is_instance_valid(ui_object.sp_bar):
		ui_object.sp_bar.value = (float(sp) / max_sp) * 100
		ui_object.sp_bar_text.text = str(sp, ' / ', max_sp)
		if not sp_signal.is_connected(ui_object._update_sp_bar): sp_signal.connect(ui_object._update_sp_bar)

	if 'xp_bar' in ui_object and is_instance_valid(ui_object.xp_bar):
		ui_object.xp_bar.value = (float(xp) / level_up_xp) * 100
		ui_object.xp_bar_text.text = str(xp, ' / ', level_up_xp)

func reset_menu():
	item_menu.clear()
	skill_menu.clear()
	if is_instance_valid(skill_menu) and skill_menu.item_selected.is_connected(_on_skill_list_selected): skill_menu.item_selected.disconnect(_on_skill_list_selected)
	if is_instance_valid(item_menu) and item_menu.item_selected.is_connected(_on_item_list_selected): item_menu.item_selected.disconnect(_on_item_list_selected)
	if is_instance_valid(Global.description_box):
		Global.description_box.queue_free()

func die():
	Global.print_to_log(character_name + ' has fallen')
	super.die()

func save() -> CharacterSaveData:
	var save_data: PlayerSaveData = PlayerSaveData.new()

	save_data.character_name = character_name
	save_data.classname = classname

	save_data.lvl = lvl
	save_data.alive = alive
	save_data.lock = lock

	save_data.hp = hp
	save_data.sp = sp
	save_data.xp = xp

	save_data.gear = gear.save()
	save_data.skills = skills.save()

	save_data.base_stats = base_stats.duplicate()

	return save_data

func load_data(data: CharacterSaveData):
	data = data as PlayerSaveData

	lvl = data.lvl
	xp = data.xp

	alive = data.alive
	lock = data.lock

	items.item_group = null
	gear.player_gear_data = data.gear
	skills._all_skills = data.skills

	character_name = data.character_name

	base_stats = data.base_stats.duplicate()
	update_stats()

	hp = data.hp
	sp = data.sp

	ability_flags()

#func _on_detector_object_hit(object_type: Variant) -> void:
	#Global.print_to_log(object_type, ' hit')
	#emit_signal('object_hit', object_type)
