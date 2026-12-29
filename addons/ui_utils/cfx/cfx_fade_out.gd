@tool
## Fades the control out and hides it, with UIUtils.fade_out_all() by default
class_name CFXFadeOut
extends AbstractCFX


func _init() -> void:
	event = Event.ALL


func _get_events() -> Array[Event]:
	return ONE_SHOT_EVENTS + [Event.ALL]


func _start() -> void:
	ui_utils.fade_out(control)
