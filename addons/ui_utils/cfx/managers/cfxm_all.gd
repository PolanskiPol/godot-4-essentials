@tool
## Moment: when UIUtils.shake_all(), fade_in_all() or fade_out_all() is called. Each one only applies its effect: CFXShake,
## CFXFadeIn or CFXFadeOut
class_name CFXMAll
extends AbstractCFXManager


func _get_configuration_warnings() -> PackedStringArray:
	var warnings : PackedStringArray = super()
	for effect : AbstractCFX in _get_manageables():
		if(not (effect is CFXShake or effect is CFXFadeIn or effect is CFXFadeOut)):
			warnings.append("No function of UIUtils applies %s: only CFXShake, CFXFadeIn and CFXFadeOut." % effect.name)
	return warnings


func _is_moment() -> bool:
	return true


func _connect_control() -> void:
	add_to_group(UIUtilsScript.CFX_ALL)


func _disconnect_control() -> void:
	remove_from_group(UIUtilsScript.CFX_ALL)
	super()
