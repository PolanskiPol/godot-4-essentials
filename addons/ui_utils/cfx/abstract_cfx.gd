@tool
@abstract
## Effect of the Control it is a child of: the groups "ui_util:<event>:<effect>" of UIUtils as nodes. UIUtils detects the
## events and starts and stops the effect, so nodes and groups behave the same and can be used together.
## Every effect is a CFX{Effect} class: add as many as needed to a Control, one for every event of every effect
class_name AbstractCFX
extends Node

enum Event {
	## Nothing starts it: call start() and stop()
	NONE,
	## While focused or hovered
	FOCUS,
	## While pressed
	CLICK,
	## When a button is pressed (BaseButton.pressed) or a text is submitted (LineEdit.text_submitted)
	ACCEPT,
	## When ui_cancel is pressed with the focus inside it
	CANCEL,
	## With the *_all() functions of UIUtils
	ALL,
	## While the effect exists
	EXIST,
	## When the control appears: it or any of its parents is shown, or it enters the tree visible
	SHOW,
}
## What the parent is, for what depends on it
enum ParentType {
	## Not a Control: the effect does nothing
	NONE,
	CONTROL,
	BUTTON,
	LINE_EDIT,
}

const UIUtilsScript : GDScript = preload("../ui_utils.gd")
const UI_UTILS_PATH : NodePath = ^"/root/UIUtils"
const EVENT_NAMES : Dictionary[Event, String] = {
	Event.NONE: "By code",
	Event.FOCUS: "On focus",
	Event.CLICK: "On click",
	Event.ACCEPT: "On accept",
	Event.CANCEL: "On cancel",
	Event.ALL: "On all",
	Event.EXIST: "Exist",
	Event.SHOW: "On show",
}
## Events with an end, for the effects that last
const HELD_EVENTS : Array[Event] = [Event.FOCUS, Event.CLICK, Event.EXIST]
## Events for the effects that end by themselves
const ONE_SHOT_EVENTS : Array[Event] = [Event.FOCUS, Event.CLICK, Event.ACCEPT, Event.CANCEL, Event.EXIST]

## What starts the effect. Every effect sets its usual one in _init(). NONE is the default here so any other is always
## saved in the scene
@export var event : Event = Event.NONE:
	set(value):
		if(event == value): return
		_detach()
		event = value
		notify_property_list_changed()
		update_configuration_warnings()
		if(is_node_ready() and is_inside_tree()): _attach()

## The parent, null while the effect isn't working (out of the tree or without a Control as parent)
var control : Control = null
var parent_type : ParentType = ParentType.NONE
## Native class of the parent (Button, Panel...)
var parent_class : StringName = &""
var ui_utils : UIUtilsScript = null

var _active : bool = false


func _ready() -> void:
	_attach()


func _enter_tree() -> void:
	# The first time it's up to _ready(). After that, it can have another parent
	if(is_node_ready()): _attach()


func _exit_tree() -> void:
	_detach()


func _validate_property(property : Dictionary) -> void:
	if(property.name != &"event"): return
	var options : PackedStringArray = []
	for option : Event in [Event.NONE] + _get_events(): options.append("%s:%d" % [EVENT_NAMES[option], option])
	property.hint = PROPERTY_HINT_ENUM
	property.hint_string = ",".join(options)


func _get_configuration_warnings() -> PackedStringArray:
	_detect_parent()
	if(parent_type == ParentType.NONE): return ["The effect does nothing: its parent has to be a Control."]
	if(event == Event.ACCEPT and parent_type == ParentType.CONTROL):
		return ["Only buttons and LineEdits are accepted: the effect never starts on a %s." % parent_class]
	return []


## Starts the effect, again if it already was
func start() -> void:
	if(control == null): return
	_active = true
	_start()


func stop() -> void:
	if(not _active): return
	_active = false
	if(control != null): _stop()


## Started and not stopped yet. The effects that end by themselves are too until their event ends
func is_active() -> bool:
	return _active


## Events that can start it, offered in the inspector
@abstract func _get_events() -> Array[Event]


@abstract func _start() -> void


## For the effects that last
func _stop() -> void:
	pass


## If it changes how the control looks: started before the rest, so the copies of the pings have that look too
func _changes_look() -> bool:
	return false


## If a click also starts it on a disabled button
func _works_disabled() -> bool:
	return false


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
	ui_utils = get_node_or_null(UI_UTILS_PATH)
	# The autoloads before UIUtils are ready before it is in the tree
	if(ui_utils == null): _attach_late.call_deferred()
	else: _connect_event()


func _attach_late() -> void:
	if(control != null or not is_inside_tree()): return
	ui_utils = get_node_or_null(UI_UTILS_PATH)
	if(ui_utils == null): push_error("UI Utils: %s needs the autoload UIUtils, enable the plugin" % get_path())
	else: _connect_event()


func _connect_event() -> void:
	control = get_parent()
	match event:
		Event.ACCEPT:
			match parent_type:
				ParentType.BUTTON: (control as BaseButton).pressed.connect(start)
				ParentType.LINE_EDIT: (control as LineEdit).text_submitted.connect(_on_text_submitted)
		Event.ALL: add_to_group(UIUtilsScript.CFX_ALL)
		Event.EXIST:
			# The parent can't have new children (the copies of the pings) until it is ready
			if(_changes_look()): start()
			else: _start_existing.call_deferred()
		Event.SHOW:
			control.visibility_changed.connect(_on_visibility_changed)
			_on_visibility_changed()


func _detach() -> void:
	if(control == null): return
	# Closing the game UIUtils can be out of the tree already
	if(is_instance_valid(ui_utils) and ui_utils.is_inside_tree()): stop()
	_active = false
	if(event == Event.ACCEPT):
		match parent_type:
			ParentType.BUTTON: (control as BaseButton).pressed.disconnect(start)
			ParentType.LINE_EDIT: (control as LineEdit).text_submitted.disconnect(_on_text_submitted)
	if(event == Event.SHOW): control.visibility_changed.disconnect(_on_visibility_changed)
	if(is_in_group(UIUtilsScript.CFX_ALL)): remove_from_group(UIUtilsScript.CFX_ALL)
	control = null


func _start_existing() -> void:
	if(event == Event.EXIST and not _active): start()


func _on_visibility_changed() -> void:
	if(control.is_visible_in_tree()): start()


func _on_text_submitted(_text : String) -> void:
	start()
