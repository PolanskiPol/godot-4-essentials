@tool
@abstract
## What AbstractCFX and AbstractCFXManager share: working on the Control they are a child of, with the UIUtils autoload
class_name AbstractCFXNode
extends Node

## What the parent is, for what depends on it
enum ParentType {
	## Not a Control: the node does nothing
	NONE,
	CONTROL,
	BUTTON,
	LINE_EDIT,
}

const UIUtilsScript : GDScript = preload("../ui_utils.gd")
const UI_UTILS_PATH : NodePath = ^"/root/UIUtils"

## The parent, null while the node isn't working (out of the tree, in the editor or without a Control as parent)
var control : Control = null
var parent_type : ParentType = ParentType.NONE
## Native class of the parent (Button, Panel...)
var parent_class : StringName = &""
var ui_utils : UIUtilsScript = null


func _ready() -> void:
	_attach()


func _enter_tree() -> void:
	# The first time it's up to _ready(). After that, it can have another parent
	if(is_node_ready()): _attach()


func _exit_tree() -> void:
	if(control == null): return
	_disconnect_control()
	control = null


func _get_configuration_warnings() -> PackedStringArray:
	_detect_parent()
	return ["It does nothing: its parent has to be a Control."] if parent_type == ParentType.NONE else []


## Working from now on: control and ui_utils are set
@abstract func _connect_control() -> void


## Not working anymore, control is still set
@abstract func _disconnect_control() -> void


func _detect_parent() -> void:
	var parent : Node = get_parent()
	parent_class = StringName(parent.get_class()) if parent != null else &""
	if(parent is BaseButton): parent_type = ParentType.BUTTON
	elif(parent is LineEdit): parent_type = ParentType.LINE_EDIT
	elif(parent is Control): parent_type = ParentType.CONTROL
	else: parent_type = ParentType.NONE


func _attach() -> void:
	_detect_parent()
	if(Engine.is_editor_hint()):
		update_configuration_warnings()
		return
	if(parent_type == ParentType.NONE):
		push_warning("UI Utils: %s does nothing, its parent has to be a Control" % get_path())
		return
	# The autoloads before UIUtils are ready before it is in the tree
	if(has_node(UI_UTILS_PATH)): _start_working()
	else: _attach_late.call_deferred()


func _attach_late() -> void:
	if(control != null or not is_inside_tree()): return
	if(has_node(UI_UTILS_PATH)): _start_working()
	else: push_error("UI Utils: %s needs the autoload UIUtils, enable the plugin" % get_path())


func _start_working() -> void:
	ui_utils = get_node(UI_UTILS_PATH)
	control = get_parent()
	_connect_control()


## Closing the game UIUtils can be out of the tree before the rest
func _is_ui_utils_working() -> bool:
	return is_instance_valid(ui_utils) and ui_utils.is_inside_tree()
