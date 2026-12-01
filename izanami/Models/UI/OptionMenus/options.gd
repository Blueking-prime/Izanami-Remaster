extends Container

class_name Options

@export var button_container: VBoxContainer
@export var scrollable: bool = true
@export var option_scene: PackedScene
@export var scroll_container: ScrollContainer

var last_focus: int = -1
var curr_index: int = 0

signal item_activated(index: int)
signal item_selected(index: int)

func _ready() -> void:
	if not scrollable:
		scroll_container.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

func clear():
	last_focus = -1
	for i in button_container.get_children():
		button_container.remove_child(i)
		i.queue_free()

func add_item(option_name: String, quantities: Array = []) -> Option:
	var option: Option = option_scene.instantiate()

	option.option_name = option_name

	for i in quantities:
		option.add_label(str(i))

	button_container.add_child(option)
	option.root_menu = self

	option.selected.connect(_on_option_selected)
	option.activated.connect(_on_option_activated)

	return option

func add_icon_item(icon: Texture2D, option_name: String, quantities: Array = []) -> Option:
	var option = add_item(option_name, quantities)

	option.icon = icon

	return option

func get_item_option(index: int) -> Option:
	if index < button_container.get_child_count():
		return button_container.get_child(index)
	else :
		return button_container.get_child(-1)

func get_item_text(index: int) -> String:
	return get_item_option(index).option_name

func disable():
	for i in button_container.get_children():
		i.disabled = true
	process_mode = Node.PROCESS_MODE_DISABLED

func enable():
	for i in button_container.get_children():
		i.disabled = false
	process_mode = Node.PROCESS_MODE_INHERIT

func _on_option_selected(index: int):
	last_focus = index
	item_selected.emit(index)

func _on_option_activated(index: int):
	item_activated.emit(index)

func _on_focus_entered() -> void:
	if button_container.get_children():
		if last_focus >= 0:
			button_container.get_child(last_focus).call_deferred('grab_focus')
		else:
			button_container.get_child(0).call_deferred('grab_focus')


func _input(event: InputEvent) -> void:
	if not visible: return

	var current_focus = get_viewport().gui_get_focus_owner()
	if not is_instance_valid(current_focus): return
	if current_focus is not Option: return
	if button_container != current_focus.get_parent(): return
	if not button_container.get_children().any(func(x): return not x.disabled): return

	curr_index = current_focus.get_index()
	if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_right"):
		_up_step()
		button_container.get_child(curr_index).call_deferred('grab_focus')

	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left"):
		_down_step()
		button_container.get_child(curr_index).call_deferred('grab_focus')

func _up_step():
	if curr_index + 1 < button_container.get_child_count():
		curr_index += 1
	else :
		curr_index = 0

	if button_container.get_child(curr_index).disabled: _up_step()

func _down_step():
	if curr_index - 1 >= 0:
		curr_index -= 1
	else :
		curr_index = button_container.get_child_count() - 1

	if button_container.get_child(curr_index).disabled: _down_step()

func _on_visibility_changed() -> void:
	if visible:
		process_mode = Node.PROCESS_MODE_INHERIT
	else :
		process_mode = Node.PROCESS_MODE_DISABLED
