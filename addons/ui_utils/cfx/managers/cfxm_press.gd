@tool
## State: while the control is pressed. On a disabled button it only applies the effects that work there (CFXShake)
class_name CFXMPress
extends AbstractCFXManager


func _get_event() -> String:
	return UIUtilsScript.ON_CLICK


func _get_priority() -> int:
	return UIUtilsScript.PRIORITY_CLICK


func _get_variation_suffix() -> String:
	return "Pressed"


func _on_event(started : bool) -> void:
	if(started): activate()
	else: deactivate()


func _can_apply(effect : AbstractCFX) -> bool:
	return effect._works_disabled() or parent_type != ParentType.BUTTON or not (control as BaseButton).disabled
