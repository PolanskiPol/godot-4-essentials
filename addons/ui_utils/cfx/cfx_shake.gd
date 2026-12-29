@tool
## Shakes the control once, also a disabled button
class_name CFXShake
extends AbstractCFX

## The stronger the farther, and above 1 also the longer. UIUtils.shake_all() multiplies its own by it
@export_range(0.0, 5.0, 0.05, "or_greater") var strength : float = 1.0
## Part of the distance it also goes up and down at random. UIUtils.shake_all() uses the one of the config
@export_range(0.0, 1.0, 0.01, "or_greater") var vertical : float = 0.0


func _init() -> void:
	event = Event.FOCUS


func _get_events() -> Array[Event]:
	return ONE_SHOT_EVENTS + [Event.ALL]


func _start() -> void:
	ui_utils.shake(control, strength, vertical)


func _works_disabled() -> bool:
	return true
