extends HBoxContainer

class_name StatusLine

@export var nametag: Label
@export var delay: Label
@export var turns: Label

func set_info(status: Status):
	nametag.text = status.desc
	if status.delay > 0:
		delay.text = 'D: ' + str(status.delay)
	else:
		delay.hide()
	turns.text = 'T: ' + str(status.duration - status.elapsed)
