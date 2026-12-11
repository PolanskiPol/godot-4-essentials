class_name SCN_PauseMenu
extends CanvasLayer
## Pause menu over the game, opened and closed with pause_action. From it the player goes on, opens the configuration
## (see SCN_ConfigMenu), goes to the main menu or quits the game. back_action goes back from the configuration, and
## closes the menu from its main page.
## [br][br]
## It pauses the tree while it is open if pause_tree (it doesn't unpause a tree it didn't pause). Without pausing (an
## online game...) the game goes on: check [method is_open] before taking the inputs of the player.
## It shows the mouse while it is open and gives it back as it was. With the Config autoload it also opens when the
## window loses the focus (ConfigData.pause_on_focus_lost).
## It can't be opened while locked (main menu, loading screens...), and it closes when the scene changes.
## [br][br]
## It is a prototype without theme: give it the theme of the game (or edit the scene) to change how it looks.
## Add the scene (essentials/pause_menu/pause_menu.tscn) as an autoload (e.g. PauseMenu), or into the scenes where the
## game can be paused.

## The menu was opened
signal opened
## The menu was closed, the game goes on
signal closed

## Opens and closes the menu
@export var pause_action : StringName = &"ui_cancel"
## Goes back from the configuration, and closes the menu from its main page. It can be the same as pause_action
@export var back_action : StringName = &"ui_cancel"
## Pauses the tree while the menu is open
@export var pause_tree : bool = true
## Shows the mouse while the menu is open (a game that captures it gets it back when it closes)
@export var show_mouse : bool = true
## Can't be opened, and closes if it is open (main menu, loading screens...)
@export var locked : bool = false:
	set(value):
		locked = value
		if(locked and is_node_ready()):
			close()
## Closes the menu when the scene changes (SceneTree.change_scene_to_*) or a change of the ThreadedSceneChanger starts
@export var close_on_scene_change : bool = true

@export_group("Configuration")
## The player can open the configuration from the menu
@export var config_enabled : bool = true
## Menu of the configuration shown, made when the menu is ready. Needs the Config autoload
@export var config_menu_scene : PackedScene

@export_group("Buttons")
## Scene of the main menu, empty to hide its button
@export_file("*.tscn", "*.scn") var main_menu_scene : String = ""
## Shows the button to quit the game (never on the web, it can't close the tab)
@export var quit_enabled : bool = true

@onready var root : Control = %Root
@onready var main_page : Control = %MainPage
@onready var config_page : Control = %ConfigPage
@onready var resume_button : Button = %ResumeButton
@onready var config_button : Button = %ConfigButton
@onready var main_menu_button : Button = %MainMenuButton
@onready var quit_button : Button = %QuitButton

## The menu of the configuration (an SCN_ConfigMenu), null if it isn't enabled. Not typed, so the pause menu works
## without the Config autoload when the configuration is disabled
var config_menu : Control = null

## The menu paused the tree when it was opened, it unpauses it when closed
var _paused_tree : bool = false
## Mouse mode before opening the menu, given back when it closes
var _previous_mouse_mode : Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if(config_enabled and config_menu_scene != null):
		config_menu = config_menu_scene.instantiate() as Control
		config_page.add_child(config_menu)
		if(config_menu.has_signal(&"back_requested")):
			config_menu.connect(&"back_requested", _show_main_page)

	resume_button.pressed.connect(close)
	config_button.pressed.connect(_show_config)
	main_menu_button.pressed.connect(_go_to_main_menu)
	quit_button.pressed.connect(_quit)
	config_button.visible = config_menu != null
	main_menu_button.visible = not main_menu_scene.is_empty()
	quit_button.visible = quit_enabled and not OS.has_feature("web")
	root.visible = false

	if(get_tree().has_signal(&"scene_changed")):
		get_tree().connect(&"scene_changed", _on_scene_change)

	var scene_changer : Node = get_node_or_null(^"/root/ThreadedSceneChanger")
	if(scene_changer != null and scene_changer.has_signal(&"scene_change_started")):
		scene_changer.connect(&"scene_change_started", func(_path : String) -> void: _on_scene_change())


func _unhandled_input(event : InputEvent) -> void:
	if(event.is_echo()):
		return

	# Before pause_action, they can be the same: it goes back a page (the configuration takes it first if it handles
	# its own back_action)
	if(is_open() and _is_action_pressed(event, back_action)):
		back()
		get_viewport().set_input_as_handled()
	elif(_is_action_pressed(event, pause_action)):
		toggle()
		get_viewport().set_input_as_handled()


func _notification(what : int) -> void:
	if(what == NOTIFICATION_APPLICATION_FOCUS_OUT and _should_pause_on_focus_lost()):
		open()


## Opens the menu on its main page. Not while locked
func open() -> void:
	if(is_open() or locked):
		return

	_show_main_page()
	root.visible = true

	if(pause_tree and not get_tree().paused):
		get_tree().paused = true
		_paused_tree = true

	if(show_mouse):
		_previous_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	opened.emit()


## Closes the menu and the game goes on
func close() -> void:
	if(not is_open()):
		return

	root.visible = false

	if(_paused_tree):
		get_tree().paused = false
		_paused_tree = false

	if(show_mouse):
		Input.mouse_mode = _previous_mouse_mode

	# The focus would keep taking the inputs of the menu
	var focus_owner : Control = root.get_viewport().gui_get_focus_owner()

	if(focus_owner != null and root.is_ancestor_of(focus_owner)):
		focus_owner.release_focus()

	closed.emit()


func toggle() -> void:
	if(is_open()):
		close()
	else:
		open()


func is_open() -> bool:
	return root.visible


## From the configuration goes back to the main page, from the main page closes the menu
func back() -> void:
	if(config_page.visible):
		_show_main_page()
	else:
		close()


func _show_main_page() -> void:
	config_page.visible = false
	main_page.visible = true
	resume_button.grab_focus.call_deferred()


func _show_config() -> void:
	if(config_menu == null):
		return
	main_page.visible = false
	config_page.visible = true
	if(config_menu.has_method(&"focus_first")):
		config_menu.call(&"focus_first")


func _go_to_main_menu() -> void:
	close()
	var scene_changer : Node = get_node_or_null(^"/root/ThreadedSceneChanger")
	if(scene_changer != null and scene_changer.has_method(&"go_to_scene")):
		scene_changer.call(&"go_to_scene", main_menu_scene)
	else:
		get_tree().change_scene_to_file(main_menu_scene)


func _quit() -> void:
	# The configuration is saved some time after the last change
	var config : Node = get_node_or_null(^"/root/Config")
	if(config != null and config.has_method(&"save")):
		config.call(&"save")
	get_tree().quit()


func _should_pause_on_focus_lost() -> bool:
	var config : Node = get_node_or_null(^"/root/Config")
	if(config == null or not &"data" in config):
		return false
	var data : Variant = config.get(&"data")
	return data != null and data.get(&"pause_on_focus_lost") == true


func _on_scene_change() -> void:
	if(close_on_scene_change):
		close()


static func _is_action_pressed(event : InputEvent, action : StringName) -> bool:
	return not action.is_empty() and InputMap.has_action(action) and event.is_action_pressed(action)
