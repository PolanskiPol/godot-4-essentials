@tool
## Contracts the control
class_name CFXContract
extends AbstractCFX


func apply() -> void:
	ui_utils.add_layer(self)
	ui_utils.refresh_scale(control)


func unapply() -> void:
	if(not ui_utils.has_layer(self)): return
	ui_utils.remove_layer(self)
	ui_utils.refresh_scale(control)


func _lasts() -> bool:
	return true
