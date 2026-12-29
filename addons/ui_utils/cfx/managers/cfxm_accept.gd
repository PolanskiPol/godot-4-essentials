@tool
## Moment: when a button is pressed (BaseButton.pressed) or a text is submitted (LineEdit.text_submitted)
class_name CFXMAccept
extends AbstractCFXManager


func _get_configuration_warnings() -> PackedStringArray:
	var warnings : PackedStringArray = super()
	if(parent_type == ParentType.CONTROL): warnings.append("Only buttons and LineEdits are accepted, not a %s." % parent_class)
	return warnings


func _is_moment() -> bool:
	return true


func _connect_control() -> void:
	match parent_type:
		ParentType.BUTTON: (control as BaseButton).pressed.connect(trigger)
		ParentType.LINE_EDIT: (control as LineEdit).text_submitted.connect(_on_text_submitted)


func _disconnect_control() -> void:
	match parent_type:
		ParentType.BUTTON: (control as BaseButton).pressed.disconnect(trigger)
		ParentType.LINE_EDIT: (control as LineEdit).text_submitted.disconnect(_on_text_submitted)
	super()


func _on_text_submitted(_text : String) -> void:
	trigger()
