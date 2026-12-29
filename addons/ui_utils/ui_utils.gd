extends Node

const ON_FOCUS : String = "ui_util:on_focus:"
const ON_CLICK : String = "ui_util:on_click:"
const ON_ACCEPT : String = "ui_util:on_accept:"
const ON_CANCEL : String = "ui_util:on_cancel:"
const EXIST_ANIMATE : String = "ui_util:exist:animate:"
const VARIATION : String = "variation"
const ON_VARIATION : String = "variation:"
## What the groups "ui_util:<event>:variation" add to the variation of the node: Card is CardFocus while focused
const VARIATION_SUFFIXES : Dictionary[String, String] = {
	ON_FOCUS: "Focus",
	ON_CLICK: "Pressed",
}
## Sounds of the game, outside of the addon so updating it doesn't touch them. Every folder <event>/<variant> has the
## sounds of the groups "ui_util:on_<event>:play_sfx:<variant>", a random one is played. The plugin creates it with the
## sounds of default_sfx if it doesn't exist
const SFX_DIR : String = "res://ui_utils/config/sfx"
const FOCUS_OUTLINE : StringName = &"ui_util:on_focus:outline"
const CLICK_OUTLINE : StringName = &"ui_util:on_click:outline"
const EXIST_OUTLINE : StringName = &"ui_util:exist:outline"
## Gets the focus every time it appears: it or any of its parents is shown, or it enters the tree visible
const AUTOFOCUS : StringName = &"ui_util:autofocus"
const FOCUS_EXPAND : StringName = &"ui_util:on_focus:expand"
const CLICK_CONTRACT : StringName = &"ui_util:on_click:contract"
## Of the managers of the effects that are nodes (see AbstractCFXManager), and of the groups that do the same. When several
## effects change the same of a control the highest one is seen, the last one applied if they have the same
const PRIORITY_NONE : int = 0
const PRIORITY_FOCUS : int = 10
const PRIORITY_CLICK : int = 20
## Group of the CFXMAll, for the *_all() functions
const CFX_ALL : StringName = &"_uiu_cfx_all"
## Shared by every outlined node: the material it had before is kept in a meta and given back
const OUTLINE_MATERIAL : ShaderMaterial = preload("outline/ui_outline.tres")
## Animations that last while the node is in the group, with what stops them. See _refresh_exist()
const EXIST_LOOPS : Dictionary[StringName, StringName] = {
	&"loop_spin": &"stop_loop_spin",
	&"loop_ping": &"stop_loop_ping",
	&"loop_pulse": &"stop_loop_pulse",
}
const ShaderMerger : GDScript = preload("cfx/shader_merger.gd")
const ConfigScript : GDScript = preload("ui_utils_config.gd")
## Values of the effects and sounds of the game, a UIUtilsConfig. The plugin creates it if it doesn't exist
const CONFIG_PATH : String = "res://ui_utils/config/ui_utils_config.tres"

var config : ConfigScript = _load_config()

var _focused : Control = null
var _hovered : Control = null
var _hover_target : Control = null
var _pressed : Control = null
var _sfx : Dictionary[String, Array] = {}
## Players that finished their sound, to be used again
var _idle_players : Array[AudioStreamPlayer] = []
## No focus sounds meanwhile, see focus_silently()
var _silent_focus : bool = false
## Instance ids of the nodes with every effect of "ui_util:exist:" on, by group
var _existing : Dictionary[StringName, Dictionary] = {}
## Effects applied of every control that can share something with others of it, in order, by its instance id
var _layers : Dictionary[int, Array] = {}
## Variations missing in the theme already warned about
var _warned_variations : Dictionary[StringName, bool] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().gui_focus_changed.connect(_set_focused)
	get_tree().node_added.connect(_on_node_added)
	for node : Node in get_tree().root.find_children("*", "Control", true, false): _on_node_added(node)


func _process(_delta : float) -> void:
	_refresh_exist()
	if(is_instance_valid(_focused) and not _focused.is_visible_in_tree()): _set_focused(null)
	var hovered : Control = get_viewport().gui_get_hovered_control()
	if(hovered != _hovered): _on_hovered(hovered)


