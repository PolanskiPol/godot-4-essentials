@tool
## Expands the control, back to its size at the end
class_name CFXExpand
extends AbstractCFX


func _init() -> void:
	event = Event.FOCUS


func _get_events() -> Array[Event]:
	return HELD_EVENTS


func _start() -> void:
	ui_utils.expand(control)


func _stop() -> void:
	ui_utils.restore_scale(control)
