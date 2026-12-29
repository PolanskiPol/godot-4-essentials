@tool
## Spins the control in a loop
class_name CFXLoopSpin
extends AbstractCFX


func _init() -> void:
	event = Event.EXIST


func _get_events() -> Array[Event]:
	return HELD_EVENTS


func _start() -> void:
	ui_utils.loop_spin(control)


func _stop() -> void:
	ui_utils.stop_loop_spin(control)
