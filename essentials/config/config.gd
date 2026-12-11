extends Node
## Autoload (named Config) that loads the configuration of the game from its config file (through the SaveSystem and
## GRON) and applies it: the window, the screen, the resolution, the VSync, the FPS limits, the graphic quality, the
## adjustments of the environments, the effects over the screen, the audio buses and the output device, the language,
## the scale of the interface, the deadzone and the inputs of the actions. It applies it again and saves it every time
## it changes, so changing a value of [member data] is all it takes.
## [br][br]
## The audio buses are detected from the bus layout of the project: every bus gets a volume and a mute, see
## [method get_audio_buses].
## The quality options of the environments and the lights are applied to every WorldEnvironment, Camera3D (with its own
## environment) and light that enters the tree, and they can only lower what they were made with.
## The quality of the root viewport is set here; add a SubViewport to the group [constant VIEWPORT_GROUP] for it to get
## the same one (split screen...). Add a Camera3D to the group [constant FOV_GROUP] for it to get the field of view.
## [br][br]
## Some values are only read by the game (sensitivities, camera shake, subtitles...), see [ConfigData]. Listen to
## [signal config_changed] to apply them. The vibration is applied by whoever calls [method vibrate].
## [br][br]
## Requires the SaveSystem autoload. Change the configuration with the properties of data, e.g.
## [code]Config.data.vsync_mode = ConfigData.VSyncMode.DISABLED[/code]

## Emitted after the configuration changed and was applied
signal config_changed(data : ConfigData)
## Emitted when the player goes from the mouse and keyboard to the controller or back, see is_using_joypad()
signal input_device_changed(joypad : bool)

## Name of the config file, inside SaveSystem.save_directory
const FILE_NAME : String = "config"
## Seconds after the last change before the configuration is saved, so dragging a slider doesn't write on every step
const SAVE_DELAY : float = 0.5
## Locale used when the one of the system has no translation
const FALLBACK_LANGUAGE : String = "en"
## Name of each language in itself. The ones that aren't here show the name of TranslationServer, in English
const LANGUAGE_NAMES : Dictionary[String, String] = {
	"ar": "العربية",
	"ca": "Català",
	"de": "Deutsch",
	"en": "English",
	"es": "Español",
	"eu": "Euskara",
	"fr": "Français",
	"gl": "Galego",
	"it": "Italiano",
	"ja": "日本語",
	"ko": "한국어",
	"nl": "Nederlands",
	"pl": "Polski",
	"pt": "Português",
	"ru": "Русский",
	"tr": "Türkçe",
	"uk": "Українська",
	"zh": "中文",
}
## Sizes of the window offered by the menu (the ones that fit in the screen), see ConfigOptions
const RESOLUTIONS : Array[Vector2i] = [
	Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1366, 768), Vector2i(1440, 900),
	Vector2i(1600, 900), Vector2i(1680, 1050), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1440),
	Vector2i(2560, 1600), Vector2i(3840, 2160),
]
## Cameras in this group get the field of view of the configuration
const FOV_GROUP : StringName = &"config_fov"
## SubViewports in this group get the quality of the configuration, like the root viewport
const VIEWPORT_GROUP : StringName = &"config_viewport"
## Layers of the overlays: the film grain over the game and under the menus (the pause menu is at 100), the colorblind
## filter and the FPS over everything
const FILM_GRAIN_LAYER : int = 90
const COLORBLIND_LAYER : int = 126
const FPS_LAYER : int = 127
## Seconds between updates of the FPS counter
const FPS_UPDATE_INTERVAL : float = 0.25
## Strength the stick has to be moved to count as using the controller
const JOYPAD_MOTION_THRESHOLD : float = 0.3
const FILM_GRAIN_SHADER : Shader = preload("shaders/film_grain.gdshader")
const COLORBLIND_SHADER : Shader = preload("shaders/colorblind_filter.gdshader")

