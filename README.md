# Godot 4.x Essentials
##### Made by Polanski

This repository is a collection of classes, custom nodes, systems and utils developed for Godot 4.x.

All the included essentials have been developed following the composition principle, minimizing inheritance to the bare minimum. As such, you should consider using the given tools in the same way.

## Health System
#### Simple system to create and manage complex health systems
##### [Node] Health
Health is a node that can be inserted into any scene. Its base stats can be changed from the editor, and it has functions to handle damage & healing done.
1. Insert a Health node into a scene
2. Configure its properties
3. Call the damage and healing functions from the scene's root

##### [Resource] HealthState
A HealthState is a resource that can be instanced inside a Health node to modify its behaviour or add custom healing or damage effects.

By default, this repository comes with 4 basic HealthStates:
- Heal(total_ammount : int, ticks : int, duration : float): Heals the Health in the given ticks the desired amount for the duration
- Poison(total_ammount : int, ticks : int, duration : float): Damages the Health in the given ticks the desired amount for the duration
- Invincible(duration : float): Prevents damage for the duration
- Weak(duration : float): Prevents healing for the duration

To add a HealthState, simply call Health.add_state(HealthState.new(...params...)).
To remove a HealthState, simply call Health.remove_state("HealthStateName").

##### Creating a new HealthState
Custom HealthStates can be made by extending the class HealthState.
1. Create a new script
2. In 'Inherits', select HealthState
3. Name your script as the following: [my_state]_health_state.gd, where [my_state] is the name of your HealthState
4. Override get_state_name() to return the name of your state as a string
4. Override allows_multiple() to return true/false whether you want your HealthState to be able to be instanced multiple times in the same Health
5. Override any other virtual function that you need for your state

Check the Health node properties and functions, many of them may be of use to make your own states.

## Save System
#### Simple system to save and load any Resource to disk
The SaveSystem stores any Godot Resource as JSON using GRON, so there is no base class to extend and no serialization code to write: every @export property of the Resource (and of its sub-resources) is saved automatically.

##### Configuring the SaveSystem
1. Add save_system.gd as a singleton (autoload) named SaveSystem
2. By default, files are saved to 'user://', change the property save_directory to save them somewhere else

##### Creating a resource to save
Any Resource works, just make sure the values you want to save are @export properties.
```gdscript
class_name PlayerData
extends Resource

@export var coins : int = 0
@export var unlocked_items : Array[String] = []
@export var skin_color : Color = Color.WHITE
```

##### Saving a resource
Call save_resource(resource, file_name, file_format) from your SaveSystem singleton.
The file_format can be FileFormat.SAVE (.save, default) or FileFormat.CONFIG (.conf).
```gdscript
SaveSystem.save_resource(player_data, "player_data")
SaveSystem.save_resource(config, "game", SaveSystem.FileFormat.CONFIG)
```

##### Loading a resource
Call load_resource(file_name, file_format) to get the saved resource back, or null if there is no file.
Call load_resource_not_null(file_name, fallback, file_format) to get a fallback resource instead of null.
```gdscript
var player_data : PlayerData = SaveSystem.load_resource_not_null("player_data", PlayerData.new())
```

##### Beware
This SaveSystem does not provide safety for save file rewrites or any security feature. These features must be handled by yourself.
The property save_locked is not used by the SaveSystem, use it to control the saving flow of your game.

## Threaded Loading
#### Load resources and change scenes without freezing the game
##### [Node] ResourceLoaderThreaded
Loads resources in background threads and caches them once loaded, so they are ready when needed.
1. Call load_resource(path) to start loading a resource
2. Listen to the signals resource_loaded(path) and resource_load_failed(path), or check get_status(path) and get_progress(path)
3. Call get_resource(path) to get the loaded resource
4. Call release_resource(path) to remove it from the cache once it's not needed anymore

##### Configuring the ThreadedSceneChanger
1. Add threaded_scene_changer.gd as a singleton (autoload) named ThreadedSceneChanger
2. Set keep_previous_scene to true if you want to go back to the previous scene with to_previous()

##### Changing scenes
```gdscript
# Preload scenes in the background, e.g. while the player is in the menu
ThreadedSceneChanger.threaded_loader.load_resource("res://scenes/level.tscn")
# Change to a scene, loading it first if needed
ThreadedSceneChanger.go_to_scene("res://scenes/level.tscn")
# Change to a scene that is already instanced
ThreadedSceneChanger.go_to_node(level_instance)
```

