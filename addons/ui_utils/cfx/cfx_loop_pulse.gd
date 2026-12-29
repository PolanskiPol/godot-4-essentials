@tool
## Pulses the control in a loop
class_name CFXLoopPulse
extends AbstractCFX


func apply() -> void:
	if(ui_utils.add_layer(self)): ui_utils.loop_pulse(control)


func unapply() -> void:
	if(ui_utils.remove_layer(self)): ui_utils.stop_loop_pulse(control)


func _lasts() -> bool:
	return true
