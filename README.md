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
