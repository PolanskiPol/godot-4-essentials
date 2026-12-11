class_name SCN_ConfigMenu
extends Control
## Menu with every option of the configuration (see ConfigData), in sections: game, controls, display, graphics, audio
## and interface. The sections are chosen pressing their name on the top bar, with the arrows at its sides, with
## previous_section_action and next_section_action or with the side buttons of the mouse.
## [br][br]
## Every row changes a property of [code]Config.data[/code] at once, which applies and saves it (see ConfigSlider,
## ConfigCheckBox, ConfigChoices, ConfigOptions, ConfigInputRow and ConfigBusRow), and shows it again every time it
## changes, also from somewhere else. This menu only changes the sections, hides the disabled options, makes the rows
## of the actions and the audio buses, and captures the inputs of the controls.
## [br][br]
## It is a prototype without theme: give it the theme of the game (or edit the scene) to change how it looks. Every
## option can be disabled with its show_ export: its row is hidden (the value is still loaded and applied by Config).
## A group of rows without any shown is hidden, and so is a section.
## [br][br]
## Requires the Config autoload. Scene: essentials/config/config_menu.tscn

## The back button (or back_action) was pressed, the one that shows this menu should hide it
signal back_requested

## Goes back (emits back_requested), empty to leave it to the one that shows the menu
@export var back_action : StringName = &"ui_cancel"
## Goes to the section on the left, empty for none
@export var previous_section_action : StringName = &"ui_page_up"
## Goes to the section on the right, empty for none
@export var next_section_action : StringName = &"ui_page_down"
## Actions the player can change in the controls, in the order they are shown. Empty, every action made in the project
## (the built-in ones of Godot, ui_accept, ui_left..., only if listed here)
@export var remappable_actions : Array[StringName] = []
## Name shown for each action (it can be a translation key). The ones that aren't here show their name capitalized,
## without ui_
@export var action_names : Dictionary[StringName, String] = {}
## Audio buses without a row in the audio section
@export var hidden_audio_buses : Array[StringName] = []

@export_group("Sections", "show_")
@export var show_game_page : bool = true
@export var show_controls_page : bool = true
@export var show_display_page : bool = true
@export var show_graphics_page : bool = true
@export var show_audio_page : bool = true
@export var show_interface_page : bool = true

@export_group("Game Options", "show_")
@export var show_pause_on_focus_lost : bool = true
@export var show_field_of_view : bool = true
@export var show_camera_shake_intensity : bool = true
@export var show_mouse_sensitivity : bool = true
@export var show_mouse_sensitivity_horizontal : bool = true
@export var show_mouse_sensitivity_vertical : bool = true
@export var show_invert_mouse_x : bool = true
@export var show_invert_mouse_y : bool = true
@export var show_joypad_sensitivity : bool = true
@export var show_joypad_sensitivity_horizontal : bool = true
@export var show_joypad_sensitivity_vertical : bool = true
@export var show_invert_joypad_x : bool = true
@export var show_invert_joypad_y : bool = true
@export var show_joypad_deadzone : bool = true
@export var show_vibration_intensity : bool = true

@export_group("Controls Options", "show_")
@export var show_input_bindings : bool = true

@export_group("Display Options", "show_")
@export var show_window_mode : bool = true
@export var show_screen : bool = true
@export var show_resolution : bool = true
@export var show_vsync_mode : bool = true
@export var show_max_fps : bool = true
@export var show_background_max_fps : bool = true
@export var show_show_fps : bool = true
@export var show_render_scale : bool = true
@export var show_upscaling_mode : bool = true
@export var show_fsr_sharpness : bool = true
@export var show_brightness : bool = true
@export var show_contrast : bool = true
@export var show_saturation : bool = true

@export_group("Graphics Options", "show_")
@export var show_quality_preset : bool = true
@export var show_antialiasing : bool = true
@export var show_post_process_quality : bool = true
@export var show_texture_quality : bool = true
@export var show_texture_filtering : bool = true
@export var show_mesh_quality : bool = true
@export var show_global_illumination_quality : bool = true
@export var show_volumetric_quality : bool = true
@export var show_shadow_quality : bool = true
@export var show_shadow_resolution : bool = true
@export var show_shadow_filtering : bool = true
@export var show_shadow_detail : bool = true
@export var show_ssao_enabled : bool = true
@export var show_ssil_enabled : bool = true
@export var show_ssr_enabled : bool = true
@export var show_glow_enabled : bool = true
@export var show_film_grain_enabled : bool = true