## Names of the buttons of the controller (JoyButton) for each ConfigData.ControllerIcons but AUTOMATIC
const JOY_BUTTON_NAMES : Dictionary[ConfigData.ControllerIcons, Array] = {
	ConfigData.ControllerIcons.XBOX: ["A", "B", "X", "Y", "View", "Xbox", "Menu", "LS", "RS", "LB", "RB",
			"D-Pad ↑", "D-Pad ↓", "D-Pad ←", "D-Pad →", "Share"],
	ConfigData.ControllerIcons.PLAYSTATION: ["✕", "○", "□", "△", "Create", "PS", "Options", "L3", "R3", "L1", "R1",
			"D-Pad ↑", "D-Pad ↓", "D-Pad ←", "D-Pad →", "Mic"],
	ConfigData.ControllerIcons.NINTENDO: ["B", "A", "Y", "X", "-", "Home", "+", "LS", "RS", "L", "R",
			"D-Pad ↑", "D-Pad ↓", "D-Pad ←", "D-Pad →", "Capture"],
}
## Names of the triggers (JoyAxis 4 and 5) for each ConfigData.ControllerIcons but AUTOMATIC
const JOY_TRIGGER_NAMES : Dictionary[ConfigData.ControllerIcons, Array] = {
	ConfigData.ControllerIcons.XBOX: ["LT", "RT"],
	ConfigData.ControllerIcons.PLAYSTATION: ["L2", "R2"],
	ConfigData.ControllerIcons.NINTENDO: ["ZL", "ZR"],
}

## Values of each ConfigData.QualityLevel (low, medium, high)
const SSAO_QUALITY : Array[RenderingServer.EnvironmentSSAOQuality] = [
	RenderingServer.ENV_SSAO_QUALITY_LOW,
	RenderingServer.ENV_SSAO_QUALITY_MEDIUM,
	RenderingServer.ENV_SSAO_QUALITY_HIGH,
]
const SSIL_QUALITY : Array[RenderingServer.EnvironmentSSILQuality] = [
	RenderingServer.ENV_SSIL_QUALITY_LOW,
	RenderingServer.ENV_SSIL_QUALITY_MEDIUM,
	RenderingServer.ENV_SSIL_QUALITY_HIGH,
]
## Bias of the mipmaps of the textures, higher picks smaller ones
const TEXTURE_MIPMAP_BIAS : Array[float] = [1.0, 0.5, 0.0]
const ANISOTROPIC_FILTERING : Array[Viewport.AnisotropicFiltering] = [
	Viewport.ANISOTROPY_2X,
	Viewport.ANISOTROPY_4X,
	Viewport.ANISOTROPY_16X,
]
## Screen size error (in pixels) to switch to a simpler LOD, higher switches sooner
const MESH_LOD_THRESHOLD : Array[float] = [4.0, 2.0, 1.0]
const SDFGI_RAY_COUNT : Array[RenderingServer.EnvironmentSDFGIRayCount] = [
	RenderingServer.ENV_SDFGI_RAY_COUNT_8,
	RenderingServer.ENV_SDFGI_RAY_COUNT_32,
	RenderingServer.ENV_SDFGI_RAY_COUNT_64,
]
## Size of the froxel grid of the volumetric fog, in width and height (x) and depth (y)
const VOLUMETRIC_FOG_SIZE : Array[Vector2i] = [Vector2i(48, 48), Vector2i(64, 64), Vector2i(128, 128)]
## Size of the shadow atlases, in pixels
const SHADOW_ATLAS_SIZE : Array[int] = [1024, 2048, 4096]
const SHADOW_FILTER_QUALITY : Array[RenderingServer.ShadowQuality] = [
	RenderingServer.SHADOW_QUALITY_SOFT_LOW,
	RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
	RenderingServer.SHADOW_QUALITY_SOFT_HIGH,
]
## Max splits of the shadows of the sun, the mode of the light is never raised above the one it was made with
const SHADOW_DETAIL_MODE : Array[DirectionalLight3D.ShadowMode] = [
	DirectionalLight3D.SHADOW_ORTHOGONAL,
	DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
	DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
]
## Meters the shadows of the sun are drawn to for each ConfigData.ShadowQuality (off, low, medium, high). The high one
## is the distance of the light
const SHADOW_DISTANCE : Array[float] = [0.0, 150.0, 400.0, INF]

## Metadata keys where the values of the environments and lights are kept before the configuration changes them
const META_ENVIRONMENT : StringName = &"config_environment"
const META_LIGHT : StringName = &"config_light"

## Current configuration. Replacing it applies and saves the new one
var data : ConfigData:
	set(value):
		if(value == null):
			value = ConfigData.new()
		if(data == value):
			return
		if(data != null and data.changed.is_connected(_on_data_changed)):
			data.changed.disconnect(_on_data_changed)
		data = value
		data.changed.connect(_on_data_changed)
		if(is_node_ready()):
			_on_data_changed()