func _input(event : InputEvent) -> void:
	if(event.is_action_pressed(&"ui_cancel") and not event.is_echo()):
		var cancelled : Control = _find_with(get_viewport().gui_get_focus_owner(), ON_CANCEL)
		if(cancelled != null):
			_play_sfx_of(cancelled, ON_CANCEL, "cancel")
			_notify_managers(cancelled, ON_CANCEL, true)
		return
	var target : Control = null
	if(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT): target = get_viewport().gui_get_hovered_control()
	elif(event.is_action(&"ui_accept") and not event.is_echo()): target = get_viewport().gui_get_focus_owner()
	else: return
	if(event.is_pressed() and event is InputEventKey and _is_editing_text(target)): return
	if(event.is_pressed()): _press(_find_with(target, ON_CLICK))
	else: _release()


func _on_hovered(hovered : Control) -> void:
	_hovered = hovered
	var target : Control = _find_with(hovered, ON_FOCUS)
	if(target == _hover_target): return
	var left : Control = _hover_target
	_hover_target = target
	if(target != null):
		if(target.focus_mode == Control.FOCUS_ALL): target.grab_focus()
		else: _set_focused(target)
	elif(is_instance_valid(left) and left == _focused):
		if(left.has_focus()): left.release_focus()
		_set_focused(get_viewport().gui_get_focus_owner())


func _load_config() -> ConfigScript:
	var loaded : ConfigScript = null
	if(ResourceLoader.exists(CONFIG_PATH)): loaded = load(CONFIG_PATH) as ConfigScript
	return loaded if loaded != null else ConfigScript.new()


func _on_node_added(node : Node) -> void:
	if(not node is Control): return
	# Every button, its groups are read when pressed: they can be added at any time
	if(node is BaseButton and not (node as BaseButton).pressed.is_connected(_on_accepted)):
		(node as BaseButton).pressed.connect(_on_accepted.bind(node))
	# Already outlined the first time it is drawn, the rest is up to _refresh_exist()
	if(node.is_in_group(EXIST_OUTLINE)): refresh_material(node)
	if(node.is_in_group(AUTOFOCUS)):
		_connect_autofocus(node)
		autofocus(node)
	for group : StringName in node.get_groups():
		if(not group.begins_with(EXIST_ANIMATE)): continue
		var animation : String = group.trim_prefix(EXIST_ANIMATE)
		if(not EXIST_LOOPS.has(animation)): _animate_exist.call_deferred(node, animation)


func _on_accepted(button : BaseButton) -> void:
	_play_sfx_of(button, ON_ACCEPT, "accept")


func _animate_exist(control, animation : String) -> void:
	if(is_instance_valid(control) and control.is_inside_tree()): call(animation, control)


## Turns the effects of the groups "ui_util:exist:" on and off. Nothing tells when a node is added to a group or removed
## from it, so it's checked every frame
func _refresh_exist() -> void:
	_refresh_exist_group(EXIST_OUTLINE, refresh_material, refresh_material)
	_refresh_exist_group(AUTOFOCUS, _connect_autofocus, _disconnect_autofocus)
	for animation : StringName in EXIST_LOOPS:
		_refresh_exist_group(EXIST_ANIMATE + animation, Callable(self, animation), Callable(self, EXIST_LOOPS[animation]))


func _refresh_exist_group(group : StringName, start : Callable, stop : Callable) -> void:
	var ids : Dictionary = _existing.get_or_add(group, {})
	for node : Node in get_tree().get_nodes_in_group(group):
		if(not node is Control or ids.has(node.get_instance_id())): continue
		ids[node.get_instance_id()] = true
		start.call(node)
	for id : int in ids.keys():
		var node : Node = instance_from_id(id) as Node
		# Out of the tree but still in the group: it goes on when it comes back
		if(node != null and node.is_in_group(group)): continue
		ids.erase(id)
		if(node != null): stop.call(node)


## Gives it the focus without the sounds of focus and unfocus, like the first button of a menu when it opens
func focus_silently(control : Control) -> void:
	_silent_focus = true
	control.grab_focus()
	_silent_focus = false


## Like focus_silently(), at the end of the frame and only if it is visible then: what shows it can still be working
func autofocus(control : Control) -> void:
	_autofocus_now.call_deferred(control)


