@tool
## Pings the control once
class_name CFXPing
extends AbstractCFX


func apply() -> void:
	ui_utils.ping(control)


func unapply() -> void:
	pass
