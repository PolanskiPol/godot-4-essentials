@tool
## Contracts the control, back to its size at the end
class_name CFXContract
extends AbstractCFX


func _init() -> void:
	event = Event.CLICK


func _get_events() -> Array[Event]:
	return HELD_EVENTS


func _start() -> void:
	ui_utils.contract(control)


func _stop() -> void:
	ui_utils.restore_scale(control)
