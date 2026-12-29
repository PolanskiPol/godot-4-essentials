## Joins several canvas_item shaders in one, because a CanvasItem only has one material. Every shader is a stage that gets
## the result of the previous one: as COLOR and as TEXTURE, so the ones that sample around (blur, outline...) work too.
## The names of every stage get a prefix (cfx1_, cfx2_...), also its uniforms. The ones added here are cfx_name1, so they
## can't be the same.
## What can't be joined: see get_problem()
extends RefCounted

const PREFIX : String = "cfx%d_"
## Context of the fragment that the stages need, with the same name in every function
const CONTEXT_PARAMETERS : String = "sampler2D cfx_texture, vec2 cfx_texture_pixel, vec2 cfx_screen_uv, vec2 cfx_screen_pixel, vec4 cfx_fragcoord, vec2 cfx_vertex, vec2 cfx_node_uv"
const CONTEXT_ARGUMENTS : String = "cfx_texture, cfx_texture_pixel, cfx_screen_uv, cfx_screen_pixel, cfx_fragcoord, cfx_vertex, cfx_node_uv"
const CONTEXT_BUILT_INS : String = "TEXTURE, TEXTURE_PIXEL_SIZE, SCREEN_UV, SCREEN_PIXEL_SIZE, FRAGCOORD, VERTEX, UV"
const FRAGMENT_NAMES : Dictionary[String, String] = {
	"COLOR": "cfx_color",
	"UV": "cfx_uv",
	"TEXTURE": "cfx_texture",
	"TEXTURE_PIXEL_SIZE": "cfx_texture_pixel",
	"SCREEN_UV": "cfx_screen_uv",
	"SCREEN_PIXEL_SIZE": "cfx_screen_pixel",
	"FRAGCOORD": "cfx_fragcoord",
	"VERTEX": "cfx_vertex",
	# Not from Godot, of shaders/ui_common.gdshaderinc
	"UV_SHIFT": "(cfx_uv - cfx_node_uv)",
}
## Of the lights, with one result for the whole material
const UNSUPPORTED : PackedStringArray = [
	"NORMAL", "NORMAL_MAP", "NORMAL_MAP_DEPTH", "NORMAL_TEXTURE", "LIGHT_VERTEX", "SHADOW_VERTEX", "SPECULAR_SHININESS",
	"SPECULAR_SHININESS_TEXTURE", "AT_LIGHT_PASS", "POINT_COORD", "REGION_RECT",
]
const SAMPLE_FUNCTIONS : PackedStringArray = ["texture", "textureLod", "textureGrad", "texelFetch"]
const TOKENS : String = "//[^\\n]*|/\\*[\\s\\S]*?\\*/|[ \\t]*#(?:\\\\\\r?\\n|[^\\n])*|[A-Za-z_]\\w*|(?:\\d|\\.\\d)[\\w.]*|\\s+|[\\s\\S]"
const MAX_INCLUDES : int = 32

static var _parsed : Dictionary[String, ParsedShader] = {}
static var _merged : Dictionary[String, Shader] = {}
static var _token_regex : RegEx = null


## Function of a shader, with the ranges of its tokens
class ShaderFunction:
	var name : String = ""
	var start : int = 0
	## Names of its parameters, "" for the ones that aren't a sampler2D
	var samplers : PackedStringArray = []
	var parameters_start : int = 0
	var parameters_end : int = 0
	var body_start : int = 0
	var body_end : int = 0


class ParsedShader:
	var tokens : PackedStringArray = []
	var names : Dictionary[String, bool] = {}
	var uniforms : PackedStringArray = []
	var functions : Array[ShaderFunction] = []
	var render_modes : PackedStringArray = []
	## Statements that aren't part of the joined shader: [first token, last token]
	var skipped : Array[Vector2i] = []
	## Declarations of global uniforms, shared by every stage
	var globals : PackedStringArray = []
	var member_tokens : Dictionary[int, bool] = {}
	var problem : String = ""

	func get_function(name : String) -> ShaderFunction:
		for function : ShaderFunction in functions: if(function.name == name): return function
		return null


## Why it can't be joined with others, empty if it can
static func get_problem(shader : Shader) -> String:
	return _parse(shader).problem


static func get_uniforms(shader : Shader) -> PackedStringArray:
	return _parse(shader).uniforms


static func get_prefix(index : int) -> String:
	return PREFIX % (index + 1)