var _save_timer : Timer
## Inputs of every action of the project, before the bindings of the player replace some of them
var _default_events : Dictionary[StringName, Array] = {}
var _using_joypad : bool = false
var _focused : bool = true
var _film_grain : ColorRect
var _colorblind_filter : ColorRect
var _fps_label : Label
var _fps_elapsed : float = 0.0
## Volume of each bus in the bus layout, linear, by its name: the volume of the configuration multiplies it
var _layout_volumes : Dictionary[StringName, float] = {}
## Index of the effect that mixes the Master bus into mono, -1 if it wasn't added
var _mono_effect_index : int = -1
## Values last applied to the renderer and to the tree, see _get_rendering_values() and _get_tree_values(). Applying
## them again on every change (dragging a slider) would rebuild the shadow atlases and go through the whole tree
var _applied_rendering_values : Array = []
var _applied_tree_values : Array = []


func _ready() -> void:
	# Keeps tracking the device and the focus while the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DELAY
	_save_timer.timeout.connect(save)
	add_child(_save_timer)

	_store_default_events()
	_store_layout_volumes()
	_create_overlays()
	_create_mono_effect()
	get_tree().node_added.connect(_on_node_added)
	AudioServer.bus_layout_changed.connect(_on_bus_layout_changed)

	data = _load()
	apply()


func _notification(what : int) -> void:
	match what:
		# The game can close before the delayed save
		NOTIFICATION_WM_CLOSE_REQUEST:
			if(is_instance_valid(_save_timer) and not _save_timer.is_stopped()):
				_save_timer.stop()
				save()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_focused = what == NOTIFICATION_APPLICATION_FOCUS_IN
			if(data != null):
				_apply_max_fps()
				_apply_bus(AudioServer.get_bus_name(0))


func _input(event : InputEvent) -> void:
	var joypad : bool = _using_joypad

	if(event is InputEventJoypadButton):
		joypad = true
	elif(event is InputEventJoypadMotion):
		joypad = joypad or absf((event as InputEventJoypadMotion).axis_value) >= JOYPAD_MOTION_THRESHOLD
	elif(event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion):
		joypad = false

	if(joypad != _using_joypad):
		_using_joypad = joypad
		input_device_changed.emit(joypad)


func _process(delta : float) -> void:
	if(not _fps_label.visible):
		return
	_fps_elapsed += delta
	if(_fps_elapsed >= FPS_UPDATE_INTERVAL):
		_fps_elapsed = 0.0
		_fps_label.text = str(roundi(Engine.get_frames_per_second())) + " FPS"


## Saves the configuration into its config file now. Returns whether it could be saved
func save() -> bool:
	return SaveSystem.save_resource(data, FILE_NAME, SaveSystem.FileFormat.CONFIG)


## Applies the whole configuration. Called by itself every time it changes
func apply() -> void:
	# Recording with the Movie Maker the window keeps the size of the command line: it is the size of the video, and it
	# can't change while recording
	if(not OS.has_feature("movie")):
		_apply_window()

	_apply_vsync()
	_apply_max_fps()
	apply_viewport(get_tree().root)

	for viewport in get_tree().get_nodes_in_group(VIEWPORT_GROUP):
		if(viewport is Viewport):
			apply_viewport(viewport as Viewport)

	if(_get_rendering_values() != _applied_rendering_values):
		_applied_rendering_values = _get_rendering_values()
		_apply_rendering_quality()

	if(_get_tree_values() != _applied_tree_values):
		_applied_tree_values = _get_tree_values()
		_apply_to_tree()

	_apply_overlays()

	for bus in get_audio_buses():
		_apply_bus(bus)

	_apply_mono()
	_apply_output_device()
	_apply_language()
	get_tree().root.content_scale_factor = data.ui_scale
	_apply_input_bindings()


## Goes back to the default configuration
func reset_to_defaults() -> void:
	data = ConfigData.new()


