@tool
@abstract
## Decides when its manageables are applied, by what happens to the Control it is a child of. There are two kinds:
## - States (CFXMFocus, CFXMPress): activate() applies the manageables and deactivate() takes them off
## - Moments (CFXMAccept, CFXMCancel...): trigger() only applies them, for the effects that end by themselves
class_name AbstractCFXManager
extends AbstractCFXNode

## The effects it applies, of its Control or of any other. To change them while playing assign the array again
@export var manageables : Array[AbstractCFX] = []:
	set(value):
		var previous : Array[AbstractCFX] = _get_manageables()
		manageables = value
		for effect : AbstractCFX in previous: if(not value.has(effect)): effect._remove_manager(self)
		_claim()
		if(_active): _apply(_get_manageables().filter(func(effect : AbstractCFX) -> bool: return not previous.has(effect)))
		update_configuration_warnings()

var _active : bool = false


func _notification(what : int) -> void:
	if(what != NOTIFICATION_PREDELETE): return
	for effect : AbstractCFX in _get_manageables(): effect._remove_manager(self)


func _enter_tree() -> void:
	# Before any _ready(), so no effect believes it has no manager
	_claim()
	super()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings : PackedStringArray = super()
	var effects : Array[AbstractCFX] = _get_manageables()
	if(effects.is_empty()): warnings.append("It has no manageables: there is nothing to apply.")
	elif(effects.size() < manageables.size()): warnings.append("Some of its manageables are empty.")
	for effect : AbstractCFX in effects:
		if(_is_moment() and effect._lasts()): warnings.append("%s would stay applied forever: nothing takes it off." % effect.name)
	return warnings


func is_active() -> bool:
	return _active


## Applies the manageables until deactivate(), again if it already was active
func activate() -> void:
	if(control == null): return
	_active = true
	_apply(_get_manageables())


func deactivate() -> void:
	if(not _active): return
	_active = false
	for effect : AbstractCFX in _get_manageables(): effect._unapply_by(self)


## Applies the manageables once
func trigger() -> void:
	if(control == null): return
	for effect : AbstractCFX in _sort(_get_manageables()): if(effect.control != null): effect.apply()


## If it has moments, else a state
func _is_moment() -> bool:
	return false


## Of two effects that change the same, the one with the highest priority is seen. See UIUtils.PRIORITY_*
func _get_priority() -> int:
	return UIUtilsScript.PRIORITY_NONE


## What CFXVariation adds to the variation of the control when it has no name: Card is CardFocus with "Focus"
func _get_variation_suffix() -> String:
	return ""


## Event of UIUtils it is called for, its ON_* constants. Empty if it finds out by itself, with _connect_control()
func _get_event() -> String:
	return ""


## The event started or ended. The ones without an end only start
func _on_event(_started : bool) -> void:
	pass


func _can_apply(_effect : AbstractCFX) -> bool:
	return true


func _connect_control() -> void:
	pass


func _disconnect_control() -> void:
	if(_is_ui_utils_working()): deactivate()
	_active = false


func _apply(effects : Array[AbstractCFX]) -> void:
	for effect : AbstractCFX in _sort(effects): if(_can_apply(effect)): effect._apply_by(self)


## The ones that change the look first
func _sort(effects : Array[AbstractCFX]) -> Array[AbstractCFX]:
	var sorted : Array[AbstractCFX] = effects.filter(func(effect : AbstractCFX) -> bool: return effect._changes_look())
	sorted.append_array(effects.filter(func(effect : AbstractCFX) -> bool: return not effect._changes_look()))
	return sorted


func _claim() -> void:
	for effect : AbstractCFX in _get_manageables(): effect._add_manager(self)


## Without the empty and the freed ones
func _get_manageables() -> Array[AbstractCFX]:
	var effects : Array[AbstractCFX] = []
	for index : int in manageables.size(): if(is_instance_valid(manageables[index])): effects.append(manageables[index])
	return effects