## Without type: it can be freed by now
func _autofocus_now(control) -> void:
	if(not is_instance_valid(control) or not control.is_visible_in_tree() or control.has_focus()): return
	if(control.get_focus_mode_with_override() == Control.FOCUS_NONE):
		push_warning("UI Utils: %s can't get the focus, its focus mode is None" % control.get_path())
		return
	focus_silently(control)


func _connect_autofocus(control : Control) -> void:
	var on_changed : Callable = autofocus.bind(control)
	if(not control.visibility_changed.is_connected(on_changed)): control.visibility_changed.connect(on_changed)


func _disconnect_autofocus(control : Control) -> void:
	var on_changed : Callable = autofocus.bind(control)
	if(control.visibility_changed.is_connected(on_changed)): control.visibility_changed.disconnect(on_changed)


func is_focus_silent() -> bool:
	return _silent_focus


## The one with the effects of focus on: focused or hovered. Null if there is none
func get_focused() -> Control:
	return _focused


## Shakes every visible node of the group, only the ones inside within if it isn't null. See shake()
func shake_all(strength : float = 1.0, within : Node = null) -> void:
	for control : Control in get_tree().get_nodes_in_group(&"ui_util:on_all:animate:shake"):
		if(_is_visible_within(control, within)): shake(control, strength, config.shake_all_vertical)
	for effect : AbstractCFX in _get_effects_of_all(CFXShake):
		if(_is_visible_within(effect.control, within)): shake(effect.control, strength * effect.strength, config.shake_all_vertical)


func _is_visible_within(control : Control, within : Node) -> bool:
	return control.is_visible_in_tree() and (within == null or within == control or within.is_ancestor_of(control))


func fade_in_all() -> void:
	_all(&"ui_util:on_all:animate:fade_in", fade_in, CFXFadeIn)


func fade_out_all() -> void:
	_all(&"ui_util:on_all:animate:fade_out", fade_out, CFXFadeOut)


func play_sfx(category : String) -> void:
	_play(category, 1.0)


func play_sfx_pitched(category : String) -> void:
	_play(category, randf_range(config.pitch_min, config.pitch_max))


func expand(control : Control) -> Tween:
	return _scale_to(control, config.expand_scale)


func contract(control : Control) -> Tween:
	return _scale_to(control, config.contract_scale)


func size_to_regular(control : Control) -> Tween:
	return _scale_to(control, 1.0)


## To the size of its effect with the highest priority (node or group), else its regular one
func refresh_scale(control : Control) -> Tween:
	var priority : int = -1
	var target : float = 1.0
	if(control == _pressed and control.is_in_group(CLICK_CONTRACT) and not _is_disabled(control)):
		priority = PRIORITY_CLICK
		target = config.contract_scale
	elif(control == _focused and control.is_in_group(FOCUS_EXPAND)):
		priority = PRIORITY_FOCUS
		target = config.expand_scale
	for effect : AbstractCFX in _get_layers(control):
		if(not (effect is CFXExpand or effect is CFXContract) or effect.get_priority() <= priority): continue
		priority = effect.get_priority()
		target = config.expand_scale if effect is CFXExpand else config.contract_scale
	return _scale_to(control, target)


## Says that the effect is applied, for the ones that share something with others of its control. False if there already
## was another one of its class, or itself
func add_layer(effect : AbstractCFX) -> bool:
	var layers : Array = _layers.get_or_add(effect.control.get_instance_id(), [])
	var first : bool = not _has_same_class(layers, effect)
	if(not layers.has(effect)): layers.append(effect)
	return first


## False if it wasn't applied, or if there still is another one of its class
func remove_layer(effect : AbstractCFX) -> bool:
	if(not has_layer(effect)): return false
	var id : int = effect.control.get_instance_id()
	_layers[id].erase(effect)
	var last : bool = not _has_same_class(_layers[id], effect)
	if(_layers[id].is_empty()): _layers.erase(id)
	return last


func has_layer(effect : AbstractCFX) -> bool:
	return _layers.get(effect.control.get_instance_id(), []).has(effect)


func _has_same_class(layers : Array, effect : AbstractCFX) -> bool:
	return layers.any(func(other : AbstractCFX) -> bool: return other.get_script() == effect.get_script())


## The effects applied, the last one first
func _get_layers(control : Control) -> Array:
	var layers : Array = _layers.get(control.get_instance_id(), []).duplicate()
	layers.reverse()
	return layers


