class_name ConfigData
extends Resource
## Configuration of the game, saved by the [code]Config[/code] autoload as a config file through the SaveSystem
## (GRON). Every property emits [signal Resource.changed] when it is set to a different value: the Config autoload
## listens to it to apply and save it at once, so it can be changed at any moment (even in the middle of a level).
## [br][br]
## Most options are applied by the Config autoload. A few of them are only values for the game to read, because how
## they are applied depends on it: the sensitivities and their inversion ([method get_look_sensitivity]), the camera
## shake ([method get_camera_shake_scale]), the subtitles and [member pause_on_focus_lost] (read by SCN_PauseMenu).
## [member field_of_view] is applied to the cameras in the group [code]Config.FOV_GROUP[/code].
## [br][br]
## Volumes are linear: 0 is silence and 1 the volume of the bus as it is in the bus layout of the project.
## [br][br]
## Change them through the autoload, e.g. [code]Config.data.vsync_mode = ConfigData.VSyncMode.DISABLED[/code].

## Max value of the camera shake
const MAX_EFFECT_INTENSITY : float = 2.0
## Max value of the volumes, linear
const MAX_VOLUME : float = 1.0
## Max value of max_fps and background_max_fps
const MAX_FPS : int = 500
## Min and max value of the sensitivities, 1 is the default speed
const MIN_SENSITIVITY : float = 0.1
const MAX_SENSITIVITY : float = 3.0
## Min and max value of brightness, contrast and saturation, 1 is the environment as it was made
const MIN_ADJUSTMENT : float = 0.5
const MAX_ADJUSTMENT : float = 1.5
## Min and max value of render_scale, the part of the screen resolution the 3D is drawn at
const MIN_RENDER_SCALE : float = 0.25
const MAX_RENDER_SCALE : float = 1.0
## Min and max value of ui_scale
const MIN_UI_SCALE : float = 0.5
const MAX_UI_SCALE : float = 2.0
## Min and max value of field_of_view, vertical degrees
const MIN_FIELD_OF_VIEW : float = 50.0
const MAX_FIELD_OF_VIEW : float = 120.0
## Min and max value of joypad_deadzone
const MIN_DEADZONE : float = 0.05
const MAX_DEADZONE : float = 0.9

## Modes of the VSync, in the same order as DisplayServer.VSyncMode so they can be cast to it
enum VSyncMode {
	## Frames are drawn as soon as they are ready, can tear
	DISABLED,
	## Frames wait for the refresh of the screen, no tearing
	ENABLED,
	## Like ENABLED, but a late frame is drawn without waiting (tears instead of stuttering)
	ADAPTIVE,
	## Frames are drawn without limit and the screen shows the newest one, no tearing
	MAILBOX,
}

## Modes of the window
enum WindowMode {
	## A window with borders, of the size of resolution
	WINDOWED,
	## A window without borders that covers the whole screen (Window.MODE_FULLSCREEN)
	BORDERLESS,
	## Exclusive fullscreen, the game owns the screen (Window.MODE_EXCLUSIVE_FULLSCREEN)
	FULLSCREEN,
}

## How the 3D drawn at render_scale is scaled up to the screen, in the same order as Viewport.Scaling3DMode
enum UpscalingMode {
	## Simple bilinear scaling, blurry under 1
	DISABLED,
	## AMD FidelityFX Super Resolution 1, spatial
	FSR,
	## AMD FidelityFX Super Resolution 2, temporal. Also antialiases at render_scale 1
	FSR2,
}

## Antialiasing of the 3D
enum Antialiasing {
	DISABLED,
	## Fast approximate, screen space. Cheap and a bit blurry
	FXAA,
	## Subpixel morphological, screen space. Sharper than FXAA (not in the Compatibility renderer)
	SMAA,
	## Temporal, smooths the edges and the shimmering over the frames (not in the Compatibility renderer)
	TAA,
	## Multisample, only the edges of the geometry. Costly
	MSAA_2X,
	MSAA_4X,
}

## Levels of quality of each graphic option
enum QualityLevel {
	LOW,
	MEDIUM,
	HIGH,
}

## Presets of quality. Every one but CUSTOM sets every quality option to its level
enum QualityPreset {
	LOW,
	MEDIUM,
	HIGH,
	## The quality options were changed one by one
	CUSTOM,
}

## Levels of the shadows: off, or how far from the camera the ones of the sun are drawn (see Config.SHADOW_DISTANCE)
enum ShadowQuality {
	DISABLED,
	LOW,
	MEDIUM,
	HIGH,
}