## The shader with all of them, in order, the same one for the same shaders. None can have a problem
static func merge(shaders : Array[Shader]) -> Shader:
	var key : String = ""
	for shader : Shader in shaders: key += _get_key(shader)
	if(_merged.has(key)): return _merged[key]
	var parsed : Array[ParsedShader] = []
	for shader : Shader in shaders: parsed.append(_parse(shader))
	var merged : Shader = Shader.new()
	merged.code = _write(parsed)
	for index : int in shaders.size():
		for uniform : String in parsed[index].uniforms:
			var texture : Texture = shaders[index].get_default_texture_parameter(uniform)
			if(texture != null): merged.set_default_texture_parameter(get_prefix(index) + uniform, texture)
	_merged[key] = merged
	return merged


static func _write(stages : Array[ParsedShader]) -> String:
	var modes : Dictionary[String, String] = {}
	var globals : Dictionary[String, bool] = {}
	for stage : ParsedShader in stages:
		# Only one blend is possible: the one of the last that chooses it
		for mode : String in stage.render_modes: modes["blend" if mode.begins_with("blend_") else mode] = mode
		for declaration : String in stage.globals: globals[declaration] = true
	var code : String = "shader_type canvas_item;\n"
	if(not modes.is_empty()): code += "render_mode %s;\n" % ", ".join(modes.values())
	for declaration : String in globals: code += declaration + "\n"
	var vertex : String = ""
	var calls : String = ""
	for index : int in stages.size():
		var number : int = index + 1
		var sample : String = "texture(cfx_texture, cfx_at)"
		if(index > 0): sample = "cfx_result%d(cfx_at, %s)" % [index, CONTEXT_ARGUMENTS]
		code += "\nvarying vec4 cfx_tint%d;\n" % number
		code += "vec4 cfx_source%d(vec2 cfx_at, %s) {\n\treturn %s;\n}\n" % [number, CONTEXT_PARAMETERS, sample]
		code += _write_stage(stages[index], index)
		code += "\nvec4 cfx_result%d(vec2 cfx_at, %s) {\n" % [number, CONTEXT_PARAMETERS]
		code += "\tvec4 cfx_source = cfx_source%d(cfx_at, %s);\n" % [number, CONTEXT_ARGUMENTS]
		code += "\tvec4 cfx_color = cfx_source * cfx_tint%d;\n" % number
		code += "\tcfx_fragment%d(cfx_at, cfx_source, cfx_color, %s);\n\treturn cfx_color;\n}\n" % [number, CONTEXT_ARGUMENTS]
		var function : ShaderFunction = stages[index].get_function("vertex")
		# The tint of the node is already in the result of the first stage
		if(index > 0): vertex += "\tcfx_tint%d = vec4(1.0);\n" % number
		if(function != null): vertex += "\t" + _write_vertex_body(stages[index], function, index) + "\n"
		if(index == 0): vertex += "\tcfx_tint%d = COLOR;\n" % number
		if(index > 0): calls += "\tcfx_source = cfx_color;\n\tcfx_color *= cfx_tint%d;\n" % number
		calls += "\tcfx_fragment%d(UV, cfx_source, cfx_color, %s);\n" % [number, CONTEXT_BUILT_INS]
	code += "\nvoid vertex() {\n%s}\n" % vertex
	code += "\nvoid fragment() {\n\tvec4 cfx_color = COLOR;\n\tvec4 cfx_source = texture(TEXTURE, UV);\n%s\tCOLOR = cfx_color;\n}\n" % calls
	return code


## Its declarations and functions with the prefix, and its fragment() as a function
static func _write_stage(stage : ParsedShader, index : int) -> String:
	# Functions called with TEXTURE: another version of each one, that samples the previous stage
	var versions : Dictionary[String, String] = {}
	var pending : Array[Array] = []
	var fragment : ShaderFunction = stage.get_function("fragment")
	var body : String = "{\n}"
	if(fragment != null):
		body = _write_tokens(stage, fragment.body_start, fragment.body_end, index, ["TEXTURE"], pending, true)
	while(not pending.is_empty()):
		var version : Array = pending.pop_back()
		var key : String = _get_version_name(version[0].name, version[1])
		if(versions.has(key)): continue
		versions[key] = ""
		versions[key] = _write_version(stage, version[0], version[1], index, pending)
	var code : String = ""
	var position : int = 0
	for skip : Vector2i in _get_gaps(stage):
		code += _write_tokens(stage, position, skip.x - 1, index, [], pending, false)
		position = skip.y + 1
		for function : ShaderFunction in stage.functions:
			if(function.start != skip.x or function.name in ["vertex", "fragment"]): continue
			code += _write_tokens(stage, function.start, function.body_end, index, [], pending, false) + "\n"
			for key : String in versions: if(key.begins_with(function.name + "@")): code += versions[key] + "\n"
	code += _write_tokens(stage, position, stage.tokens.size() - 1, index, [], pending, false)
	return code.strip_edges() + "\nvoid cfx_fragment%d(vec2 cfx_uv, vec4 cfx_source, inout vec4 cfx_color, %s) %s\n" % [index + 1, CONTEXT_PARAMETERS, body]