## Resolution of the 3D, its upscaling, antialiasing and quality options of a viewport. The root one and the ones in
## VIEWPORT_GROUP get them by themselves
## Options the renderer doesn't have fall back to the closest one it has (FSR and TAA are only in Forward+, the screen
## space antialiasing isn't in Compatibility)
func apply_viewport(viewport : Viewport) -> void:
	var method : String = RenderingServer.get_current_rendering_method()
	var forward_plus : bool = method == "forward_plus"
	var compatibility : bool = method == "gl_compatibility"

	viewport.scaling_3d_mode = data.upscaling_mode as int as Viewport.Scaling3DMode if forward_plus \
			else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = data.render_scale
	viewport.fsr_sharpness = data.fsr_sharpness
	viewport.texture_mipmap_bias = TEXTURE_MIPMAP_BIAS[data.texture_quality]
	viewport.anisotropic_filtering_level = ANISOTROPIC_FILTERING[data.texture_filtering]
	viewport.mesh_lod_threshold = MESH_LOD_THRESHOLD[data.mesh_quality]
	viewport.positional_shadow_atlas_size = SHADOW_ATLAS_SIZE[data.shadow_resolution]

	var antialiasing : ConfigData.Antialiasing = data.antialiasing

	if(antialiasing == ConfigData.Antialiasing.TAA and not forward_plus):
		antialiasing = ConfigData.Antialiasing.SMAA
	if(compatibility and (antialiasing == ConfigData.Antialiasing.FXAA or antialiasing == ConfigData.Antialiasing.SMAA)):
		antialiasing = ConfigData.Antialiasing.MSAA_2X

	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if antialiasing == ConfigData.Antialiasing.FXAA \
			else Viewport.SCREEN_SPACE_AA_SMAA if antialiasing == ConfigData.Antialiasing.SMAA \
			else Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.use_taa = antialiasing == ConfigData.Antialiasing.TAA
	viewport.msaa_3d = Viewport.MSAA_2X if antialiasing == ConfigData.Antialiasing.MSAA_2X \
			else Viewport.MSAA_4X if antialiasing == ConfigData.Antialiasing.MSAA_4X \
			else Viewport.MSAA_DISABLED


## The last input of the player came from a controller
func is_using_joypad() -> bool:
	return _using_joypad


## Vibrates the controller of the player with the vibration_intensity of the configuration. Strengths from 0 to 1,
## duration in seconds. With devices only those controllers vibrate, else every one connected while the player uses a
## controller
func vibrate(weak_strength : float, strong_strength : float, duration : float,
		devices : PackedInt32Array = PackedInt32Array()) -> void:
	if(data.vibration_intensity <= 0.0 or (devices.is_empty() and not _using_joypad)):
		return

	for device in (devices if not devices.is_empty() else PackedInt32Array(Input.get_connected_joypads())):
		Input.start_joy_vibration(device, clampf(weak_strength * data.vibration_intensity, 0.0, 1.0),
				clampf(strong_strength * data.vibration_intensity, 0.0, 1.0), duration)


#region Queries
## Names of the audio buses of the project, in the order of the bus layout. Each one has a volume and a mute in the
## configuration
func get_audio_buses() -> Array[StringName]:
	var buses : Array[StringName] = []
	for i in AudioServer.bus_count:
		buses.append(AudioServer.get_bus_name(i))
	return buses


## Locales with translations, the ones the language of the configuration can be
func get_languages() -> PackedStringArray:
	var languages : PackedStringArray = PackedStringArray()

	for locale in TranslationServer.get_loaded_locales():
		var language : String = locale.left(2)

		if(not languages.has(language)):
			languages.append(language)

	languages.sort()
	return languages


## Name of a language in itself, e.g. Español for es
func get_language_name(language : String) -> String:
	if(LANGUAGE_NAMES.has(language)):
		return LANGUAGE_NAMES[language]
	return TranslationServer.get_language_name(language)


## Icons of the controller to show: the ones of the configuration, or the ones of the connected controller when
## AUTOMATIC (XBOX if it can't tell)
func get_controller_icons() -> ConfigData.ControllerIcons:
	if(data.controller_icons != ConfigData.ControllerIcons.AUTOMATIC):
		return data.controller_icons

	var joypads : Array[int] = Input.get_connected_joypads()

	if(joypads.is_empty()):
		return ConfigData.ControllerIcons.XBOX

	var joy_name : String = Input.get_joy_name(joypads[0]).to_lower()

	if(joy_name.contains("playstation") or joy_name.contains("dualshock") or joy_name.contains("dualsense") \
			or joy_name.contains("ps4") or joy_name.contains("ps5")):
		return ConfigData.ControllerIcons.PLAYSTATION
	if(joy_name.contains("nintendo") or joy_name.contains("switch") or joy_name.contains("joy-con")):
		return ConfigData.ControllerIcons.NINTENDO
	return ConfigData.ControllerIcons.XBOX


