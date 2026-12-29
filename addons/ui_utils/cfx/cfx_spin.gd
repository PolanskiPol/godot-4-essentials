@tool
## Spins the control once
class_name CFXSpin
extends AbstractCFX


func _init() -> void:
	event = Event.CLICK


func _get_events() -> Array[Event]:
	return ONE_SHOT_EVENTS


func _start() -> void:
	ui_utils.spin(control)