## Functions and skipped statements, in order
static func _get_gaps(stage : ParsedShader) -> Array[Vector2i]:
	var gaps : Array[Vector2i] = stage.skipped.duplicate()
	for function : ShaderFunction in stage.functions: gaps.append(Vector2i(function.start, function.body_end))
	gaps.sort()
	return gaps


static func _get_version_name(function : String, textures : PackedInt32Array) -> String:
	return function + "@" + "_".join(Array(textures).map(str))


static func _write_version(stage : ParsedShader, function : ShaderFunction, textures : PackedInt32Array, index : int, pending : Array[Array]) -> String:
	var samplers : PackedStringArray = []
	for position : int in textures: samplers.append(function.samplers[position])
	var head : String = _write_tokens(stage, function.start, function.parameters_start - 1, index, [], pending, false).strip_edges()
	head += "_" + "_".join(Array(textures).map(str))
	var parameters : String = _write_tokens(stage, function.parameters_start + 1, function.parameters_end - 1, index, [], pending, false)
	var body : String = _write_tokens(stage, function.body_start, function.body_end, index, samplers, pending, false)
	return "%s(%s, %s) %s" % [head, parameters, CONTEXT_PARAMETERS, body]


static func _write_vertex_body(stage : ParsedShader, function : ShaderFunction, index : int) -> String:
	var body : String = ""
	for position : int in range(function.body_start, function.body_end + 1):
		var token : String = stage.tokens[position]
		if(token == "COLOR" and index > 0): body += "cfx_tint%d" % (index + 1)
		else: body += _get_name(stage, position, index)
	return body


static func _get_name(stage : ParsedShader, position : int, index : int) -> String:
	var token : String = stage.tokens[position]
	if(token.strip_edges().begins_with("#")): return _write_directive(stage, token, index)
	if(not stage.names.has(token) or stage.member_tokens.has(position) or _get_previous(stage.tokens, position) == "."): return token
	return get_prefix(index) + token


static func _write_directive(stage : ParsedShader, directive : String, index : int) -> String:
	var tokens : PackedStringArray = _tokenize(directive.strip_edges().trim_prefix("#"))
	var code : String = "#"
	for position : int in tokens.size():
		var renamed : bool = stage.names.has(tokens[position]) and _get_previous(tokens, position) != "."
		code += get_prefix(index) + tokens[position] if renamed else tokens[position]
	return code


## textures: names of the samplers that are the previous stage there
static func _write_tokens(stage : ParsedShader, from : int, to : int, index : int, textures : PackedStringArray, pending : Array[Array], in_fragment : bool) -> String:
	var code : String = ""
	var position : int = from
	while(position <= to):
		var token : String = stage.tokens[position]
		var open : int = _get_next(stage.tokens, position)
		var is_call : bool = not textures.is_empty() and open <= to and open > position and stage.tokens[open] == "(" \
			and _get_previous(stage.tokens, position) != "."
		if(is_call and (token in SAMPLE_FUNCTIONS or stage.get_function(token) != null)):
			var close : int = _get_close(stage.tokens, open)
			var call_code : String = _write_call(stage, token, _get_arguments(stage.tokens, open, close), index, textures, pending, in_fragment)
			if(call_code != ""):
				code += call_code
				position = close + 1
				continue
		if(in_fragment and token == "discard"): code += "{ cfx_color = vec4(0.0); return; }"
		elif(in_fragment and FRAGMENT_NAMES.has(token) and _get_previous(stage.tokens, position) != "."): code += FRAGMENT_NAMES[token]
		else: code += _get_name(stage, position, index)
		position += 1
	return code


