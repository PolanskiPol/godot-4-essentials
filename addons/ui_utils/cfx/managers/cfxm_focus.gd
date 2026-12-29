@tool
## State: while the control is focused or hovered
class_name CFXMFocus
extends AbstractCFXManager


func _connect_control() -> void:
	if(ui_utils.get_focused() == control): activate()


func _get_event() -> String:
	return UIUtilsScript.ON_FOCUS


func _get_priority() -> int:
	return UIUtilsScript.PRIORITY_FOCUS


func _get_variation_suffix() -> String:
	return "Focus"


func _on_event(started : bool) -> void:
	if(started): activate()
	else: deactivate()
