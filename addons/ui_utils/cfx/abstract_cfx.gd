@tool
@abstract
## Effect of the Control it is a child of: what it does, not when. The managers that have it in their manageables decide
## that (see AbstractCFXManager). Without any, it is applied while the control is visible.
## With several managers it is applied while any of them is active
class_name AbstractCFX
extends AbstractCFXNode

## The ones that have it in their manageables
var _managers : Array[AbstractCFXManager] = []
## The ones that have it applied now
var _active_managers : Array[AbstractCFXManager] = []
## Applied because the control is visible, without managers
var _applied_by_itself : bool = false


## Puts the effect. It can already be put: the effects that last don't start again
@abstract func apply() -> void


## Takes the effect off, empty in the ones that end by themselves. It can be called without the effect put
@abstract func unapply() -> void


func is_managed() -> bool:
	return not _managers.is_empty()


## The highest one of the managers that have it applied. Of two effects that change the same, the highest one is seen
func get_priority() -> int:
	var priority : int = UIUtilsScript.PRIORITY_NONE
	for manager : AbstractCFXManager in _active_managers: priority = maxi(priority, manager._get_priority())
	return priority


## If it stays until unapply(), else it ends by itself
func _lasts() -> bool:
	return false


## If it changes how the control looks: applied before the rest, so the copies of the pings have that look too
func _changes_look() -> bool:
	return false


## If pressing a disabled button applies it too
func _works_disabled() -> bool:
	return false


func _connect_control() -> void:
	control.visibility_changed.connect(_refresh_by_itself)
	# Managed from another control, that can be active before this one enters the tree
	if(_lasts() and not _active_managers.is_empty()): apply()
	_refresh_by_itself()


func _disconnect_control() -> void:
	control.visibility_changed.disconnect(_refresh_by_itself)
	if(_is_ui_utils_working()): unapply()
	_applied_by_itself = false


## The manager calls it when the effect enters its manageables
func _add_manager(manager : AbstractCFXManager) -> void:
	if(_managers.has(manager)): return
	_managers.append(manager)
	_refresh_by_itself()
	update_configuration_warnings()


func _remove_manager(manager : AbstractCFXManager) -> void:
	if(not _managers.has(manager)): return
	_unapply_by(manager)
	_managers.erase(manager)
	_refresh_by_itself()
	update_configuration_warnings()


func _apply_by(manager : AbstractCFXManager) -> void:
	if(not _active_managers.has(manager)): _active_managers.append(manager)
	if(control != null): apply()


func _unapply_by(manager : AbstractCFXManager) -> void:
	if(not _active_managers.has(manager)): return
	_active_managers.erase(manager)
	if(control == null): return
	if(_active_managers.is_empty()): unapply()
	# Still applied by another one, maybe with less priority
	elif(_lasts()): apply()


func _refresh_by_itself() -> void:
	if(control == null or _should_apply_itself() == _applied_by_itself): return
	if(_applied_by_itself):
		_applied_by_itself = false
		if(_active_managers.is_empty()): unapply()
	elif(_changes_look()): _apply_by_itself()
	# The control can't have new children (the copies of the pings) until it is ready
	else: _apply_by_itself.call_deferred()


func _apply_by_itself() -> void:
	if(control == null or _applied_by_itself or not _should_apply_itself()): return
	_applied_by_itself = true
	apply()


func _should_apply_itself() -> bool:
	return not is_managed() and control.is_visible_in_tree()
