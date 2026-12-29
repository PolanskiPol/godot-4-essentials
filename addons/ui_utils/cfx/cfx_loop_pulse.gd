@tool
## Pulses the control in a loop
class_name CFXLoopPulse
extends AbstractCFX


func _init() -> void:
	event = Event.FOCUS


func _get_events() -> Array[Event]:
	return HELD_EVENTS


func _start() -> void:
	ui_utils.loop_pulse(control)


func _stop() -> void:
	ui_utils.stop_loop_pulse(control)