## Icons (names) of the buttons of the controller shown in the interface
enum ControllerIcons {
	## Picked from the name of the connected controller, see Config.get_controller_icons()
	AUTOMATIC,
	XBOX,
	PLAYSTATION,
	NINTENDO,
}

## Filters that correct the colors for the types of color blindness
enum ColorblindMode {
	DISABLED,
	## Red-weak
	PROTANOPIA,
	## Green-weak
	DEUTERANOPIA,
	## Blue-weak
	TRITANOPIA,
}

## Slots of each action in input_bindings
enum BindingSlot {
	## Replaces the first key (or mouse button) of the action
	KEYBOARD,
	## Replaces the first button (or stick) of the controller of the action
	JOYPAD,
	## An extra input chosen by the player, none by default
	EXTRA,
}

@export_group("Game")
## Opens the pause menu when the window loses the focus (read by SCN_PauseMenu)
@export var pause_on_focus_lost : bool = true:
	set(value):
		if(pause_on_focus_lost != value):
			pause_on_focus_lost = value
			emit_changed()
## Vertical field of view of the cameras in the group Config.FOV_GROUP, in degrees
@export_range(MIN_FIELD_OF_VIEW, MAX_FIELD_OF_VIEW, 1.0) var field_of_view : float = 75.0:
	set(value):
		value = clampf(value, MIN_FIELD_OF_VIEW, MAX_FIELD_OF_VIEW)
		if(field_of_view != value):
			field_of_view = value
			emit_changed()
## Multiplies the shake of the camera, 0 disables it. Read by the game, see get_camera_shake_scale()
@export_range(0.0, MAX_EFFECT_INTENSITY, 0.05) var camera_shake_intensity : float = 1.0:
	set(value):
		value = clampf(value, 0.0, MAX_EFFECT_INTENSITY)
		if(camera_shake_intensity != value):
			camera_shake_intensity = value
			emit_changed()

@export_group("Mouse and Keyboard")
## Multiplies the speed of the camera with the mouse and the keyboard. 1 is the default speed
@export_range(MIN_SENSITIVITY, MAX_SENSITIVITY, 0.05) var mouse_sensitivity : float = 1.0:
	set(value):
		value = clampf(value, MIN_SENSITIVITY, MAX_SENSITIVITY)
		if(mouse_sensitivity != value):
			mouse_sensitivity = value
			emit_changed()
## Multiplies mouse_sensitivity on the horizontal axis
@export_range(MIN_SENSITIVITY, MAX_SENSITIVITY, 0.05) var mouse_sensitivity_horizontal : float = 1.0:
	set(value):
		value = clampf(value, MIN_SENSITIVITY, MAX_SENSITIVITY)
		if(mouse_sensitivity_horizontal != value):
			mouse_sensitivity_horizontal = value
			emit_changed()
## Multiplies mouse_sensitivity on the vertical axis
@export_range(MIN_SENSITIVITY, MAX_SENSITIVITY, 0.05) var mouse_sensitivity_vertical : float = 1.0:
	set(value):
		value = clampf(value, MIN_SENSITIVITY, MAX_SENSITIVITY)
		if(mouse_sensitivity_vertical != value):
			mouse_sensitivity_vertical = value
			emit_changed()
## Inverts the horizontal axis of the camera with the mouse
@export var invert_mouse_x : bool = false:
	set(value):
		if(invert_mouse_x != value):
			invert_mouse_x = value
			emit_changed()
## Inverts the vertical axis of the camera with the mouse
@export var invert_mouse_y : bool = false:
	set(value):
		if(invert_mouse_y != value):
			invert_mouse_y = value
			emit_changed()

@export_group("Controller")
## Multiplies the speed of the camera with the controller. 1 is the default speed
@export_range(MIN_SENSITIVITY, MAX_SENSITIVITY, 0.05) var joypad_sensitivity : float = 1.0:
	set(value):
		value = clampf(value, MIN_SENSITIVITY, MAX_SENSITIVITY)
		if(joypad_sensitivity != value):
			joypad_sensitivity = value
			emit_changed()
## Multiplies joypad_sensitivity on the horizontal axis
@export_range(MIN_SENSITIVITY, MAX_SENSITIVITY, 0.05) var joypad_sensitivity_horizontal : float = 1.0:
	set(value):
		value = clampf(value, MIN_SENSITIVITY, MAX_SENSITIVITY)
		if(joypad_sensitivity_horizontal != value):
			joypad_sensitivity_horizontal = value
			emit_changed()
