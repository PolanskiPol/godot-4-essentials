@tool
## Fades the control in, with UIUtils.fade_in_all() by default
class_name CFXFadeIn
extends AbstractCFX


func _init() -> void:
	event = Event.ALL


func _get_events() -> Array[Event]:
	return ONE_SHOT_EVENTS + [Event.ALL]


func _start() -> void:
	# It is already visible: without this there would be nothing to fade
	if(event == Event.EXIST): control.modulate.a = 0.0
	ui_utils.fade_in(control)
