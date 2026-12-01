extends Status

func _init() -> void:
	name = 'Restore'
	super()

func trigger(victim: Base_Character):
	victim.restore(victim.max_sp * Player.SP_RESTORE_FRACTION)
	super.trigger(victim)