## Input of the project for slot of action, the one the bindings of the player replace. Null if it has none (EXTRA
## never has one)
func get_default_event(action : StringName, slot : ConfigData.BindingSlot) -> InputEvent:
	if(slot == ConfigData.BindingSlot.EXTRA):
		return null

	for event in _default_events.get(action, []):
		if(is_event_of_slot(event, slot)):
			return event

	return null


## Input shown for slot of action: the one of the player, or the one of the project
func get_event(action : StringName, slot : ConfigData.BindingSlot) -> InputEvent:
	var binding : InputEvent = data.get_binding(action, slot)
	return binding if binding != null else get_default_event(action, slot)


## Name of an input to show, with the icons of the controller of the configuration
func get_event_text(event : InputEvent) -> String:
	if(event is InputEventKey):
		var key_event : InputEventKey = event
		var keycode : Key = key_event.keycode if key_event.keycode != KEY_NONE \
				else DisplayServer.keyboard_get_keycode_from_physical(key_event.physical_keycode)
		return OS.get_keycode_string(keycode)

	if(event is InputEventMouseButton):
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return tr("Left Click")
			MOUSE_BUTTON_RIGHT:
				return tr("Right Click")
			MOUSE_BUTTON_MIDDLE:
				return tr("Middle Click")
			MOUSE_BUTTON_WHEEL_UP:
				return tr("Wheel Up")
			MOUSE_BUTTON_WHEEL_DOWN:
				return tr("Wheel Down")
		return tr("Mouse") + " " + str((event as InputEventMouseButton).button_index)

	var icons : ConfigData.ControllerIcons = get_controller_icons()

	if(event is InputEventJoypadButton):
		var names : Array = JOY_BUTTON_NAMES[icons]
		var button_index : int = (event as InputEventJoypadButton).button_index
		return names[button_index] if button_index >= 0 and button_index < names.size() \
				else tr("Button") + " " + str(button_index)

	if(event is InputEventJoypadMotion):
		var motion : InputEventJoypadMotion = event
		var negative : bool = motion.axis_value < 0.0

		match motion.axis:
			JOY_AXIS_LEFT_X:
				return tr("Left Stick") + (" ←" if negative else " →")
			JOY_AXIS_LEFT_Y:
				return tr("Left Stick") + (" ↑" if negative else " ↓")
			JOY_AXIS_RIGHT_X:
				return tr("Right Stick") + (" ←" if negative else " →")
			JOY_AXIS_RIGHT_Y:
				return tr("Right Stick") + (" ↑" if negative else " ↓")
			JOY_AXIS_TRIGGER_LEFT:
				return JOY_TRIGGER_NAMES[icons][0]
			JOY_AXIS_TRIGGER_RIGHT:
				return JOY_TRIGGER_NAMES[icons][1]

		return tr("Axis") + " " + str(motion.axis)

	return event.as_text()


## Whether event can go into slot: keys and mouse buttons in KEYBOARD, the controller in JOYPAD, any in EXTRA
static func is_event_of_slot(event : InputEvent, slot : ConfigData.BindingSlot) -> bool:
	var keyboard : bool = event is InputEventKey or event is InputEventMouseButton
	var joypad : bool = event is InputEventJoypadButton or event is InputEventJoypadMotion

	match slot:
		ConfigData.BindingSlot.KEYBOARD:
			return keyboard
		ConfigData.BindingSlot.JOYPAD:
			return joypad
	return keyboard or joypad
#endregion


func _load() -> ConfigData:
	var loaded : Resource = SaveSystem.load_resource(FILE_NAME, SaveSystem.FileFormat.CONFIG)
	if(loaded is ConfigData):
		return loaded as ConfigData
	if(loaded != null):
		push_warning("Config: The config file doesn't hold a ConfigData, using the default configuration.")
	return ConfigData.new()


