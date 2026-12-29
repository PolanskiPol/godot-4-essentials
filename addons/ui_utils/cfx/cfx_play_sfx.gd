@tool
## Plays a random sound of a folder of UIUtils.SFX_DIR. Silent inside UIUtils.focus_silently()
class_name CFXPlaySFX
extends AbstractCFX

## Folder with the sounds: <event>/<variant>
@export var sound : String = "accept/main"
## With a random pitch, between the ones of the config
@export var pitched : bool = false


func _validate_property(property : Dictionary) -> void:
	if(property.name != &"sound"): return
	var sounds : PackedStringArray = []
	if(DirAccess.dir_exists_absolute(UIUtilsScript.SFX_DIR)):
		for folder : String in DirAccess.get_directories_at(UIUtilsScript.SFX_DIR):
			for variant : String in DirAccess.get_directories_at(UIUtilsScript.SFX_DIR.path_join(folder)):
				sounds.append(folder.path_join(variant))
	property.hint = PROPERTY_HINT_ENUM_SUGGESTION
	property.hint_string = ",".join(sounds)


func apply() -> void:
	if(ui_utils.is_focus_silent()): return
	if(pitched): ui_utils.play_sfx_pitched(sound)
	else: ui_utils.play_sfx(sound)


func unapply() -> void:
	pass
