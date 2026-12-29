@tool
## Gives the focus to the control, without its sound. Without a manager, every time it or any of its parents is shown. If
## several appear at once the last one in the tree keeps it
class_name CFXAutofocus
extends AbstractCFX


func _get_configuration_warnings() -> PackedStringArray:
	var warnings : PackedStringArray = super()
	if(parent_type != ParentType.NONE and (get_parent() as Control).focus_mode == Control.FOCUS_NONE):
		warnings.append("The focus mode of %s is None: it can not get the focus." % get_parent().name)
	return warnings


func apply() -> void:
	ui_utils.autofocus(control)


func unapply() -> void:
	pass
