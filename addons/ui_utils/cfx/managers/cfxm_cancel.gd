@tool
## Moment: when ui_cancel is pressed with the focus on the control or inside it
class_name CFXMCancel
extends AbstractCFXManager


func _is_moment() -> bool:
	return true


func _get_event() -> String:
	return UIUtilsScript.ON_CANCEL


func _on_event(_started : bool) -> void:
	trigger()