## Multiplies joypad_sensitivity on the vertical axis
@export_range(MIN_SENSITIVITY, MAX_SENSITIVITY, 0.05) var joypad_sensitivity_vertical : float = 1.0:
	set(value):
		value = clampf(value, MIN_SENSITIVITY, MAX_SENSITIVITY)
		if(joypad_sensitivity_vertical != value):
			joypad_sensitivity_vertical = value
			emit_changed()
## Inverts the horizontal axis of the camera with the controller
@export var invert_joypad_x : bool = false:
	set(value):
		if(invert_joypad_x != value):
			invert_joypad_x = value
			emit_changed()
## Inverts the vertical axis of the camera with the controller
@export var invert_joypad_y : bool = false:
	set(value):
		if(invert_joypad_y != value):
			invert_joypad_y = value
			emit_changed()
## Deadzone of every action with a stick or a trigger: how far they have to be moved to count
@export_range(MIN_DEADZONE, MAX_DEADZONE, 0.01) var joypad_deadzone : float = 0.2:
	set(value):
		value = clampf(value, MIN_DEADZONE, MAX_DEADZONE)
		if(joypad_deadzone != value):
			joypad_deadzone = value
			emit_changed()
## Multiplies the vibration of the controller, 0 disables it. See Config.vibrate()
@export_range(0.0, 1.0, 0.01) var vibration_intensity : float = 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if(vibration_intensity != value):
			vibration_intensity = value
			emit_changed()

@export_group("Controls")
## Inputs chosen by the player for each action: an array with an InputEvent (or null) for each BindingSlot. A null
## KEYBOARD or JOYPAD keeps the input of the action in the project, a null EXTRA adds nothing.
## The actions that aren't here keep the inputs of the project. See get_binding() and set_binding()
@export var input_bindings : Dictionary[StringName, Array] = {}

@export_group("Display")
## Mode of the window
@export var window_mode : WindowMode = WindowMode.WINDOWED:
	set(value):
		value = clampi(value, WindowMode.WINDOWED, WindowMode.FULLSCREEN) as WindowMode
		if(window_mode != value):
			window_mode = value
			emit_changed()
## Screen (monitor) the window is in, -1 keeps the one the system opens it in
@export var screen : int = -1:
	set(value):
		value = maxi(value, -1)
		if(screen != value):
			screen = value
			emit_changed()
## Size of the window, in pixels. Only applied to the windowed mode. Zero keeps the size of the project
@export var resolution : Vector2i = Vector2i.ZERO:
	set(value):
		value = value.max(Vector2i.ZERO)
		if(resolution != value):
			resolution = value
			emit_changed()
## Synchronization of the frames with the refresh of the screen
@export var vsync_mode : VSyncMode = VSyncMode.ENABLED:
	set(value):
		value = clampi(value, VSyncMode.DISABLED, VSyncMode.MAILBOX) as VSyncMode
		if(vsync_mode != value):
			vsync_mode = value
			emit_changed()
## Max frames per second, 0 is unlimited. Also applied with VSync, it can only limit them below the refresh rate
@export_range(0, MAX_FPS, 1) var max_fps : int = 0:
	set(value):
		value = clampi(value, 0, MAX_FPS)
		if(max_fps != value):
			max_fps = value
			emit_changed()
## Max frames per second while the window doesn't have the focus, 0 is max_fps
@export_range(0, MAX_FPS, 1) var background_max_fps : int = 30:
	set(value):
		value = clampi(value, 0, MAX_FPS)
		if(background_max_fps != value):
			background_max_fps = value
			emit_changed()
## Part of the resolution of the screen the 3D is drawn at, then scaled up with upscaling_mode. The interface is
## always drawn at the resolution of the screen
@export_range(MIN_RENDER_SCALE, MAX_RENDER_SCALE, 0.01) var render_scale : float = 1.0:
	set(value):
		value = clampf(value, MIN_RENDER_SCALE, MAX_RENDER_SCALE)
		if(render_scale != value):
			render_scale = value
			emit_changed()
## How the 3D is scaled up from render_scale to the screen
@export var upscaling_mode : UpscalingMode = UpscalingMode.DISABLED:
	set(value):
		value = clampi(value, UpscalingMode.DISABLED, UpscalingMode.FSR2) as UpscalingMode
		if(upscaling_mode != value):
			upscaling_mode = value
			emit_changed()