@export_group("Audio Options", "show_")
## The volume of each bus
@export var show_bus_volumes : bool = true
## The mute of each bus
@export var show_bus_muted : bool = true
@export var show_audio_output_device : bool = true
@export var show_mono_audio : bool = true
@export var show_mute_in_background : bool = true

@export_group("Interface Options", "show_")
@export var show_language : bool = true
@export var show_ui_scale : bool = true
@export var show_controller_icons : bool = true
@export var show_subtitles_enabled : bool = true
@export var show_colorblind_mode : bool = true
@export var show_colorblind_intensity : bool = true

## Strength a stick has to be moved to be taken as the input of an action
const CAPTURE_MOTION_THRESHOLD : float = 0.5

@onready var section_buttons : Container = %SectionButtons
@onready var previous_button : Button = %PreviousButton
@onready var next_button : Button = %NextButton
@onready var scroll : ScrollContainer = %Scroll
@onready var pages : Control = %Pages
@onready var input_rows : Container = %InputRows
@onready var input_row_template : ConfigInputRow = %InputRowTemplate
@onready var bus_rows : Container = %BusRows
@onready var bus_row_template : ConfigBusRow = %BusRowTemplate
@onready var reset_controls_button : Button = %ResetControlsButton
@onready var reset_all_button : Button = %ResetAllButton
@onready var back_button : Button = %BackButton

var _section : int = 0
## Row waiting for the input of the player, null for none
var _capture_row : ConfigInputRow = null
var _capture_slot : ConfigData.BindingSlot = ConfigData.BindingSlot.KEYBOARD


func _ready() -> void:
	input_row_template.visible = false
	bus_row_template.visible = false
	_build_input_rows()
	_build_bus_rows()

	for i in section_buttons.get_child_count():
		(section_buttons.get_child(i) as Button).pressed.connect(_select_section.bind(i))

	previous_button.pressed.connect(_change_section.bind(-1))
	next_button.pressed.connect(_change_section.bind(1))
	reset_controls_button.pressed.connect(_on_reset_controls_pressed)
	reset_all_button.pressed.connect(_on_reset_all_pressed)
	back_button.pressed.connect(_go_back)
	visibility_changed.connect(_on_visibility_changed)
	Config.config_changed.connect(func(_data : ConfigData) -> void: _refresh())

	update_shown_options()
	_select_section(_get_shown_sections()[0] if not _get_shown_sections().is_empty() else 0)
	_refresh()


func _input(event : InputEvent) -> void:
	if(not is_visible_in_tree() or _capture_row == null):
		return

	# Nothing else gets the inputs while one is captured, not even the pause menu
	if(event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
			or event is InputEventJoypadMotion):
		get_viewport().set_input_as_handled()

	if(not event.is_pressed() or event.is_echo()):
		return

	if(event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE):
		_stop_capture()
		return

	var binding : InputEvent = _make_binding(event)

	if(binding != null and Config.is_event_of_slot(binding, _capture_slot)):
		var action : StringName = _capture_row.action
		_stop_capture()
		Config.data.set_binding(action, _capture_slot, binding)


func _unhandled_input(event : InputEvent) -> void:
	if(not is_visible_in_tree() or event.is_echo()):
		return

	if(_is_action_pressed(event, back_action)):
		_go_back()
		get_viewport().set_input_as_handled()
	elif(_is_action_pressed(event, previous_section_action)):
		_change_section(-1)
		get_viewport().set_input_as_handled()
	elif(_is_action_pressed(event, next_section_action)):
		_change_section(1)
		get_viewport().set_input_as_handled()
	elif(event is InputEventMouseButton and event.is_pressed()):
		var button_index : MouseButton = (event as InputEventMouseButton).button_index

		if(button_index == MOUSE_BUTTON_XBUTTON1 or button_index == MOUSE_BUTTON_XBUTTON2):
			_change_section(-1 if button_index == MOUSE_BUTTON_XBUTTON1 else 1)
			get_viewport().set_input_as_handled()


