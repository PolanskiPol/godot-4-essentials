@tool
## Fades the control in. Without a manager, every time it is shown
class_name CFXFadeIn
extends AbstractCFX


func apply() -> void:
	# Already visible: without this there would be nothing to fade
	if(not is_managed()): control.modulate.a = 0.0
	ui_utils.fade_in(control)


func unapply() -> void:
	pass