#region Display
func _apply_window() -> void:
	var window : Window = get_window()
	if(window == null):
		return

	var moved : bool = false

	if(data.screen >= 0 and data.screen < DisplayServer.get_screen_count() and window.current_screen != data.screen):
		window.current_screen = data.screen
		moved = true

	var mode : Window.Mode = Window.MODE_WINDOWED

	match data.window_mode:
		ConfigData.WindowMode.BORDERLESS:
			mode = Window.MODE_FULLSCREEN
		ConfigData.WindowMode.FULLSCREEN:
			mode = Window.MODE_EXCLUSIVE_FULLSCREEN

	if(window.mode != mode):
		window.mode = mode
		moved = true

	if(mode != Window.MODE_WINDOWED):
		return

	if(data.resolution != Vector2i.ZERO and window.size != data.resolution):
		window.size = data.resolution
		moved = true

	if(moved):
		window.move_to_center()


func _apply_vsync() -> void:
	var mode : DisplayServer.VSyncMode = data.vsync_mode as int as DisplayServer.VSyncMode
	if(DisplayServer.window_get_vsync_mode() != mode):
		# Falls back to ENABLED if the driver doesn't support the mode
		DisplayServer.window_set_vsync_mode(mode)


func _apply_max_fps() -> void:
	Engine.max_fps = data.background_max_fps if not _focused and data.background_max_fps > 0 else data.max_fps
#endregion


