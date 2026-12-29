@tool
## Pings the control in a loop
class_name CFXLoopPing
extends AbstractCFX


func _init() -> void:
	event = Event.FOCUS


func _get_events() -> Array[Event]:
	return HELD_EVENTS


func _start() -> void:
	ui_utils.loop_ping(control)


func _stop() -> void:
	ui_utils.stop_loop_ping(control)