## Gives the focus to the selected section, for the controller and the keyboard
func focus_first() -> void:
	(section_buttons.get_child(_section) as Button).grab_focus()


## An input is being captured for an action: the cancel goes to the capture, not to the menu
func is_capturing() -> bool:
	return _capture_row != null


## Shows the rows of the options enabled with their show_ exports and hides the rest, with the groups and sections
## left empty. Call it after changing those exports while the menu is in the tree
func update_shown_options() -> void:
	for i in pages.get_child_count():
		var page : Control = pages.get_child(i)
		var shown : bool = _is_shown(StringName(page.name.to_snake_case())) and _update_shown_rows(page)
		page.visible = shown and i == _section
		(section_buttons.get_child(i) as Button).visible = shown

	for row in bus_rows.get_children():
		if(row is ConfigBusRow and row != bus_row_template):
			(row as ConfigBusRow).slider.visible = show_bus_volumes
			(row as ConfigBusRow).value_label.visible = show_bus_volumes
			(row as ConfigBusRow).mute_check_box.visible = show_bus_muted

	if(not _get_shown_sections().has(_section) and not _get_shown_sections().is_empty()):
		_select_section(_get_shown_sections()[0])


#region Options
## Shows the rows under node whose option is enabled, and hides the containers with rows but none shown. Returns
## whether any row is shown
func _update_shown_rows(node : Node) -> bool:
	var any_shown : bool = false

	for child in node.get_children():
		if(child == input_row_template or child == bus_row_template):
			continue

		if(child is ConfigRow):
			var row_shown : bool = _is_row_shown(child as ConfigRow)
			(child as ConfigRow).visible = row_shown
			any_shown = any_shown or row_shown
		elif(child is Container and _has_rows(child)):
			var container_shown : bool = _update_shown_rows(child)
			(child as Container).visible = container_shown
			any_shown = any_shown or container_shown

	return any_shown


func _is_row_shown(row : ConfigRow) -> bool:
	if(row is ConfigBusRow):
		return show_bus_volumes or show_bus_muted
	return _is_shown(row.get_option_key())


## The export show_<key> is true, or there isn't one
func _is_shown(key : StringName) -> bool:
	var export_name : StringName = StringName("show_" + key)
	return get(export_name) if export_name in self else true


func _has_rows(node : Node) -> bool:
	for child in node.get_children():
		if((child is ConfigRow and child != input_row_template and child != bus_row_template) or _has_rows(child)):
			return true
	return false


## A row for each remappable action, copies of the template
func _build_input_rows() -> void:
	for action in _get_remappable_actions():
		var row : ConfigInputRow = input_row_template.duplicate()
		row.name = String(action).to_pascal_case()
		row.action = action
		row.visible = true
		input_rows.add_child(row)
		row.name_label.text = action_names.get(action, String(action).trim_prefix("ui_").capitalize())
		row.capture_requested.connect(_start_capture)


## A row for each audio bus of the project, copies of the template
func _build_bus_rows() -> void:
	for bus in Config.get_audio_buses():
		if(hidden_audio_buses.has(bus)):
			continue
		var row : ConfigBusRow = bus_row_template.duplicate()
		row.name = String(bus).to_pascal_case()
		row.bus = bus
		row.visible = true
		bus_rows.add_child(row)
		row.name_label.text = bus


func _get_remappable_actions() -> Array[StringName]:
	if(not remappable_actions.is_empty()):
		return remappable_actions.filter(func(action : StringName) -> bool: return InputMap.has_action(action))

	var actions : Array[StringName] = []

	for action in InputMap.get_actions():
		# The built-in actions of Godot have a default value in the project settings, the ones made in the project don't
		if(ProjectSettings.has_setting("input/" + action) and ProjectSettings.property_get_revert("input/" + action) == null):
			actions.append(action)

	return actions
#endregion


#region Sections
## Indexes of the sections with options shown
func _get_shown_sections() -> Array[int]:
	var shown : Array[int] = []
	for i in section_buttons.get_child_count():
		if((section_buttons.get_child(i) as Button).visible):
			shown.append(i)
	return shown


