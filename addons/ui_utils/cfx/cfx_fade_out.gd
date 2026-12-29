@tool
## Fades the control out and hides it
class_name CFXFadeOut
extends AbstractCFX


func _get_configuration_warnings() -> PackedStringArray:
	var warnings : PackedStringArray = super()
	if(not is_managed()): warnings.append("Without a manager the control hides as soon as it is shown.")
	return warnings


func apply() -> void:
	ui_utils.fade_out(control)


func unapply() -> void:
	pass
