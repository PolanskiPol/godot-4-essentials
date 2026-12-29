@tool
## Outlines what the control draws (a texture: TextureRect, TextureButton...)
class_name CFXOutline
extends AbstractCFX


func _init() -> void:
	event = Event.FOCUS


func _get_events() -> Array[Event]:
	return HELD_EVENTS


func _start() -> void:
	ui_utils.refresh_outline(control)


func _stop() -> void:
	ui_utils.refresh_outline(control)


func _changes_look() -> bool:
	return true