## Sharpness of FSR, 0 is the sharpest and 2 the softest
@export_range(0.0, 2.0, 0.01) var fsr_sharpness : float = 0.2:
	set(value):
		value = clampf(value, 0.0, 2.0)
		if(fsr_sharpness != value):
			fsr_sharpness = value
			emit_changed()
## Multiplies the brightness of the environments, 1 is the brightness they were made with
@export_range(MIN_ADJUSTMENT, MAX_ADJUSTMENT, 0.01) var brightness : float = 1.0:
	set(value):
		value = clampf(value, MIN_ADJUSTMENT, MAX_ADJUSTMENT)
		if(brightness != value):
			brightness = value
			emit_changed()
## Multiplies the contrast of the environments, 1 is the contrast they were made with
@export_range(MIN_ADJUSTMENT, MAX_ADJUSTMENT, 0.01) var contrast : float = 1.0:
	set(value):
		value = clampf(value, MIN_ADJUSTMENT, MAX_ADJUSTMENT)
		if(contrast != value):
			contrast = value
			emit_changed()
## Multiplies the saturation of the environments, 1 is the saturation they were made with
@export_range(MIN_ADJUSTMENT, MAX_ADJUSTMENT, 0.01) var saturation : float = 1.0:
	set(value):
		value = clampf(value, MIN_ADJUSTMENT, MAX_ADJUSTMENT)
		if(saturation != value):
			saturation = value
			emit_changed()
## Shows the frames per second in a corner of the screen
@export var show_fps : bool = false:
	set(value):
		if(show_fps != value):
			show_fps = value
			emit_changed()

@export_group("Effects")
## Glow (bloom) of the environments that use it. Disabled, no environment uses it
@export var glow_enabled : bool = true:
	set(value):
		if(glow_enabled != value):
			glow_enabled = value
			emit_changed()
## Film grain over the whole screen
@export var film_grain_enabled : bool = false:
	set(value):
		if(film_grain_enabled != value):
			film_grain_enabled = value
			emit_changed()

@export_group("Quality")
## Sets every quality option below to its level, but CUSTOM. Changing one of them makes it CUSTOM. Declared before
## them, so it is loaded first and the custom levels loaded after it are kept
@export var quality_preset : QualityPreset = QualityPreset.HIGH:
	set(value):
		value = clampi(value, QualityPreset.LOW, QualityPreset.CUSTOM) as QualityPreset
		if(quality_preset == value):
			return
		quality_preset = value
		if(value != QualityPreset.CUSTOM):
			_set_quality_level(value as int as QualityLevel)
		# Made CUSTOM by a quality option, which emits the change itself
		if(not _applying_preset):
			emit_changed()
## Antialiasing of the 3D
@export var antialiasing : Antialiasing = Antialiasing.SMAA:
	set(value):
		value = clampi(value, Antialiasing.DISABLED, Antialiasing.MSAA_4X) as Antialiasing
		if(antialiasing != value):
			antialiasing = value
			_on_quality_changed()
## Quality of the screen space effects (ambient occlusion, glow...)
@export var post_process_quality : QualityLevel = QualityLevel.HIGH:
	set(value):
		value = _clamp_quality(value)
		if(post_process_quality != value):
			post_process_quality = value
			_on_quality_changed()
## Resolution of the textures, lower ones use smaller mipmaps
@export var texture_quality : QualityLevel = QualityLevel.HIGH:
	set(value):
		value = _clamp_quality(value)
		if(texture_quality != value):
			texture_quality = value
			_on_quality_changed()
## Anisotropic filtering of the textures, sharper at grazing angles
@export var texture_filtering : QualityLevel = QualityLevel.HIGH:
	set(value):
		value = _clamp_quality(value)
		if(texture_filtering != value):
			texture_filtering = value
			_on_quality_changed()
## Detail of the meshes with LODs, lower ones switch to simpler versions closer to the camera
@export var mesh_quality : QualityLevel = QualityLevel.HIGH:
	set(value):
		value = _clamp_quality(value)
		if(mesh_quality != value):
			mesh_quality = value
			_on_quality_changed()
## Quality of the global illumination (SDFGI, VoxelGI and SSIL) of the environments that use it
@export var global_illumination_quality : QualityLevel = QualityLevel.HIGH:
	set(value):
		value = _clamp_quality(value)
		if(global_illumination_quality != value):
			global_illumination_quality = value
			_on_quality_changed()
## Resolution of the volumetric fog of the environments that use it
@export var volumetric_quality : QualityLevel = QualityLevel.HIGH:
	set(value):
		value = _clamp_quality(value)
		if(volumetric_quality != value):
			volumetric_quality = value
			_on_quality_changed()