## Shakes it from side to side, fading out. The stronger the farther, and above 1 also the longer. vertical is the part
## of the distance it goes up and down at random too. A shake weaker than what is left of the one running does nothing
func shake(control : Control, strength : float = 1.0, vertical : float = 0.0) -> Tween:
	var running : Tween = control.get_meta(&"_uiu_shake") if control.has_meta(&"_uiu_shake") else null
	if(running != null and running.is_valid() and strength < _get_shake_left(control, running)): return running
	var swings : int = roundi(config.shake_swings * maxf(strength, 1.0))
	var tween : Tween = _tween(control, &"_uiu_shake").set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	control.set_meta(&"_uiu_shake_strength", strength)
	for swing : int in swings + 1:
		var distance : float = config.shake_distance * strength * (1.0 - float(swing) / swings)
		var target : Vector2 = Vector2(distance if swing % 2 == 0 else -distance, distance * vertical * randf_range(-1.0, 1.0))
		tween.tween_property(control, ^"offset_transform_position", target, config.shake_swing_duration)
	return tween


## Strength left of the shake running on control, see shake()
func _get_shake_left(control : Control, running : Tween) -> float:
	var strength : float = control.get_meta(&"_uiu_shake_strength", 0.0)
	var duration : float = (roundi(config.shake_swings * maxf(strength, 1.0)) + 1) * config.shake_swing_duration
	return strength * (1.0 - running.get_total_elapsed_time() / duration)


func loop_pulse(control : Control) -> void:
	control.pivot_offset_ratio = Vector2(0.5, 0.5)
	var tween : Tween = _tween(control, &"_uiu_pulse").set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(control, ^"scale", Vector2.ONE * config.pulse_scale, config.pulse_duration)
	tween.tween_property(control, ^"scale", Vector2.ONE, config.pulse_duration)


