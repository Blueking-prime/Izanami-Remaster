class_name Enemy

extends Base_Character

@export var nav_agent: NavigationAgent2D
@export var path_switch_timer: Timer
@export var detector: EnemyDetector

@export var atk_lines: Array[String] = []
@export var speed: int
@export var freeze: bool = false

@export var gold: int = 1
@export var xp: int = 1
@export var loot: Array[Resource]

@export var heal_threshold: float = 0.8
@export var basic_attack_chance: float = 0.5

@export var map_size: Rect2i =  Rect2i(Vector2i.ZERO, Vector2(1000, 1000))

var revived: bool = false
var player: Player
var chase_player: bool = false
var target_position: Vector2

func  _ready() -> void:
	ally = -1
	super()
	if get_parent() is DungeonChunk:
		map_size = get_parent().rect
		map_size.position *= Location.TILEMAP_CELL_SIZE
		map_size.size *= Location.TILEMAP_CELL_SIZE
	_on_navigation_agent_2d_navigation_finished()

func _physics_process(delta: float) -> void:
	if freeze: return

	if not NavigationServer2D.map_get_iteration_id(nav_agent.get_navigation_map()): return

	if chase_player:
		if not Global.players.chased: Global.players.chased = true
		target_position = player.global_position

	nav_agent.target_position = target_position

	var direction = to_local(nav_agent.get_next_path_position()).normalized()

	var intended_velocity = direction * speed * delta * 1000
	nav_agent.set_velocity(intended_velocity)

	super._physics_process(delta)

func use_skill(skill: Skill, _target) -> bool:
	Global.print_to_log(atk_lines.pick_random())
	return super.use_skill(skill, _target)

func update_stats():
	for i in root_stats:
		base_stats[i] = lvl * root_stats[i]

	super.update_stats()

func trigger_revive() -> bool:
	if (not alive) and (not perma_dead) and (not revived):
		for i in get_skills():
			if i.name == 'Ressurection':
				use_skill(i, self)
				revived = true
				return true
	return false

func battle_ai(player_array: Array, enemy_array: Array):
	var skill: Skill = skills.basic_attack

	if get_skills().size() > 0 and not Global.rand_chance(basic_attack_chance):
		skill = get_skills().pick_random()

	var target_array = player_array.duplicate()

	if skill.type == 'Support':
		target_array = enemy_array.duplicate()

	if skill.aoe:
		use_skill(skill, target_array)
		await get_tree().create_timer(1).timeout


	else:
		target_array = target_array.filter(func (x): return x.alive)
		if target_array.is_empty():
			await get_tree().create_timer(1).timeout
			return
		# Filter hidden targets
		var targetable_array = target_array.filter(func (x): return x.statuses.targetable)
		if not targetable_array.is_empty():
			target_array = targetable_array

		var target_actor: Base_Character
		if skill.targetable:
			target_actor = target_array.pick_random()
		else:
			target_actor = self

		if skill is Heal_Skill:
			if hp < max_hp * heal_threshold:
				# heal self
				target_actor = self
			else:
				# heal lowest hp ally
				target_actor = target_array.reduce(func(a, b): return a if a.hp < b.hp else b)

		use_skill(skill, target_actor)
		await get_tree().create_timer(1).timeout

	Global.print_to_log('from ' + character_name)

func gold_drop() -> int:
	return gold

func xp_drop() -> int:
	return xp

func item_drop():
	if loot.is_empty():
		return null
	else:
		return loot.pick_random()

func _on_navigation_agent_2d_navigation_finished() -> void:
	target_position = Vector2(
		randi_range(map_size.position.x, map_size.end.x),
		randi_range(map_size.position.y, map_size.end.y)
	)
	path_switch_timer.start()

func _on_path_switch_timer_timeout() -> void:
	target_position = Vector2(
		randi_range(map_size.position.x, map_size.end.x),
		randi_range(map_size.position.y, map_size.end.y)
	)


func _on_navigation_agent_2d_velocity_computed(safe_velocity: Vector2) -> void:
	velocity = safe_velocity
	move_and_slide()