## Empty if none of its arguments is the previous stage
static func _write_call(stage : ParsedShader, name : String, arguments : Array[Vector2i], index : int, textures : PackedStringArray, pending : Array[Array], in_fragment : bool) -> String:
	var positions : PackedInt32Array = []
	var written : PackedStringArray = []
	for argument : int in arguments.size():
		var text : String = "".join(stage.tokens.slice(arguments[argument].x, arguments[argument].y + 1)).strip_edges()
		if(text in textures): positions.append(argument)
		written.append(_write_tokens(stage, arguments[argument].x, arguments[argument].y, index, textures, pending, in_fragment).strip_edges())
	if(positions.is_empty()): return ""
	if(name in SAMPLE_FUNCTIONS):
		# The first stage has the texture itself
		if(index == 0 or positions[0] != 0): return ""
		if(in_fragment and name != "texelFetch" and written[1] == "cfx_uv"): return "cfx_source"
		var at : String = "(vec2(%s) + 0.5) * cfx_texture_pixel" % written[1] if name == "texelFetch" else written[1]
		return "cfx_source%d(%s, %s)" % [index + 1, at, CONTEXT_ARGUMENTS]
	if(index == 0): return ""
	var function : ShaderFunction = stage.get_function(name)
	pending.append([function, positions])
	var suffix : String = _get_version_name("", positions).trim_prefix("@")
	return "%s%s_%s(%s, %s)" % [get_prefix(index), name, suffix, ", ".join(written), CONTEXT_ARGUMENTS]


static func _get_key(shader : Shader) -> String:
	return "%d:%d," % [shader.get_instance_id(), shader.code.hash()]


static func _parse(shader : Shader) -> ParsedShader:
	var key : String = _get_key(shader)
	if(_parsed.has(key)): return _parsed[key]
	var parsed : ParsedShader = ParsedShader.new()
	_parsed[key] = parsed
	if(shader.get_mode() != Shader.MODE_CANVAS_ITEM):
		parsed.problem = "it isn't a canvas_item shader"
		return parsed
	for token : String in _tokenize(_include(shader.code)):
		if(token.begins_with("//") or token.begins_with("/*")): parsed.tokens.append(" ")
		else: parsed.tokens.append(token)
	var tokens : PackedStringArray = parsed.tokens
	var position : int = 0
	while(position < tokens.size()):
		var token : String = tokens[position].strip_edges()
		if(token.begins_with("#")): _parse_directive(parsed, token)
		if(token == "" or token.begins_with("#")):
			position += 1
			continue
		position = _parse_statement(parsed, position) + 1
	_find_problem(parsed)
	return parsed


static func _parse_directive(parsed : ParsedShader, directive : String) -> void:
	var tokens : PackedStringArray = _tokenize(directive.trim_prefix("#").strip_edges())
	if(tokens.size() > 2 and tokens[0] == "define"): parsed.names[tokens[2]] = true
	if(tokens[0] != "define"): return
	for token : String in tokens:
		if(FRAGMENT_NAMES.has(token) or token in SAMPLE_FUNCTIONS): parsed.problem = "it has a #define with %s" % token


## Returns its last token
static func _parse_statement(parsed : ParsedShader, start : int) -> int:
	var tokens : PackedStringArray = parsed.tokens
	var words : PackedStringArray = []
	var last_word : String = ""
	var position : int = start
	while(position < tokens.size()):
		var token : String = tokens[position]
		if(token == "["): position = _get_close(tokens, position)
		elif(token == "(" or token == "{" or token == ";" or token == "=" or token == ":"): break
		elif(token.is_valid_ascii_identifier()):
			words.append(token)
			last_word = token
		position += 1
	if(words.is_empty() or position >= tokens.size()): return maxi(position, start)
	if(tokens[position] == "("): return _parse_function(parsed, start, last_word, position)
	var end : int = position
	while(end < tokens.size() and tokens[end] != ";"): end = _get_close(tokens, end) + 1 if tokens[end] in ["(", "{", "["] else end + 1
	match words[0]:
		"shader_type", "group_uniforms", "stencil_mode": parsed.skipped.append(Vector2i(start, end))
		"render_mode":
			parsed.render_modes = words.slice(1)
			parsed.skipped.append(Vector2i(start, end))
		"struct":
			parsed.names[last_word] = true
			for member : int in range(position + 1, end):
				if(tokens[_get_next(tokens, member)] in [";", ",", "["]): parsed.member_tokens[member] = true
		"global":
			parsed.globals.append("".join(tokens.slice(start, end + 1)))
			parsed.skipped.append(Vector2i(start, end))
		"const":
			parsed.names[last_word] = true
			# The rest of "const float a = 1.0, b = 2.0;"
			var index : int = position
			while(index < end):
				if(tokens[index] in ["(", "{", "["]): index = _get_close(tokens, index)
				elif(tokens[index] == ","): parsed.names[tokens[_get_next(tokens, index)]] = true
				index += 1
		_:
			parsed.names[last_word] = true
			if("uniform" in words): parsed.uniforms.append(last_word)
			# The parameters of the instance are for the whole node: it's a regular uniform
			if(words[0] == "instance"): tokens[start] = ""
			parsed.tokens = tokens
	return end