func stop_loop_pulse(control : Control) -> void:
	_tween(control, &"_uiu_pulse").tween_property(control, ^"scale", Vector2.ONE, config.pulse_stop_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func ping(control : Control) -> Tween:
	var copy : Control = _copy_behind(control)
	var tween : Tween = get_tree().create_tween().bind_node(copy).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(copy, ^"offset_transform_scale", Vector2.ONE * config.ping_scale, config.ping_duration).from(Vector2.ONE)
	tween.parallel().tween_property(copy, ^"modulate:a", 0.0, config.ping_duration).from(config.ping_alpha)
	tween.tween_callback(copy.queue_free)
	return tween


func loop_ping(control : Control) -> void:
	var copy : Control = control.get_meta(&"_uiu_ping_copy") if control.has_meta(&"_uiu_ping_copy") else null
	if(copy == null):
		copy = _copy_behind(control)
		control.set_meta(&"_uiu_ping_copy", copy)
	var tween : Tween = _tween(control, &"_uiu_ping").set_loops().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(copy, ^"offset_transform_scale", Vector2.ONE * config.ping_scale, config.loop_ping_duration).from(Vector2.ONE)
	tween.parallel().tween_property(copy, ^"modulate:a", 0.0, config.loop_ping_duration).from(config.ping_alpha)
	tween.tween_interval(config.loop_ping_interval)


func stop_loop_ping(control : Control) -> void:
	_kill(control, &"_uiu_ping")
	if(not control.has_meta(&"_uiu_ping_copy")): return
	(control.get_meta(&"_uiu_ping_copy") as Control).queue_free()
	control.remove_meta(&"_uiu_ping_copy")


func spin(control : Control) -> Tween:
	var tween : Tween = _tween(control, &"_uiu_spin").set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(control, ^"offset_transform_rotation", TAU, config.spin_duration).from(0.0)
	tween.tween_callback(control.set.bind(&"offset_transform_rotation", 0.0))
	return tween


func loop_spin(control : Control) -> void:
	var tween : Tween = _tween(control, &"_uiu_spin").set_loops()
	tween.tween_property(control, ^"offset_transform_rotation", TAU, config.loop_spin_duration).from(0.0)


func stop_loop_spin(control : Control) -> void:
	var tween : Tween = _tween(control, &"_uiu_spin")
	tween.tween_property(control, ^"offset_transform_rotation", TAU, config.spin_stop_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(control.set.bind(&"offset_transform_rotation", 0.0))


## Moves it to target, in the coordinates of its parent (position). Inside a Container the container puts it back
## when it sorts its children: move the container or use move_to_global on something outside one
func move_to(control : Control, target : Vector2, duration : float = config.move_duration) -> Tween:
	var tween : Tween = _tween(control, &"_uiu_move")
	tween.tween_property(control, ^"position", target, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tween


## Moves it to target, in the coordinates of the canvas (global_position)
func move_to_global(control : Control, target : Vector2, duration : float = config.move_duration) -> Tween:
	var tween : Tween = _tween(control, &"_uiu_move")
	tween.tween_property(control, ^"global_position", target, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tween


func fade_in(control : Control) -> Tween:
	if(not control.visible):
		control.modulate.a = 0.0
		control.show()
	var tween : Tween = _tween(control, &"_uiu_fade")
	tween.tween_property(control, ^"modulate:a", 1.0, config.fade_in_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tween


func fade_out(control : Control) -> Tween:
	var tween : Tween = _tween(control, &"_uiu_fade")
	tween.tween_property(control, ^"modulate:a", 0.0, config.fade_out_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(control.hide)
	tween.tween_callback(control.set_indexed.bind(^"modulate:a", 1.0))
	return tween


func _set_focused(control : Control) -> void:
	if(control == _focused): return
	var previous : Control = _focused
	_focused = control
	if(is_instance_valid(previous)): _apply_focus(previous, false)
	if(control != null): _apply_focus(control, true)


func _apply_focus(control : Control, focused : bool) -> void:
	# From one node to another only the new one sounds
	if(not _silent_focus and (focused or _focused == null)): _play_sfx_of(control, ON_FOCUS, "focus" if focused else "unfocus")
	# Before the effects: the copies of the pings draw the outline and the variation too
	refresh_material(control)
	refresh_variation(control)
	for group : StringName in control.get_groups():
		if(not group.begins_with(ON_FOCUS)): continue
		var effect : String = group.trim_prefix(ON_FOCUS)
		match effect:
			"expand":
				if(focused): expand(control)
				else: size_to_regular(control)
			"animate:shake":
				if(focused): shake(control)
			"animate:loop_pulse":
				if(focused): loop_pulse(control)
				else: stop_loop_pulse(control)
			"animate:loop_ping":
				if(focused): loop_ping(control)
				else: stop_loop_ping(control)
	_notify_managers(control, ON_FOCUS, focused)


func _press(control : Control) -> void:
	if(control == null): return
	var previous : Control = _pressed
	_pressed = control
	if(is_instance_valid(previous) and previous != control):
		refresh_material(previous)
		refresh_variation(previous)
		_notify_managers(previous, ON_CLICK, false)
	var disabled : bool = _is_disabled(control)
	if(not disabled): _play_sfx_of(control, ON_CLICK, "click")
	refresh_material(control)
	refresh_variation(control)
	for group : StringName in control.get_groups():
		if(not group.begins_with(ON_CLICK)): continue
		var effect : String = group.trim_prefix(ON_CLICK)
		if(disabled and effect != "animate:shake"): continue
		match effect:
			"contract": contract(control)
			"animate:shake": shake(control)
			"animate:ping": ping(control)
			"animate:spin": spin(control)
	_notify_managers(control, ON_CLICK, true)


func _release() -> void:
	var control : Control = _pressed
	_pressed = null
	if(not is_instance_valid(control)): return
	refresh_material(control)
	refresh_variation(control)
	if(control.is_in_group(CLICK_CONTRACT)): refresh_scale(control)
	_notify_managers(control, ON_CLICK, false)


## The AbstractCFXManager of the control for the event of that prefix
func _get_managers(control : Control, prefix : String) -> Array[AbstractCFXManager]:
	var managers : Array[AbstractCFXManager] = []
	for child : Node in control.get_children():
		if(child is AbstractCFXManager and child.control == control and child._get_event() == prefix): managers.append(child)
	return managers


func _notify_managers(control : Control, prefix : String, started : bool) -> void:
	for manager : AbstractCFXManager in _get_managers(control, prefix): manager._on_event(started)


## The manageables of every CFXMAll that are of that class
func _get_effects_of_all(effect_type : GDScript) -> Array[AbstractCFX]:
	var effects : Array[AbstractCFX] = []
	for manager : CFXMAll in get_tree().get_nodes_in_group(CFX_ALL):
		for effect : AbstractCFX in manager._get_manageables():
			if(is_instance_of(effect, effect_type) and effect.control != null and not effects.has(effect)): effects.append(effect)
	return effects


## Its material with the ones of its effects. Outlined while it exists, while focused or while pressed (not disabled), by
## its groups. Also with a CFXOutline applied. With CFXShader, they are joined with its material and the outline
func refresh_material(control : Control) -> void:
	var outlined : bool = control.is_in_group(EXIST_OUTLINE) \
		or (control == _focused and control.is_in_group(FOCUS_OUTLINE)) \
		or (control == _pressed and control.is_in_group(CLICK_OUTLINE) and not _is_disabled(control)) \
		or _get_layers(control).any(func(effect : AbstractCFX) -> bool: return effect is CFXOutline)
	var effects : Array[CFXShader] = _get_shader_effects(control)
	var joined : Material = _get_meta_or_null(control, &"_uiu_joined_material")
	var switched : bool = control.material != null and (control.material == OUTLINE_MATERIAL or control.material == joined)
	# The same as now: the material isn't made again
	var key : Array = [outlined]
	for effect : CFXShader in effects: key.append_array([effect.get_instance_id(), effect.shader.get_instance_id()])
	if(switched == (outlined or not effects.is_empty()) and (not switched or control.get_meta(&"_uiu_material_key", []) == key)): return
	var own : Material = _get_meta_or_null(control, &"_uiu_material") if switched else control.material
	for meta : StringName in [&"_uiu_material", &"_uiu_joined_material", &"_uiu_material_key"]:
		if(control.has_meta(meta)): control.remove_meta(meta)
	if(outlined or not effects.is_empty()):
		control.set_meta(&"_uiu_material", own)
		control.set_meta(&"_uiu_material_key", key)
	if(effects.is_empty()): control.material = OUTLINE_MATERIAL if outlined else own
	else:
		control.material = _join_materials(control, own as ShaderMaterial, effects, outlined)
		control.set_meta(&"_uiu_joined_material", control.material)
	# The copy of a ping in a loop keeps looking like it
	if(control.has_meta(&"_uiu_ping_copy")): (control.get_meta(&"_uiu_ping_copy") as Control).material = control.material


## get_meta() with null as the default prints an error when there is none
func _get_meta_or_null(control : Control, meta : StringName) -> Variant:
	return control.get_meta(meta) if control.has_meta(meta) else null


## The CFXShader applied in the order they are drawn, the last one over the rest
func _get_shader_effects(control : Control) -> Array[CFXShader]:
	var effects : Array[CFXShader] = []
	for effect : AbstractCFX in _get_layers(control):
		if(effect is CFXShader and effect.shader != null and effect.shader.get_mode() == Shader.MODE_CANVAS_ITEM): effects.append(effect)
	effects.sort_custom(func(a : CFXShader, b : CFXShader) -> bool:
		if(a.get_priority() != b.get_priority()): return a.get_priority() < b.get_priority()
		return a.get_index() < b.get_index())
	return effects


## A new material with the shaders of all of them. The ones that can't be joined are left out, with a warning
func _join_materials(control : Control, own : ShaderMaterial, effects : Array[CFXShader], outlined : bool) -> ShaderMaterial:
	# ShaderMaterial or CFXShader, both have shader and get_shader_parameter()
	var sources : Array[Object] = []
	if(own != null and own.shader != null): sources.append(own)
	sources.append_array(effects)
	if(outlined): sources.append(OUTLINE_MATERIAL)
	if(sources.size() > 1): sources = sources.filter(_can_join.bind(control))
	var material : ShaderMaterial = ShaderMaterial.new()
	var shaders : Array[Shader] = []
	for source : Object in sources: shaders.append(source.shader)
	if(shaders.size() == 1): material.shader = shaders[0]
	elif(not shaders.is_empty()): material.shader = ShaderMerger.merge(shaders)
	for index : int in sources.size():
		var prefix : String = ShaderMerger.get_prefix(index) if sources.size() > 1 else ""
		for uniform : String in ShaderMerger.get_uniforms(shaders[index]):
			var value : Variant = sources[index]._parameters.get(StringName(uniform)) if sources[index] is CFXShader \
				else sources[index].get_shader_parameter(uniform)
			if(value != null): material.set_shader_parameter(prefix + uniform, value)
		if(sources[index] is CFXShader): sources[index].set_material(material, prefix)
	return material


func _can_join(source : Object, control : Control) -> bool:
	var problem : String = ShaderMerger.get_problem(source.shader)
	if(problem == ""): return true
	if(source is CFXShader): source.set_material(null, "")
	push_warning("UI Utils: a shader of %s can't be applied with the rest, %s (%s)" % [control.get_path(), problem, source.shader.resource_path])
	return false


## The variation of its groups while pressed (not disabled) or focused, else the one it had before the first switch.
## The groups "ui_util:<event>:variation" switch to its variation (or its class without one) with the suffix of the
## event, and "ui_util:<event>:variation:<name>" to that one. What the theme of the node doesn't have changes nothing.
## Its CFXVariation do the same, by their priority
func refresh_variation(control : Control) -> void:
	var priority : int = -1
	var wanted : StringName = &""
	if(control == _pressed and not _is_disabled(control)):
		wanted = _variation_of(control, ON_CLICK)
		if(wanted != &""): priority = PRIORITY_CLICK
	if(wanted == &"" and control == _focused):
		wanted = _variation_of(control, ON_FOCUS)
		if(wanted != &""): priority = PRIORITY_FOCUS
	for effect : AbstractCFX in _get_layers(control):
		if(not effect is CFXVariation): continue
		# By every manager: the theme can have the variation of the suffix of one and not the one of another
		for manager : AbstractCFXManager in effect._active_managers + [null]:
			var manager_priority : int = manager._get_priority() if manager != null else PRIORITY_NONE
			if(manager_priority <= priority): continue
			var found : StringName = _variation_of_effect(effect, manager)
			if(found == &""): continue
			priority = manager_priority
			wanted = found
	var switched : bool = control.has_meta(&"_uiu_variation")
	if(wanted != &""):
		if(not switched): control.set_meta(&"_uiu_variation", control.theme_type_variation)
		control.theme_type_variation = wanted
	elif(switched):
		control.theme_type_variation = control.get_meta(&"_uiu_variation")
		control.remove_meta(&"_uiu_variation")
	# The copy of a ping in a loop keeps looking like it
	if(control.has_meta(&"_uiu_ping_copy")):
		(control.get_meta(&"_uiu_ping_copy") as Control).theme_type_variation = control.theme_type_variation


## The one of its groups for the event of prefix, empty if it has none or the theme doesn't have it
func _variation_of(control : Control, prefix : String) -> StringName:
	for group : StringName in control.get_groups():
		if(not group.begins_with(prefix + ON_VARIATION)): continue
		return _get_named_variation(control, group.trim_prefix(prefix + ON_VARIATION))
	if(not control.is_in_group(prefix + VARIATION)): return &""
	return _get_suffixed_variation(control, VARIATION_SUFFIXES[prefix])


## The one of the effect applied by that manager, null for none: without a name it needs its suffix
func _variation_of_effect(effect : CFXVariation, manager : AbstractCFXManager) -> StringName:
	if(effect.variation != &""): return _get_named_variation(effect.control, effect.variation)
	if(manager == null or manager._get_variation_suffix() == ""): return &""
	return _get_suffixed_variation(effect.control, manager._get_variation_suffix())


func _get_named_variation(control : Control, named : StringName) -> StringName:
	if(_has_variation(control, named)): return named
	_warn_variation(control, named)
	return &""


func _get_suffixed_variation(control : Control, suffix : String) -> StringName:
	var base : StringName = control.get_meta(&"_uiu_variation", control.theme_type_variation)
	if(base == &""): base = control.get_class()
	var suffixed : StringName = base + suffix
	return suffixed if _has_variation(control, suffixed) else &""


## If any of the themes the node takes its look from has the variation, searched like Godot does: the ones of its parents
## up to the first that isn't a Control or a Window, the one of the project and the default one
func _has_variation(control : Control, variation : StringName) -> bool:
	var node : Node = control
	while(node is Control or node is Window):
		if(_theme_has(node.theme, variation)): return true
		node = node.get_parent()
	return _theme_has(ThemeDB.get_project_theme(), variation) or _theme_has(ThemeDB.get_default_theme(), variation)


func _theme_has(theme : Theme, variation : StringName) -> bool:
	return theme != null and theme.get_type_variation_base(variation) != &""


## Once for every variation, only in debug
func _warn_variation(control : Control, variation : StringName) -> void:
	if(not OS.is_debug_build() or _warned_variations.has(variation)): return
	_warned_variations[variation] = true
	push_warning("UI Utils: the theme of %s doesn't have the type variation %s" % [control.get_path(), variation])


## The keys of ui_accept (space, enter) are written in it
func _is_editing_text(control : Control) -> bool:
	return (control is LineEdit and (control as LineEdit).is_editing()) or (control is TextEdit and (control as TextEdit).editable)


func _is_disabled(control : Control) -> bool:
	return control is BaseButton and (control as BaseButton).disabled


func _play(category : String, pitch : float) -> void:
	if(not _sfx.has(category)):
		_sfx[category] = []
		for file : String in ResourceLoader.list_directory(SFX_DIR.path_join(category)):
			var stream : AudioStream = load(SFX_DIR.path_join(category).path_join(file)) as AudioStream
			if(stream != null): _sfx[category].append(stream)
	if(_sfx[category].is_empty()): return
	var player : AudioStreamPlayer = _get_player()
	player.stream = _sfx[category].pick_random()
	player.pitch_scale = pitch
	player.bus = config.sfx_bus
	player.play()


## One that already finished, or a new one if all of them are playing
func _get_player() -> AudioStreamPlayer:
	if(not _idle_players.is_empty()): return _idle_players.pop_back()
	var player : AudioStreamPlayer = AudioStreamPlayer.new()
	player.finished.connect(_idle_players.append.bind(player))
	add_child(player)
	return player


func _play_sfx_of(control : Control, prefix : String, action : String) -> void:
	for group : StringName in control.get_groups():
		if(group.begins_with(prefix + "play_sfx:")): play_sfx(action.path_join(group.get_slice(":", 3)))
		elif(group.begins_with(prefix + "play_sfx_pitched:")): play_sfx_pitched(action.path_join(group.get_slice(":", 3)))


func _find_with(control : Control, prefix : String) -> Control:
	while(control != null and not _has_prefix(control, prefix)): control = control.get_parent() as Control
	return control


func _has_prefix(control : Control, prefix : String) -> bool:
	for group : StringName in control.get_groups():
		if(group.begins_with(prefix)): return true
	return not _get_managers(control, prefix).is_empty()


func _copy_behind(control : Control) -> Control:
	var copy : Control = control.duplicate(Node.DUPLICATE_SCRIPTS)
	# Its effects would start in the copy too, and a ping would copy itself forever
	for effect : Node in copy.find_children("*", "AbstractCFXNode", true, false): effect.free()
	# The look it has now: duplicating re-runs the setters of its script, which could give the copy a variation of its
	# own instead of the one switched by its groups
	copy.theme_type_variation = control.theme_type_variation
	for meta : StringName in copy.get_meta_list(): copy.remove_meta(meta)
	for node : Control in [copy] + copy.find_children("*", "Control", true, false):
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.focus_mode = Control.FOCUS_NONE
	copy.show()
	copy.show_behind_parent = true
	copy.scale = Vector2.ONE
	copy.offset_transform_enabled = true
	copy.offset_transform_position = Vector2.ZERO
	copy.offset_transform_rotation = 0.0
	control.add_child(copy, false, Node.INTERNAL_MODE_FRONT)
	copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return copy


func _all(group : StringName, animation : Callable, effect_type : GDScript) -> void:
	for control : Control in get_tree().get_nodes_in_group(group):
		animation.call(control)
	for effect : AbstractCFX in _get_effects_of_all(effect_type): effect.apply()


func _scale_to(control : Control, value : float) -> Tween:
	var tween : Tween = _tween(control, &"_uiu_scale")
	tween.tween_property(control, ^"offset_transform_scale", Vector2.ONE * value, config.scale_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


func _tween(control : Control, key : StringName) -> Tween:
	_kill(control, key)
	control.offset_transform_enabled = true
	var tween : Tween = get_tree().create_tween().bind_node(control)
	control.set_meta(key, tween)
	return tween


func _kill(control : Control, key : StringName) -> void:
	if(control.has_meta(key)): (control.get_meta(key) as Tween).kill()
