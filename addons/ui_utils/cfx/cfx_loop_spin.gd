@tool
## Spins the control in a loop
class_name CFXLoopSpin
extends AbstractCFX


func apply() -> void:
	if(ui_utils.add_layer(self)): ui_utils.loop_spin(control)


func unapply() -> void:
	if(ui_utils.remove_layer(self)): ui_utils.stop_loop_spin(control)


func _lasts() -> bool:
	return true
