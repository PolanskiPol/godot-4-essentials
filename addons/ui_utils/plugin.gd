@tool
extends EditorPlugin

const AUTOLOAD_NAME : String = "UIUtils"
const UI_UTILS : GDScript = preload("ui_utils.gd")
## Sounds the folder of the game starts with. It has a .gdignore: they are neither imported nor exported from here
const DEFAULT_SFX_DIR : String = "default_sfx"
const SETTING_PREFIX : String = "global_group/"

const SFX_EVENTS : Dictionary[String, String] = {
	"on_focus": "On focus/unfocus: play a sound of sfx/focus/{v} or sfx/unfocus/{v}",
	"on_click": "On click: play a sound of sfx/click/{v}",
	"on_accept": "On accept (pressed): play a sound of sfx/accept/{v}",
	"on_cancel": "On ui_cancel inside it: play a sound of sfx/cancel/{v}",
}
## Folders of the sounds of every event: each folder inside them is a variant
const SFX_EVENT_DIRS : Dictionary[String, Array] = {
	"on_focus": ["focus", "unfocus"],
	"on_click": ["click"],
	"on_accept": ["accept"],
	"on_cancel": ["cancel"],
}
const GROUPS : Dictionary[StringName, String] = {
	&"ui_util:autofocus": "Gets the focus, without its sound, every time it or any of its parents is shown.",
	&"ui_util:on_focus:expand": "On focus: expand.",
	&"ui_util:on_focus:outline": "On focus: outline what the node draws (a texture: TextureRect, TextureButton...).",
	&"ui_util:on_focus:variation": "On focus: switch to its theme type variation ended in Focus (Card: CardFocus), if the theme has it.",
	&"ui_util:on_focus:animate:shake": "On focus: shake.",
	&"ui_util:on_focus:animate:loop_pulse": "On focus: pulse in a loop.",
	&"ui_util:on_focus:animate:loop_ping": "On focus: ping in a loop.",
	&"ui_util:on_all:animate:shake": "On all: shake.",
	&"ui_util:on_all:animate:fade_in": "On all: fade in.",
	&"ui_util:on_all:animate:fade_out": "On all: fade out.",
	&"ui_util:on_click:contract": "On click: contract while pressed.",
	&"ui_util:on_click:outline": "On click: outline what the node draws (a texture: TextureRect, TextureButton...) while pressed.",
	&"ui_util:on_click:variation": "On click: switch to its theme type variation ended in Pressed (Card: CardPressed) while pressed, if the theme has it.",
	&"ui_util:on_click:animate:shake": "On click: shake.",
	&"ui_util:on_click:animate:ping": "On click: ping once.",
	&"ui_util:on_click:animate:spin": "On click: spin once.",
	&"ui_util:exist:outline": "While it exists: outline what the node draws (a texture: TextureRect, TextureButton...).",
	&"ui_util:exist:animate:loop_spin": "While it exists: spin in a loop.",
	&"ui_util:exist:animate:loop_ping": "While it exists: ping in a loop.",
	&"ui_util:exist:animate:loop_pulse": "While it exists: pulse in a loop.",
}


func _enter_tree() -> void:
	if(not ProjectSettings.has_setting("autoload/" + AUTOLOAD_NAME)):
		add_autoload_singleton(AUTOLOAD_NAME, _get_addon_dir().path_join("ui_utils.gd"))
	_create_sfx_dir()
	_create_config()
	_register_groups()
	# New folders of sounds are new groups
	EditorInterface.get_resource_filesystem().filesystem_changed.connect(_register_groups)


func _exit_tree() -> void:
	EditorInterface.get_resource_filesystem().filesystem_changed.disconnect(_register_groups)


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD_NAME)


## The groups of a removed folder are kept: there can be nodes using them
func _register_groups() -> void:
	var groups : Dictionary[StringName, String] = GROUPS.duplicate()
	for event : String in SFX_EVENTS:
		for variant : String in _get_sfx_variants(event):
			var description : String = SFX_EVENTS[event].format({"v": variant})
			groups["ui_util:%s:play_sfx:%s" % [event, variant]] = description + "."
			groups["ui_util:%s:play_sfx_pitched:%s" % [event, variant]] = description + " with a random pitch."
	var changed : bool = false
	for group : StringName in groups:
		var setting : String = SETTING_PREFIX + group
		if(ProjectSettings.has_setting(setting)): continue
		ProjectSettings.set_setting(setting, groups[group])
		changed = true
	if(changed): ProjectSettings.save()


func _get_sfx_variants(event : String) -> PackedStringArray:
	var variants : PackedStringArray = []
	for dir : String in SFX_EVENT_DIRS[event]:
		var path : String = UI_UTILS.SFX_DIR.path_join(dir)
		if(not DirAccess.dir_exists_absolute(path)): continue
		for variant : String in DirAccess.get_directories_at(path):
			if(not variants.has(variant)): variants.append(variant)
	return variants


func _get_addon_dir() -> String:
	return (get_script() as Script).resource_path.get_base_dir()


## Only if it doesn't exist: once created it belongs to the game, with the sounds it adds, changes or removes
func _create_sfx_dir() -> void:
	if(DirAccess.dir_exists_absolute(UI_UTILS.SFX_DIR)): return
	var error : Error = _copy_dir(_get_addon_dir().path_join(DEFAULT_SFX_DIR), UI_UTILS.SFX_DIR)
	if(error != OK):
		push_error("UI Utils: can't create %s (%s)" % [UI_UTILS.SFX_DIR, error_string(error)])
		return
	_scan_files()


## Only if it doesn't exist, like the sounds
func _create_config() -> void:
	if(FileAccess.file_exists(UI_UTILS.CONFIG_PATH)): return
	var error : Error = DirAccess.make_dir_recursive_absolute(UI_UTILS.CONFIG_PATH.get_base_dir())
	if(error == OK): error = ResourceSaver.save(UI_UTILS.ConfigScript.new(), UI_UTILS.CONFIG_PATH)
	if(error != OK):
		push_error("UI Utils: can't create %s (%s)" % [UI_UTILS.CONFIG_PATH, error_string(error)])
		return
	_scan_files()


func _copy_dir(from : String, to : String) -> Error:
	var error : Error = DirAccess.make_dir_recursive_absolute(to)
	if(error != OK): return error
	for file : String in DirAccess.get_files_at(from):
		error = DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
		if(error != OK): return error
	for dir : String in DirAccess.get_directories_at(from):
		error = _copy_dir(from.path_join(dir), to.path_join(dir))
		if(error != OK): return error
	return OK


## Makes the editor import the new sounds. While it is already scanning (opening the project) scan() does nothing
func _scan_files() -> void:
	var file_system : EditorFileSystem = EditorInterface.get_resource_filesystem()
	while(file_system.is_scanning()): await get_tree().process_frame
	file_system.scan()
