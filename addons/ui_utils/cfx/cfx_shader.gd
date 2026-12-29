@tool
## Applies a canvas_item shader to the control. Several ones are applied one over the result of another: by the priority of
## their managers and then in the order of the tree, over the material the control already has and under its outline.
## Its parameters are the ones of the shader, in the inspector or with set_shader_parameter()
class_name CFXShader
extends AbstractCFX

const ShaderMerger : GDScript = preload("shader_merger.gd")
const PARAMETER_PREFIX : String = "shader_parameter/"
## Uniforms (vec2) set by this node if the shader has them: the pixels of the control and the ones from its corner to the
## mouse, smoothed
const SIZE_UNIFORM : StringName = &"node_size"
const POINTER_UNIFORM : StringName = &"node_pointer"
## Uniform (bool) set by this node in labels, if it isn't changed: all they draw is text
const TEXT_UNIFORM : StringName = &"paint_text"
## Uniform (bool) set by this node in the controls that only draw textures
const TEXTURES_UNIFORM : StringName = &"only_textures"
## The higher the faster it gets to the mouse
const POINTER_SPEED : float = 3.0

@export var shader : Shader = null:
	set(value):
		if(shader == value): return
		if(Engine.is_editor_hint()):
			if(shader != null): shader.changed.disconnect(_on_shader_changed)
			if(value != null): value.changed.connect(_on_shader_changed)
		shader = value
		_on_shader_changed()
		if(control != null and ui_utils.has_layer(self)): ui_utils.refresh_material(control)

## The ones changed, the rest have the value of the shader
var _parameters : Dictionary[StringName, Variant] = {}
## Of the control, while it is applied. UIUtils sets it with the prefix of the uniforms of this shader in it
var _material : ShaderMaterial = null
var _uniform_prefix : String = ""
var _pointer : Vector2 = Vector2.ZERO


func _init() -> void:
	# Only while a shader with POINTER_UNIFORM is applied
	set_process(false)


func _process(delta : float) -> void:
	_pointer = _pointer.lerp(control.get_local_mouse_position(), 1.0 - exp(-POINTER_SPEED * delta))
	_material.set_shader_parameter(_uniform_prefix + POINTER_UNIFORM, _pointer)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings : PackedStringArray = super()
	if(shader == null): warnings.append("It has no shader.")
	elif(shader.get_mode() != Shader.MODE_CANVAS_ITEM): warnings.append("The shader has to be of the type canvas_item.")
	elif(ShaderMerger.get_problem(shader) != ""):
		warnings.append("The shader only works alone, not with other CFXShader or an outline: %s." % ShaderMerger.get_problem(shader))
	return warnings


func _get_property_list() -> Array[Dictionary]:
	var properties : Array[Dictionary] = []
	if(shader == null): return properties
	for uniform : Dictionary in shader.get_shader_uniform_list(true):
		if(uniform.name in [SIZE_UNIFORM, POINTER_UNIFORM, TEXTURES_UNIFORM]): continue
		var property : Dictionary = uniform.duplicate()
		if(uniform.usage & (PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP)): property.hint_string = PARAMETER_PREFIX
		else:
			property.name = PARAMETER_PREFIX + uniform.name
			# Only the ones changed are saved, the rest follow the shader
			property.usage = PROPERTY_USAGE_DEFAULT if _parameters.has(StringName(uniform.name)) else PROPERTY_USAGE_EDITOR
		properties.append(property)
	return properties


func _set(property : StringName, value : Variant) -> bool:
	if(not property.begins_with(PARAMETER_PREFIX)): return false
	set_shader_parameter(property.trim_prefix(PARAMETER_PREFIX), value)
	return true


func _get(property : StringName) -> Variant:
	return get_shader_parameter(property.trim_prefix(PARAMETER_PREFIX)) if property.begins_with(PARAMETER_PREFIX) else null


func _property_can_revert(property : StringName) -> bool:
	return property.begins_with(PARAMETER_PREFIX) and _parameters.has(StringName(property.trim_prefix(PARAMETER_PREFIX)))


func _property_get_revert(property : StringName) -> Variant:
	return _get_default(property.trim_prefix(PARAMETER_PREFIX)) if property.begins_with(PARAMETER_PREFIX) else null


func apply() -> void:
	ui_utils.add_layer(self)
	ui_utils.refresh_material(control)


func unapply() -> void:
	ui_utils.remove_layer(self)
	ui_utils.refresh_material(control)
	set_material(null, "")


## Like the one of ShaderMaterial, also while it is applied. Null for the value of the shader
func set_shader_parameter(parameter : StringName, value : Variant) -> void:
	var was_changed : bool = _parameters.has(parameter)
	if(value == null or (Engine.is_editor_hint() and is_same(value, _get_default(parameter)))): _parameters.erase(parameter)
	else: _parameters[parameter] = value
	if(_material != null):
		_material.set_shader_parameter(_uniform_prefix + parameter, value)
		# Maybe it isn't (or it is again) one of the set by this node
		if(parameter in [SIZE_UNIFORM, TEXT_UNIFORM]): set_material(_material, _uniform_prefix)
	if(Engine.is_editor_hint() and was_changed != _parameters.has(parameter)): notify_property_list_changed()


func get_shader_parameter(parameter : StringName) -> Variant:
	return _parameters[parameter] if _parameters.has(parameter) else _get_default(parameter)


## UIUtils calls it when the material of the control changes, null when this shader isn't in it
func set_material(material : ShaderMaterial, uniform_prefix : String) -> void:
	_material = material
	_uniform_prefix = uniform_prefix
	var uniforms : PackedStringArray = ShaderMerger.get_uniforms(shader) if material != null else PackedStringArray()
	set_process(POINTER_UNIFORM in uniforms)
	var follows_size : bool = SIZE_UNIFORM in uniforms and not _parameters.has(SIZE_UNIFORM)
	if(follows_size != control.resized.is_connected(_update_size)):
		if(follows_size): control.resized.connect(_update_size)
		else: control.resized.disconnect(_update_size)
	if(follows_size): _update_size()
	if(TEXT_UNIFORM in uniforms and not _parameters.has(TEXT_UNIFORM) and (control is Label or control is RichTextLabel)):
		material.set_shader_parameter(uniform_prefix + TEXT_UNIFORM, true)
	if(TEXTURES_UNIFORM in uniforms and (control is TextureRect or control is TextureButton or control is NinePatchRect or control is TextureProgressBar)):
		material.set_shader_parameter(uniform_prefix + TEXTURES_UNIFORM, true)


func _update_size() -> void:
	_material.set_shader_parameter(_uniform_prefix + SIZE_UNIFORM, control.size)


func _lasts() -> bool:
	return true


func _changes_look() -> bool:
	return true


func _get_default(parameter : StringName) -> Variant:
	return RenderingServer.shader_get_parameter_default(shader.get_rid(), parameter) if shader != null else null


func _on_shader_changed() -> void:
	notify_property_list_changed()
	update_configuration_warnings()
