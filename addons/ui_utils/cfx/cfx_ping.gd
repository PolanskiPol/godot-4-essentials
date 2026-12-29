@tool
## Pings the control once
class_name CFXPing
extends AbstractCFX


func _init() -> void:
	event = Event.CLICK


func _get_events() -> Array[Event]:
	return ONE_SHOT_EVENTS


func _start() -> void:
	ui_utils.ping(control)
