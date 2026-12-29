@tool
## Spins the control once
class_name CFXSpin
extends AbstractCFX


func apply() -> void:
	ui_utils.spin(control)


func unapply() -> void:
	pass