static func _parse_function(parsed : ParsedShader, start : int, name : String, open : int) -> int:
	var tokens : PackedStringArray = parsed.tokens
	var function : ShaderFunction = ShaderFunction.new()
	function.name = name
	function.start = start
	function.parameters_start = open
	function.parameters_end = _get_close(tokens, open)
	function.body_start = _get_next(tokens, function.parameters_end)
	function.body_end = _get_close(tokens, function.body_start)
	for parameter : Vector2i in _get_arguments(tokens, open, function.parameters_end):
		var words : Array = Array(tokens.slice(parameter.x, parameter.y + 1)).filter(func(token : String) -> bool: return token.is_valid_ascii_identifier())
		function.samplers.append(words[-1] if "sampler2D" in words else "")
	parsed.functions.append(function)
	if(not name in ["vertex", "fragment"]): parsed.names[name] = true
	return function.body_end


static func _find_problem(parsed : ParsedShader) -> void:
	if(parsed.get_function("light") != null): parsed.problem = "it has a light() function"
	for token : String in parsed.tokens: if(token in UNSUPPORTED): parsed.problem = "it uses %s" % token
	var vertex : ShaderFunction = parsed.get_function("vertex")
	if(vertex != null and "return" in parsed.tokens.slice(vertex.body_start, vertex.body_end)): parsed.problem = "its vertex() has a return"


## With the code of its #include
static func _include(code : String) -> String:
	var regex : RegEx = RegEx.create_from_string("(?m)^[ \\t]*#include[ \\t]+\"([^\"]+)\"[^\\n]*")
	for include : int in MAX_INCLUDES:
		var found : RegExMatch = regex.search(code)
		if(found == null): break
		var included : ShaderInclude = load(found.get_string(1)) as ShaderInclude
		code = code.substr(0, found.get_start()) + (included.code if included != null else "") + code.substr(found.get_end())
	return code


static func _tokenize(code : String) -> PackedStringArray:
	if(_token_regex == null): _token_regex = RegEx.create_from_string(TOKENS)
	var tokens : PackedStringArray = []
	for found : RegExMatch in _token_regex.search_all(code): tokens.append(found.get_string())
	return tokens


## Position of the next token that isn't a space, the last one if there are no more
static func _get_next(tokens : PackedStringArray, position : int) -> int:
	position += 1
	while(position < tokens.size() - 1 and tokens[position].strip_edges() == ""): position += 1
	return mini(position, tokens.size() - 1)


static func _get_previous(tokens : PackedStringArray, position : int) -> String:
	position -= 1
	while(position >= 0 and tokens[position].strip_edges() == ""): position -= 1
	return tokens[position] if position >= 0 else ""


## Position of the one that closes the bracket in position
static func _get_close(tokens : PackedStringArray, position : int) -> int:
	var depth : int = 0
	for index : int in range(position, tokens.size()):
		if(tokens[index] in ["(", "{", "["]): depth += 1
		elif(tokens[index] in [")", "}", "]"]): depth -= 1
		if(depth == 0): return index
	return tokens.size() - 1


## First and last token of every argument between two parentheses
static func _get_arguments(tokens : PackedStringArray, open : int, close : int) -> Array[Vector2i]:
	var arguments : Array[Vector2i] = []
	var start : int = open + 1
	var position : int = start
	while(position < close):
		if(tokens[position] in ["(", "{", "["]): position = _get_close(tokens, position)
		elif(tokens[position] == ","):
			arguments.append(Vector2i(start, position - 1))
			start = position + 1
		position += 1
	if("".join(tokens.slice(start, close)).strip_edges() != ""): arguments.append(Vector2i(start, close - 1))
	return arguments
