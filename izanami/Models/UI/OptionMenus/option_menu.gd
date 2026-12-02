extends VBoxContainer

class_name OptionMenu

@export var heading_name: Label
@export var heading_q1: Label
@export var heading_q2: Label

@export var options: Options
@export var scrollable: bool = true

func _ready() -> void:
	if not scrollable:
		options.scroll_container.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