#region Quality
## Quality options of the renderer, global to every environment and light
func _apply_rendering_quality() -> void:
	var post_process : int = data.post_process_quality
	var gi : int = data.global_illumination_quality
	var high_post_process : bool = post_process == ConfigData.QualityLevel.HIGH
	var high_gi : bool = gi == ConfigData.QualityLevel.HIGH

	RenderingServer.environment_set_ssao_quality(SSAO_QUALITY[post_process], not high_post_process, 0.5, 2, 50.0,
			300.0)
	RenderingServer.environment_glow_set_use_bicubic_upscale(high_post_process)
	RenderingServer.environment_set_ssil_quality(SSIL_QUALITY[gi], not high_gi, 0.5, 4, 50.0, 300.0)
	RenderingServer.environment_set_sdfgi_ray_count(SDFGI_RAY_COUNT[gi])
	RenderingServer.gi_set_use_half_resolution(not high_gi)
	RenderingServer.voxel_gi_set_quality(RenderingServer.VOXEL_GI_QUALITY_HIGH if high_gi
			else RenderingServer.VOXEL_GI_QUALITY_LOW)

	var fog_size : Vector2i = VOLUMETRIC_FOG_SIZE[data.volumetric_quality]
	RenderingServer.environment_set_volumetric_fog_volume_size(fog_size.x, fog_size.y)
	RenderingServer.environment_set_volumetric_fog_filter_active(
			data.volumetric_quality != ConfigData.QualityLevel.LOW)

	RenderingServer.directional_shadow_atlas_set_size(SHADOW_ATLAS_SIZE[data.shadow_resolution], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(SHADOW_FILTER_QUALITY[data.shadow_filtering])
	RenderingServer.positional_soft_shadow_filter_set_quality(SHADOW_FILTER_QUALITY[data.shadow_filtering])


func _get_rendering_values() -> Array:
	return [data.post_process_quality, data.global_illumination_quality, data.volumetric_quality,
			data.shadow_resolution, data.shadow_filtering]


func _get_tree_values() -> Array:
	return [data.brightness, data.contrast, data.saturation, data.glow_enabled, data.ssao_enabled, data.ssil_enabled,
			data.ssr_enabled, data.shadow_detail, data.shadow_quality, data.field_of_view]


## Applies the configuration to every environment, light and camera already in the tree
func _apply_to_tree() -> void:
	for node in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		_apply_environment((node as WorldEnvironment).environment)

	for node in get_tree().root.find_children("*", "Camera3D", true, false):
		_apply_camera(node as Camera3D)

	for node in get_tree().root.find_children("*", "Light3D", true, false):
		_apply_light(node as Light3D)


## Adjustments and screen space effects of an environment. Its own values are kept in its metadata, so the
## configuration scales them or turns them off instead of replacing them
func _apply_environment(environment : Environment) -> void:
	if(environment == null):
		return

	if(not environment.has_meta(META_ENVIRONMENT)):
		environment.set_meta(META_ENVIRONMENT, {
			"adjustment": environment.adjustment_enabled,
			"brightness": environment.adjustment_brightness if environment.adjustment_enabled else 1.0,
			"contrast": environment.adjustment_contrast if environment.adjustment_enabled else 1.0,
			"saturation": environment.adjustment_saturation if environment.adjustment_enabled else 1.0,
			"glow": environment.glow_enabled,
			"ssao": environment.ssao_enabled,
			"ssil": environment.ssil_enabled,
			"ssr": environment.ssr_enabled,
		})

	var original : Dictionary = environment.get_meta(META_ENVIRONMENT)
	var adjusted : bool = not is_equal_approx(data.brightness, 1.0) or not is_equal_approx(data.contrast, 1.0) \
			or not is_equal_approx(data.saturation, 1.0)

	# Without adjustments in the environment and the default ones, nothing to adjust
	environment.adjustment_enabled = original.adjustment or adjusted
	if(environment.adjustment_enabled):
		environment.adjustment_brightness = original.brightness * data.brightness
		environment.adjustment_contrast = original.contrast * data.contrast
		environment.adjustment_saturation = original.saturation * data.saturation

	environment.glow_enabled = data.glow_enabled and original.glow
	environment.ssao_enabled = data.ssao_enabled and original.ssao
	environment.ssil_enabled = data.ssil_enabled and original.ssil
	environment.ssr_enabled = data.ssr_enabled and original.ssr


## Field of view of the cameras in FOV_GROUP, and the environment of the ones that have their own
func _apply_camera(camera : Camera3D) -> void:
	if(camera.is_in_group(FOV_GROUP)):
		camera.fov = data.field_of_view
	_apply_environment(camera.environment)


## Whether a light has shadows, and for the sun their splits and distance, never more than the light was made with
func _apply_light(light : Light3D) -> void:
	if(not light.has_meta(META_LIGHT)):
		var original : Dictionary = {"shadow": light.shadow_enabled}
		if(light is DirectionalLight3D):
			original.mode = (light as DirectionalLight3D).directional_shadow_mode
			original.distance = (light as DirectionalLight3D).directional_shadow_max_distance
		light.set_meta(META_LIGHT, original)

	var original_light : Dictionary = light.get_meta(META_LIGHT)
	light.shadow_enabled = original_light.shadow and data.shadow_quality != ConfigData.ShadowQuality.DISABLED

	if(light is DirectionalLight3D):
		var sun : DirectionalLight3D = light
		sun.directional_shadow_mode = mini(original_light.mode, SHADOW_DETAIL_MODE[data.shadow_detail]) \
				as DirectionalLight3D.ShadowMode
		sun.directional_shadow_max_distance = minf(original_light.distance, SHADOW_DISTANCE[data.shadow_quality])


func _on_node_added(node : Node) -> void:
	if(node is WorldEnvironment):
		_apply_environment((node as WorldEnvironment).environment)
	elif(node is Camera3D):
		_apply_camera(node as Camera3D)
	elif(node is Light3D):
		_apply_light(node as Light3D)
	elif(node is Viewport and node.is_in_group(VIEWPORT_GROUP)):
		apply_viewport(node as Viewport)
#endregion


#region Overlays
## Film grain, colorblind filter and FPS counter, each on its own layer over the game
func _create_overlays() -> void:
	_film_grain = _create_overlay("FilmGrain", FILM_GRAIN_LAYER, FILM_GRAIN_SHADER)
	_colorblind_filter = _create_overlay("ColorblindFilter", COLORBLIND_LAYER, COLORBLIND_SHADER)

	var layer : CanvasLayer = CanvasLayer.new()
	layer.name = "FPS"
	layer.layer = FPS_LAYER
	add_child(layer)

	_fps_label = Label.new()
	_fps_label.position = Vector2(8.0, 4.0)
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.add_theme_constant_override(&"outline_size", 4)
	_fps_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_fps_label.visible = false
	layer.add_child(_fps_label)


func _create_overlay(overlay_name : String, layer_index : int, shader : Shader) -> ColorRect:
	var layer : CanvasLayer = CanvasLayer.new()
	layer.name = overlay_name
	layer.layer = layer_index
	add_child(layer)

	var material : ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	var rect : ColorRect = ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = material
	rect.visible = false
	layer.add_child(rect)
	return rect


func _apply_overlays() -> void:
	_film_grain.visible = data.film_grain_enabled

	_colorblind_filter.visible = data.colorblind_mode != ConfigData.ColorblindMode.DISABLED \
			and data.colorblind_intensity > 0.0
	var material : ShaderMaterial = _colorblind_filter.material
	material.set_shader_parameter(&"mode", data.colorblind_mode)
	material.set_shader_parameter(&"intensity", data.colorblind_intensity)

	if(data.show_fps and not _fps_label.visible):
		_fps_elapsed = FPS_UPDATE_INTERVAL
	_fps_label.visible = data.show_fps
#endregion


#region Audio
## Volumes of the buses in the bus layout, the ones the configuration multiplies
func _store_layout_volumes() -> void:
	_layout_volumes.clear()
	for i in AudioServer.bus_count:
		_layout_volumes[AudioServer.get_bus_name(i)] = AudioServer.get_bus_volume_linear(i)


func _apply_bus(bus : StringName) -> void:
	var bus_index : int = AudioServer.get_bus_index(bus)
	if(bus_index < 0):
		return
	AudioServer.set_bus_volume_linear(bus_index, _layout_volumes.get(bus, 1.0) * data.get_bus_volume(bus))
	# The Master bus is also muted in the background
	var muted : bool = data.is_bus_muted(bus) or (bus_index == 0 and data.mute_in_background and not _focused)
	if(AudioServer.is_bus_mute(bus_index) != muted):
		AudioServer.set_bus_mute(bus_index, muted)


## A stereo enhance without pan pullout mixes both channels into one. Added disabled at the end of the Master bus
func _create_mono_effect() -> void:
	_mono_effect_index = -1
	if(AudioServer.bus_count == 0):
		return

	var effect : AudioEffectStereoEnhance = AudioEffectStereoEnhance.new()
	effect.pan_pullout = 0.0
	_mono_effect_index = AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, effect, _mono_effect_index)
	AudioServer.set_bus_effect_enabled(0, _mono_effect_index, false)


