extends Status

class_name StatusBuff

@export var magnitude: float = 1:
	set(value): magnitude = _set_magnitude(value)

func _set_magnitude(value: float) -> float:
	desc = name + ' ' + str(magnitude)
	return value