## Shadows: off, or the distance the ones of the sun are drawn to, see Config.SHADOW_DISTANCE. Never farther than the
## light draws them
@export var shadow_quality : ShadowQuality = ShadowQuality.HIGH:
	set(value):
		value = clampi(value, ShadowQuality.DISABLED, ShadowQuality.HIGH) as ShadowQuality
		if(shadow_quality != value):
			shadow_quality = value
			_on_quality_changed()
## Size of the shadow atlases
@export var shadow_resolution : QualityLevel = QualityLevel.HIGH:
	set(value):
		value = _clamp_quality(value)
		if(shadow_resolution != value):
			shadow_resolution = value
			_on_quality_changed()
## Softness (samples) of the edges of the shadows
@export var shadow_filtering : QualityLevel = QualityLevel.HIGH:
	set(value):
		value = _clamp_quality(value)
		if(shadow_filtering != value):
			shadow_filtering = value
			_on_quality_changed()
## Splits of the shadows of the sun, more are sharper close to the camera. Never more than the light was made with
@export var shadow_detail : QualityLevel = QualityLevel.HIGH:
	set(value):
		value = _clamp_quality(value)
		if(shadow_detail != value):
			shadow_detail = value
			_on_quality_changed()
## Screen space ambient occlusion of the environments that use it. Disabled, no environment uses it
@export var ssao_enabled : bool = true:
	set(value):
		if(ssao_enabled != value):
			ssao_enabled = value
			_on_quality_changed()
## Screen space indirect lighting of the environments that use it. Disabled, no environment uses it
@export var ssil_enabled : bool = true:
	set(value):
		if(ssil_enabled != value):
			ssil_enabled = value
			_on_quality_changed()
## Screen space reflections of the environments that use them. Disabled, no environment uses them
@export var ssr_enabled : bool = true:
	set(value):
		if(ssr_enabled != value):
			ssr_enabled = value
			_on_quality_changed()

@export_group("Audio")
## Volume of each audio bus by its name, linear. The buses that aren't here are at 1 (see Config.get_audio_buses())
@export var bus_volumes : Dictionary[StringName, float] = {}
## Muted audio buses by their name. The buses that aren't here aren't muted
@export var bus_muted : Dictionary[StringName, bool] = {}
## Mixes both channels of the Master bus into one, for players that only hear from one side
@export var mono_audio : bool = false:
	set(value):
		if(mono_audio != value):
			mono_audio = value
			emit_changed()
## Name of the audio output device (see AudioServer.get_output_device_list()), "Default" for the one of the system
@export var audio_output_device : String = "Default":
	set(value):
		if(value.is_empty()):
			value = "Default"
		if(audio_output_device != value):
			audio_output_device = value
			emit_changed()
## Mutes the game while the window doesn't have the focus
@export var mute_in_background : bool = false:
	set(value):
		if(mute_in_background != value):
			mute_in_background = value
			emit_changed()

@export_group("Interface")
## Locale of the texts (es, en...), empty for the one of the system. See Config.get_languages()
@export var language : String = "":
	set(value):
		if(language != value):
			language = value
			emit_changed()
## Scale of the interface (and its texts), not of the 3D
@export_range(MIN_UI_SCALE, MAX_UI_SCALE, 0.05) var ui_scale : float = 1.0:
	set(value):
		value = clampf(value, MIN_UI_SCALE, MAX_UI_SCALE)
		if(ui_scale != value):
			ui_scale = value
			emit_changed()
## Names of the buttons of the controller shown in the interface
@export var controller_icons : ControllerIcons = ControllerIcons.AUTOMATIC:
	set(value):
		value = clampi(value, ControllerIcons.AUTOMATIC, ControllerIcons.NINTENDO) as ControllerIcons
		if(controller_icons != value):
			controller_icons = value
			emit_changed()
## Shows the subtitles. Read by the game
@export var subtitles_enabled : bool = true:
	set(value):
		if(subtitles_enabled != value):
			subtitles_enabled = value
			emit_changed()

@export_group("Accessibility")
## Filter over the whole screen that corrects the colors for a type of color blindness
@export var colorblind_mode : ColorblindMode = ColorblindMode.DISABLED:
	set(value):
		value = clampi(value, ColorblindMode.DISABLED, ColorblindMode.TRITANOPIA) as ColorblindMode
		if(colorblind_mode != value):
			colorblind_mode = value
			emit_changed()