##### Signals and hooks
Every scene change goes through these steps, emitting a signal on each one:
1. scene_change_started(path): the change begins and the scene starts loading
2. loading_progress(path, progress): emitted every frame while the scene loads or the change is held
3. scene_changed(path): the new scene is in the tree
4. scene_change_finished(path): the change is complete

If the scene cannot be loaded, scene_change_failed(path) is emitted instead of steps 3 and 4.

Listeners of scene_change_started and scene_changed can call hold() to make the scene change wait until they call release(). This is how you connect your own functionality to the system, such as transitions, loading screens or online synchronization:
```gdscript
func _ready() -> void:
	# Keep working while the game is paused, as the ThreadedSceneChanger does
	process_mode = Node.PROCESS_MODE_ALWAYS
	ThreadedSceneChanger.scene_change_started.connect(_on_scene_change_started)
	ThreadedSceneChanger.loading_progress.connect(func(_path, progress): progress_bar.value = progress)
	ThreadedSceneChanger.scene_changed.connect(_on_scene_changed)
	ThreadedSceneChanger.scene_change_finished.connect(func(_path): animation_player.play_backwards("cover"))
	ThreadedSceneChanger.scene_change_failed.connect(func(_path): animation_player.play_backwards("cover"))

func _on_scene_change_started(_path) -> void:
	# Cover the screen before the scene is swapped
	ThreadedSceneChanger.hold()
	animation_player.play("cover")
	await animation_player.animation_finished
	ThreadedSceneChanger.release()

func _on_scene_changed(_path) -> void:
	# Wait for every peer to load the scene before uncovering the screen
	ThreadedSceneChanger.hold()
	await Network.wait_for_all_peers()
	ThreadedSceneChanger.release()
```
Every hold() must be followed by a release(), or the scene change will wait forever.

