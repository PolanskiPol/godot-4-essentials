@tool
## Switches the control to another theme type variation, back to its own at the end. While pressed wins over focused, and
## focused over existing
class_name CFXVariation
extends AbstractCFX

## Empty, the one of the control (or its class without one) ended in Focus or Pressed: Card is CardFocus while focused.
## What the theme does not have changes nothing
@export var variation : StringName = &""


func _init() -> void:
	event = Event.FOCUS


func _get_events() -> Array[Event]:
	return HELD_EVENTS


func _start() -> void:
	ui_utils.refresh_variation(control)


func _stop() -> void:
	ui_utils.refresh_variation(control)


func _changes_look() -> bool:
	return true