func _apply_mono() -> void:
	if(_mono_effect_index < 0 or _mono_effect_index >= AudioServer.get_bus_effect_count(0)):
		return
	if(AudioServer.is_bus_effect_enabled(0, _mono_effect_index) != data.mono_audio):
		AudioServer.set_bus_effect_enabled(0, _mono_effect_index, data.mono_audio)


## The device of the configuration, or the one of the system if it isn't connected
func _apply_output_device() -> void:
	var device : String = data.audio_output_device
	if(not AudioServer.get_output_device_list().has(device)):
		device = "Default"
	if(AudioServer.output_device != device):
		AudioServer.output_device = device


## A new bus layout (AudioServer.set_bus_layout()): its volumes are the new reference, and the mono effect goes in its
## Master bus
func _on_bus_layout_changed() -> void:
	_store_layout_volumes()
	_create_mono_effect()
	if(data != null):
		for bus in get_audio_buses():
			_apply_bus(bus)
		_apply_mono()
#endregion


#region Interface
## The language of the configuration, or the one of the system if it is empty or has no translations
func _apply_language() -> void:
	var languages : PackedStringArray = get_languages()
	if(languages.is_empty()):
		return

	var language : String = data.language

	if(language.is_empty() or not languages.has(language)):
		language = OS.get_locale_language()

	if(not languages.has(language)):
		language = FALLBACK_LANGUAGE if languages.has(FALLBACK_LANGUAGE) else languages[0]

	if(TranslationServer.get_locale() != language):
		TranslationServer.set_locale(language)
#endregion


#region Controls
func _store_default_events() -> void:
	for action in InputMap.get_actions():
		_default_events[action] = InputMap.action_get_events(action)


## Every action gets the inputs of the project, with the ones of the player replacing the input of their slot, and the
## deadzone of the configuration if it has a stick or a trigger
func _apply_input_bindings() -> void:
	for action in _default_events:
		if(not InputMap.has_action(action)):
			continue

		var events : Array = _default_events[action].duplicate()
		var has_axis : bool = false

		for slot in ConfigData.BindingSlot.values():
			var binding : InputEvent = data.get_binding(action, slot)

			if(binding == null):
				continue

			events.erase(get_default_event(action, slot))
			events.append(binding)

		InputMap.action_erase_events(action)

		for event in events:
			InputMap.action_add_event(action, event)
			has_axis = has_axis or event is InputEventJoypadMotion

		if(has_axis):
			InputMap.action_set_deadzone(action, data.joypad_deadzone)
#endregion


func _on_data_changed() -> void:
	apply()
	_save_timer.start()
	config_changed.emit(data)