## Config
#### Game configuration (settings) applied at once and saved with the SaveSystem
The configuration of the game is a Resource, ConfigData, loaded by the Config autoload from a config file (through the SaveSystem and GRON) when the game opens. Changing any of its values applies it at once and saves it (half a second after the last change, so dragging a slider doesn't write on every step).

##### Configuring the Config
1. Add the SaveSystem autoload (see Save System)
2. Add config.gd as a singleton (autoload) named Config, after the SaveSystem
3. Optional: change the constants at the top of config.gd (file name, fallback language, layers of the overlays, offered resolutions...)

##### Changing the configuration
```gdscript
Config.data.vsync_mode = ConfigData.VSyncMode.DISABLED
Config.data.set_bus_volume(&"Music", 0.5)
Config.reset_to_defaults()
Config.config_changed.connect(func(data : ConfigData) -> void: print(data.field_of_view))
```

##### What is applied by the Config
- Display: window mode, screen, resolution, VSync, FPS limit (and its own limit while the window isn't focused), render scale, upscaling (FSR 1/2) and its sharpness, FPS counter
- Quality: preset (low, medium, high, custom), antialiasing, post-processing, textures, texture filtering, mesh detail (LOD), global illumination, volumetric fog, shadows (distance, resolution, filtering, splits), SSAO, SSIL, SSR, glow
- Image: brightness, contrast and saturation of every environment, film grain, colorblind filter
- Audio: a volume and a mute for every bus of the project (detected from the bus layout, 1 is the volume of the bus in the layout), mono audio, output device, mute while the window isn't focused
- Interface: language (from the loaded translations), interface scale
- Controls: the inputs chosen by the player for each action (keyboard, controller and an extra one), and the deadzone of the actions with sticks or triggers

The options of the environments and lights are applied to every WorldEnvironment, Camera3D environment and Light3D that enters the tree, and they never go above what they were made with (a disabled SSAO is never turned on). The options the renderer doesn't have fall back to the closest one (FSR and TAA are only in Forward+).
- Add a Camera3D to the group config_fov (Config.FOV_GROUP) for it to get the field of view
- Add a SubViewport to the group config_viewport (Config.VIEWPORT_GROUP) for it to get the quality of the root viewport (split screen...)

##### What is read by the game
Some values depend on how each game uses them, so they are only stored: the sensitivities and the inverted axes (ConfigData.get_look_sensitivity(joypad), negative on inverted axes), the camera shake (get_camera_shake_scale()) and the subtitles. Read them and listen to config_changed. The vibration is done with Config.vibrate(weak, strong, duration), scaled by the configuration. Config.is_using_joypad(), Config.get_controller_icons() and Config.get_event_text(event) help showing the right input prompts.

##### [Scene] SCN_ConfigMenu
A ready to use menu (essentials/config/config_menu.tscn) with every option, in sections: game, controls, display, graphics, audio and interface. It is a prototype without theme: give it the theme of your game or edit the scene to change how it looks, every row keeps working as long as it keeps its children (see the docs of each Config* row script).
- Every option has a show_ export: disabled, its row is hidden (the value is still loaded and applied). A group or a section left without options is hidden too
- remappable_actions: actions shown in the controls, empty for every action made in the project. action_names gives them a name to show
- hidden_audio_buses: buses without a row in the audio section
- back_action (ui_cancel), previous_section_action (ui_page_up) and next_section_action (ui_page_down)
- Emits back_requested when the player goes back, hide it then

New rows can be added to the scene with the scripts in essentials/config/rows (ConfigSlider, ConfigCheckBox, ConfigChoices, ConfigOptions) setting their property to the one of ConfigData they change. Add a show_<property> export to the menu to be able to disable it.

## Pause Menu
#### Pause menu with access to the configuration
##### [Scene] SCN_PauseMenu
A ready to use pause menu (essentials/pause_menu/pause_menu.tscn) with buttons to resume, open the configuration (SCN_ConfigMenu), go to the main menu and quit. It is a prototype without theme, like SCN_ConfigMenu.
1. Add the scene as an autoload (e.g. PauseMenu), or into the scenes where the game can be paused
2. Configure its exports:
- pause_action: opens and closes the menu (ui_cancel by default)
- back_action: goes back from the configuration and closes the menu from its main page (ui_cancel by default)
- pause_tree: pauses the tree while the menu is open (true by default). Without it, check is_open() before taking the inputs of the player
- config_enabled and config_menu_scene: shows the button of the configuration and the menu it opens (needs the Config autoload)
- main_menu_scene: shows the button to go to the main menu (changed through the ThreadedSceneChanger if it is an autoload)
- quit_enabled: shows the button to quit (never on the web)
- show_mouse: shows the mouse while open and gives it back as it was
- locked: it can't be opened (main menu, loading screens...)
- close_on_scene_change: closes when the scene changes

With the Config autoload it also opens when the window loses the focus (ConfigData.pause_on_focus_lost). Use open(), close(), toggle(), is_open() and the signals opened and closed to connect it with the game.

## UI Utils
#### Effects and sounds for any Control, only by adding it to groups or adding nodes to it
UI Utils is an addon (addons/ui_utils), it needs nothing else of this repository. Enable it in Project Settings > Plugins: it adds the UIUtils autoload and the global groups, named "ui_util:<event>:<effect>" (e.g. ui_util:on_focus:expand), with their description. Add the groups to your Controls and call the effects from code if needed (UIUtils.shake(control), UIUtils.fade_in(control)...).

##### Effects as nodes
The same effects are also nodes, children of any Control. They need the UIUtils autoload too, and can be mixed with the groups. The effects (CFX{Effect}) are what happens and the managers (CFXM{State}) when: add both to the Control and put the effects in the 'manageables' of the manager.
- Effects that last: CFXExpand, CFXContract, CFXOutline, CFXShader, CFXVariation, CFXLoopPulse, CFXLoopPing, CFXLoopSpin
- Effects that end by themselves: CFXShake, CFXPing, CFXSpin, CFXFadeIn, CFXFadeOut, CFXPlaySFX, CFXAutofocus
- Managers of a state, that apply their manageables and take them off: CFXMFocus, CFXMPress
- Managers of a moment, that only apply them: CFXMAccept, CFXMCancel, CFXMFocusLost, CFXMAll (UIUtils.shake_all(), fade_in_all() and fade_out_all())
- CFXMManual, only from code: activate(), deactivate() and trigger()

An effect without a manager is applied while its Control is visible. The manageables can be of other Controls, and an effect can have several managers: it is applied while any of them is active. If several effects change the same (the size, the variation...) the one of the manager with the highest priority is seen: pressed, then focused, then the rest.

##### Shaders
CFXShader applies a canvas_item shader to its Control, with its parameters in the inspector (or CFXShader.set_shader_parameter()). Several ones accumulate: each one gets the result of the previous one as COLOR and as TEXTURE. The order is the material of the Control, the CFXShader by the priority of their managers and then by their order in the tree, and the outline.

A CanvasItem only has one material, so two or more are joined in a generated shader:
- The shaders with light(), with the built-ins of the lights (NORMAL...) or with a return in vertex() only work alone: with others they are left out, with a warning
- Every combination is a new shader, compiled the first time it is seen. A shader that samples many times (blur, outline) repeats everything before it for every sample: put it first if you can
- The material of the Control is a different one meanwhile: change the parameters in the CFXShader, not in Control.material
- Like any material, it is applied to everything the Control draws by itself (the background and the text of a Button), not to its children

The ones in 'res://addons/ui_utils/shaders' are made for this, all of them with their parameters documented in the inspector. They can be joined with each other, keep the shape of the node and measure in its pixels:
- outline: the one of the outline effects
- glass: relief lit from one side, gloss and white reflections that cross it
- comic_dots: halftone dots, with shapes, gradient of sizes, scroll and pulse
- lava_lamp: bubbles that rise, sink and melt together
- morphin_bubbles: the background of the Morphin' Games webs, with the bubble that follows the mouse. 24 samples per pixel: for big backgrounds lower blur_samples
- lines: straight, wavy, zigzag or dashed stripes
- old_paper: torn and worn sides (each one can be turned off), with cuts, fibers, dark borders, stains and grain. It keeps the color of the node
- gradient: up to four colors, linear, radial or conic, still or moving
- shine: a flash that crosses the node every few seconds
- border_light: lights that run along the border
- frosted_glass: blurs what is behind the node
- dissolve, radial_progress: animate their 'progress', to make it disappear or for cooldowns
- wave: moves the texture, or what the shaders before it paint
- color_adjust: saturation, brightness, contrast, hue and tint. Gray by default, for disabled elements

In a Control with a background and text (Button) they only paint the background, unless paint_text is on. In labels it is on by default. The outline and color_adjust always change everything.
CFXShader sets the uniforms node_size (vec2, the pixels of the Control), node_pointer (vec2, the mouse in it, smoothed) and only_textures (bool) of any shader that has them. In a ShaderMaterial without CFXShader set them yourself: without node_size it is measured, and the text is painted too. To make one like these, start with '#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"' as they do.

To create an effect extend AbstractCFX with apply() and unapply(), empty if it ends by itself (else _lasts() has to return true). To create a manager extend AbstractCFXManager and call activate() and deactivate(), or trigger(), from what you connect in _connect_control(). In both 'control' is the parent, and 'parent_type' and 'parent_class' what it is. The scripts have to be @tool to show their warnings in the editor.

##### Sounds
The sounds are in 'res://ui_utils/config/sfx/<event>/<variant>/', out of the addon. If 'res://ui_utils/config/sfx' doesn't exist when the addon is loaded, it is created with the default sounds; after that the addon never changes it, so add, replace or remove the sounds you want.
- The group ui_util:on_click:play_sfx:main plays a random sound of click/main (play_sfx_pitched also changes its pitch). ui_util:on_focus uses the folders focus and unfocus
- Add a folder to have a new variant: with click/heavy, the groups ui_util:on_click:play_sfx:heavy and play_sfx_pitched:heavy are registered by themselves. Removing the folder doesn't unregister them
- Moving the focus from a Control to another only plays the focus sound, the unfocus one is for when nothing gets it
- UIUtils.focus_silently(control) gives the focus without sounds, like the first button of a menu when it opens

##### Autofocus
Add the group ui_util:autofocus or a CFXAutofocus without a manager to the first button of a menu: it gets the focus, without its sound, every time it or any of its parents is shown, and when it enters the tree visible. Use only one for every menu, if several appear at once the last one in the tree keeps it. Its focus mode can't be None.

##### Configuration
The scales, durations, pitch and audio bus (SFX by default, Master if there isn't one) are in 'res://ui_utils/config/ui_utils_config.tres', a UIUtilsConfig also created by the addon if it doesn't exist. It can be changed while playing too, with UIUtils.config.

##### Theme variations
Buttons already have their states (hover, pressed, focus...) in the theme. For the rest (panels, labels...) the look can change with these groups:
- ui_util:on_focus:variation: while focused, a Control with the theme type variation Card switches to CardFocus
- ui_util:on_click:variation: while pressed, it switches to CardPressed

A Control without variation uses its class (Panel: PanelFocus). If the theme doesn't have the variation nothing changes, so the same scene works with any theme.

In the theme, add CardFocus with Card as its base type and define only what changes. Keep the same content margins so the layout doesn't jump.

For special cases, ui_util:on_focus:variation:<name> and ui_util:on_click:variation:<name> switch to <name>, with a warning in debug if the theme doesn't have it. They depend on each theme, so the addon doesn't register them.

## GRON
#### Universal serializer from any Resource to JSON and back
GRON is a static class that serializes any Resource to JSON and deserializes it back to an equivalent Resource: nested and shared sub-resources, typed Arrays and Dictionaries and every built-in type are supported without precision loss.
```gdscript
var json : String = GRON.serialize(resource)
var copy : Resource = GRON.deserialize(json)
```
Only properties stored by Godot (@export properties) are serialized. Sub-resources saved in their own file under 'res://' are stored as a reference to their path, pass embed_external as true to embed them instead.

## HTTP
#### Awaitable HTTP requests, like JavaScript's await fetch(...)
HTTP is a static class to make HTTP requests without adding any node: every request creates its own HTTPRequest and frees it once answered, so any number of requests can be made at the same time (even while the game is paused).
```gdscript
var response : HTTPResponse = await HTTP.fetch("https://example.com/api/items")
if(response.ok):
	var items : Array = response.json()

# Or straight to the JSON (null if the request fails)
var item : Dictionary = await HTTP.fetch_json("https://example.com/api/items/5")
```

##### Options
fetch(url, options) takes the same options as JavaScript's fetch():
- method: "GET", "POST"... or HTTPClient.Method. GET by default, POST if a body is sent
- headers: {"Name": "value"} or ["Name: value"]
- body: String or PackedByteArray sent as is. A Dictionary or Array is sent as JSON
- json: any value, sent as JSON with its Content-Type
- form: Dictionary sent URL-encoded like an HTML form, with its Content-Type
- timeout: seconds to wait before giving up, 0 (default) waits forever
- credentials: web only, "omit", "same-origin" (default) or "include"
- keepalive: web only, true to finish the request even if the page is closed meanwhile (bodies up to 60 KB)
```gdscript
var response : HTTPResponse = await HTTP.fetch("https://example.com/api/login", {
	"method": "POST",
	"json": {"user": user, "password": password},
	"timeout": 10.0,
})
```

##### [RefCounted] HTTPResponse
A response is always returned, even when the request could not be done:
- ok: the server answered with a 2XX status
- status, status_text, url, headers (names in lowercase) and body (PackedByteArray)
- error: why the request could not be done (no connection, timeout...), empty if the server answered
- text(), json(), image() and texture() to read the body. json() returns null if the body is not JSON, and every number is a float
- get_error_message(): a readable message of why it failed: the error, the "message" or "error" field of a JSON answer, or the HTTP status

##### [RefCounted] HTTPApi
A client of an API, so every request goes to the same base URL with the same options (like headers):
```gdscript
var api : HTTPApi = HTTPApi.new("https://example.com/api/", {"headers": {"Authorization": "Bearer " + token}})
var response : HTTPResponse = await api.fetch("login.php", {"form": {"user": user, "pass": password}})
```

##### Other utils
- fetch_texture(url): downloads an image (PNG, JPG, WebP, BMP or SVG) as a texture, null if it can't
- download(url, file_name): saves what url answers as a file. Returns "" once downloaded, or why it couldn't be. In the browser the file is downloaded, otherwise it's saved in HTTP.downloads_directory and opened
- open_post(url, fields): opens url in a new tab sending fields by POST, like a form (web only, elsewhere url is opened without them)
- form_body(fields): encodes a Dictionary as the body of an HTML form, so "+", "&" or "%" don't change on their way to the server

##### Web exports
In web exports, requests are made directly with the browser's fetch() through JavaScriptBridge instead of HTTPRequest, so the credentials (cookies) sent can be chosen and the timeout aborts the browser's request too. Set HTTP.use_browser_fetch to false to use HTTPRequest instead.
The server still has to allow CORS, and the browser only exposes the response headers it allows.
