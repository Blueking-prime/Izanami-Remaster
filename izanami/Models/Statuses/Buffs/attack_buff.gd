extends StatusBuff

func _init() -> void:
	name = 'Attack'
	super()

func trigger(victim: Base_Character):
	victim.ATK *= magnitude

	super.trigger(victim)

func _set_magnitude(value: float) -> float:
	desc = name + ' ' + str(magnitude) + 'x'
	return value