func _change_section(offset : int) -> void:
	var shown : Array[int] = _get_shown_sections()
	if(shown.is_empty()):
		return

	var index : int = maxi(shown.find(_section), 0)
	_select_section(shown[wrapi(index + offset, 0, shown.size())])

	# Following the controller or the keyboard, the focus stays on the bar
	if(get_viewport().gui_get_focus_owner() != null):
		focus_first()


func _select_section(index : int) -> void:
	_stop_capture()
	_section = index

	for i in pages.get_child_count():
		var button : Button = section_buttons.get_child(i)
		(pages.get_child(i) as Control).visible = i == index and button.visible
		button.set_pressed_no_signal(i == index)

	scroll.scroll_vertical = 0
#endregion


#region State
func _refresh() -> void:
	var data : ConfigData = Config.data
	# The resolution is the size of the window, the other modes take the one of the screen
	_set_row_editable(&"resolution", data.window_mode == ConfigData.WindowMode.WINDOWED)
	_set_row_editable(&"screen", DisplayServer.get_screen_count() > 1)
	# FSR is only in the Forward+ renderer
	var forward_plus : bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	_set_row_editable(&"upscaling_mode", forward_plus)
	_set_row_editable(&"fsr_sharpness", forward_plus and data.upscaling_mode != ConfigData.UpscalingMode.DISABLED)
	_set_row_editable(&"colorblind_intensity", data.colorblind_mode != ConfigData.ColorblindMode.DISABLED)
	_refresh_input_rows()


func _set_row_editable(property : StringName, editable : bool) -> void:
	for row in pages.find_children("*", "ConfigRow", true, false):
		if((row as ConfigRow).property == property):
			(row as ConfigRow).set_editable(editable)


func _refresh_input_rows() -> void:
	for row in input_rows.get_children():
		if(row is ConfigInputRow and row != input_row_template):
			(row as ConfigInputRow).set_capture_slot(_capture_slot if row == _capture_row else -1)


func _on_visibility_changed() -> void:
	if(not is_visible_in_tree()):
		_stop_capture()
	else:
		# Screens and audio devices can be connected while it is hidden
		for row in pages.find_children("*", "ConfigOptions", true, false):
			(row as ConfigOptions).refresh()
		_refresh()
#endregion


#region Controls
func _start_capture(row : ConfigInputRow, slot : ConfigData.BindingSlot) -> void:
	_capture_row = row
	_capture_slot = slot
	_refresh_input_rows()


func _stop_capture() -> void:
	if(_capture_row == null):
		return

	_capture_row = null
	_refresh_input_rows()


## Clean copy of event to add to an action: any device, a stick only in its direction. Null if it can't be one
func _make_binding(event : InputEvent) -> InputEvent:
	if(event is InputEventKey):
		var key_event : InputEventKey = event
		var binding : InputEventKey = InputEventKey.new()

		if(key_event.keycode != KEY_NONE):
			binding.keycode = key_event.keycode
		else:
			binding.physical_keycode = key_event.physical_keycode

		return binding

	if(event is InputEventMouseButton):
		var mouse_binding : InputEventMouseButton = InputEventMouseButton.new()
		mouse_binding.button_index = (event as InputEventMouseButton).button_index
		return mouse_binding

	if(event is InputEventJoypadButton):
		var button_binding : InputEventJoypadButton = InputEventJoypadButton.new()
		button_binding.device = -1
		button_binding.button_index = (event as InputEventJoypadButton).button_index
		return button_binding

	if(event is InputEventJoypadMotion):
		var motion : InputEventJoypadMotion = event

		if(absf(motion.axis_value) < CAPTURE_MOTION_THRESHOLD):
			return null

		var motion_binding : InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion_binding.device = -1
		motion_binding.axis = motion.axis
		motion_binding.axis_value = signf(motion.axis_value)
		return motion_binding

	return null
#endregion


static func _is_action_pressed(event : InputEvent, action : StringName) -> bool:
	return not action.is_empty() and InputMap.has_action(action) and event.is_action_pressed(action)


func _go_back() -> void:
	_stop_capture()
	back_requested.emit()


func _on_reset_controls_pressed() -> void:
	_stop_capture()
	Config.data.clear_bindings()


## Every option goes back to its default, the inputs of the actions too
func _on_reset_all_pressed() -> void:
	_stop_capture()
	Config.reset_to_defaults()
