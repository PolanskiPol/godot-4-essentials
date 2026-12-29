@tool
## Outlines what the control draws (a texture: TextureRect, TextureButton...)
class_name CFXOutline
extends AbstractCFX


func apply() -> void:
	ui_utils.add_layer(self)
	ui_utils.refresh_material(control)


func unapply() -> void:
	ui_utils.remove_layer(self)
	ui_utils.refresh_material(control)


func _lasts() -> bool:
	return true


func _changes_look() -> bool:
	return true