## Strength of the filter of colorblind_mode
@export_range(0.0, 1.0, 0.01) var colorblind_intensity : float = 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if(colorblind_intensity != value):
			colorblind_intensity = value
			emit_changed()

## The quality options are being set by quality_preset, they don't make it CUSTOM
var _applying_preset : bool = false


#region Game values
## Scale of the camera shake to apply
func get_camera_shake_scale() -> float:
	return camera_shake_intensity


## Sensitivity of the camera on each axis (horizontal in x, vertical in y), with the mouse and keyboard or with the
## controller. Negative on the inverted axes: multiply the movement of the camera by it
func get_look_sensitivity(joypad : bool) -> Vector2:
	if(joypad):
		return Vector2(joypad_sensitivity_horizontal * (-1.0 if invert_joypad_x else 1.0),
				joypad_sensitivity_vertical * (-1.0 if invert_joypad_y else 1.0)) * joypad_sensitivity
	return Vector2(mouse_sensitivity_horizontal * (-1.0 if invert_mouse_x else 1.0),
			mouse_sensitivity_vertical * (-1.0 if invert_mouse_y else 1.0)) * mouse_sensitivity
#endregion


#region Audio
## Volume of the bus, linear. 1 if it was never changed
func get_bus_volume(bus : StringName) -> float:
	return bus_volumes.get(bus, 1.0)


## Sets the volume of the bus, linear. Emits changed, the dictionary doesn't emit it by itself
func set_bus_volume(bus : StringName, volume : float) -> void:
	volume = clampf(volume, 0.0, MAX_VOLUME)
	if(is_equal_approx(get_bus_volume(bus), volume)):
		return
	bus_volumes[bus] = volume
	emit_changed()


func is_bus_muted(bus : StringName) -> bool:
	return bus_muted.get(bus, false)


## Mutes or unmutes the bus. Emits changed, the dictionary doesn't emit it by itself
func set_bus_muted(bus : StringName, muted : bool) -> void:
	if(is_bus_muted(bus) == muted):
		return
	if(muted):
		bus_muted[bus] = true
	else:
		bus_muted.erase(bus)
	emit_changed()
#endregion


#region Controls
## Input chosen by the player for slot of action, null if it has none (the input of the project is used)
func get_binding(action : StringName, slot : BindingSlot) -> InputEvent:
	var slots : Array = input_bindings.get(action, [])
	return slots[slot] as InputEvent if slot < slots.size() else null


## Sets the input of slot of action, null goes back to the input of the project. Emits changed, the dictionary
## doesn't emit it by itself
func set_binding(action : StringName, slot : BindingSlot, event : InputEvent) -> void:
	var slots : Array = input_bindings.get(action, []).duplicate()
	slots.resize(BindingSlot.size())
	if(slots[slot] == event):
		return
	slots[slot] = event
	if(slots.all(func(slot_event : Variant) -> bool: return slot_event == null)):
		input_bindings.erase(action)
	else:
		input_bindings[action] = slots
	emit_changed()


## Every action goes back to the inputs of the project
func clear_bindings() -> void:
	if(input_bindings.is_empty()):
		return
	input_bindings.clear()
	emit_changed()
#endregion


#region Quality
func _set_quality_level(level : QualityLevel) -> void:
	_applying_preset = true
	antialiasing = [Antialiasing.DISABLED, Antialiasing.FXAA, Antialiasing.SMAA][level]
	post_process_quality = level
	texture_quality = level
	texture_filtering = level
	mesh_quality = level
	global_illumination_quality = level
	volumetric_quality = level
	shadow_resolution = level
	shadow_filtering = level
	shadow_detail = level
	# The presets never turn the shadows off: LOW is the first level with them
	shadow_quality = (level + 1) as ShadowQuality
	ssao_enabled = level != QualityLevel.LOW
	ssil_enabled = level == QualityLevel.HIGH
	ssr_enabled = level == QualityLevel.HIGH
	_applying_preset = false


## A quality option changed: the preset is no longer the one chosen, unless the preset is setting it
func _on_quality_changed() -> void:
	if(_applying_preset):
		return
	if(quality_preset != QualityPreset.CUSTOM):
		# Without emitting the change, it is emitted below once
		_applying_preset = true
		quality_preset = QualityPreset.CUSTOM
		_applying_preset = false
	emit_changed()


static func _clamp_quality(value : int) -> QualityLevel:
	return clampi(value, QualityLevel.LOW, QualityLevel.HIGH) as QualityLevel
#endregion
