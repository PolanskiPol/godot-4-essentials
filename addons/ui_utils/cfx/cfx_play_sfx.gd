@tool
## Plays a random sound of the folder <event>/<variant> of UIUtils.SFX_DIR. On focus, also the one of unfocus/<variant> when
## the focus is lost and nothing else gets it
class_name CFXPlaySFX
extends AbstractCFX

const FOLDERS : Dictionary[Event, String] = {
	Event.NONE: "accept",
	Event.FOCUS: "focus",
	Event.CLICK: "click",
	Event.ACCEPT: "accept",
	Event.CANCEL: "cancel",
}
const UNFOCUS_FOLDER : String = "unfocus"

## Folder of the sounds inside the one of the event
@export var variant : String = "main"
## With a random pitch, between the ones of the config
@export var pitched : bool = false


func _init() -> void:
	event = Event.ACCEPT


func _validate_property(property : Dictionary) -> void:
	super(property)
	if(property.name != &"variant"): return
	var path : String = UIUtilsScript.SFX_DIR.path_join(FOLDERS[event])
	if(not DirAccess.dir_exists_absolute(path)): return
	property.hint = PROPERTY_HINT_ENUM_SUGGESTION
	property.hint_string = ",".join(DirAccess.get_directories_at(path))


func _get_events() -> Array[Event]:
	return [Event.FOCUS, Event.CLICK, Event.ACCEPT, Event.CANCEL]


func _start() -> void:
	if(event == Event.FOCUS and ui_utils.is_focus_silent()): return
	_play(FOLDERS[event])


func _stop() -> void:
	# From one node to another only the new one sounds
	if(event == Event.FOCUS and not ui_utils.is_focus_silent() and ui_utils.get_focused() == null): _play(UNFOCUS_FOLDER)


func _play(folder : String) -> void:
	if(pitched): ui_utils.play_sfx_pitched(folder.path_join(variant))
	else: ui_utils.play_sfx(folder.path_join(variant))
