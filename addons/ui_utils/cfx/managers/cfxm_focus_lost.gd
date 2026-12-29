@tool
## Moment: when the control stops being focused or hovered
class_name CFXMFocusLost
extends AbstractCFXManager

## Only when nothing else gets the focus, like the sound of unfocus: from one node to another only the new one sounds
@export var only_if_nobody_gets_it : bool = true


func _is_moment() -> bool:
	return true


func _get_event() -> String:
	return UIUtilsScript.ON_FOCUS


func _on_event(started : bool) -> void:
	if(not started and (not only_if_nobody_gets_it or ui_utils.get_focused() == null)): trigger()
