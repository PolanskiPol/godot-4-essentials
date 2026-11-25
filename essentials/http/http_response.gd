class_name HTTPResponse
extends RefCounted

## Answer of [method HTTP.fetch], like the [code]Response[/code] of JavaScript's [code]fetch()[/code].
## [br][br]
## A response is always returned, even if the request could not be done: check [member ok] before
## reading the body, and [member error] or [method get_error_message] to know what went wrong.

## Whether the server answered with a status between 200 and 299.
var ok : bool = false
## HTTP status code of the answer. 0 if the request could not be done (see [member error]).
var status : int = 0
## Status message of the answer, like "Not Found". Only filled in web exports.
var status_text : String = ""
## URL of the request. In web exports, the final URL after redirects.
var url : String = ""
## Headers of the answer, with their names in lowercase. Repeated headers are joined with ", ".
## [br][br]
## In web exports, the browser only exposes the headers allowed by the server's CORS configuration.
var headers : Dictionary[String, String] = {}
## Raw body of the answer.
var body : PackedByteArray = PackedByteArray()
## Why the request could not be done (no connection, timeout...). Empty if the server answered,
## whatever its [member status].
var error : String = ""

## Returns the body as UTF-8 text.
func text() -> String:
	return body.get_string_from_utf8()

## Returns the body parsed as JSON ([Dictionary], [Array], [String], [float], [bool]),
## or [code]null[/code] if the body is empty or is not valid JSON.
## [br][br]
## As in any JSON, every number is parsed as a [float].
func json() -> Variant:
	return _parse_json(true)

## Returns the value of the header [param header_name] (case insensitive), or [param default] if it's not present.
func get_header(header_name : String, default : String = "") -> String:
	return headers.get(header_name.to_lower(), default)

## Returns the body as an [Image] (PNG, JPG, WebP, BMP or SVG), or [code]null[/code] if it is not one of them.
func image() -> Image:
	if(body.is_empty()):
		return null

	var loaded_image : Image = Image.new()
	var load_error : Error = ERR_FILE_UNRECOGNIZED
	if(body.size() > 8 and body.slice(0, 8) == PackedByteArray([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])):
		load_error = loaded_image.load_png_from_buffer(body)
	elif(body.size() > 3 and body.slice(0, 3) == PackedByteArray([0xFF, 0xD8, 0xFF])):
		load_error = loaded_image.load_jpg_from_buffer(body)
	elif(body.size() > 12 and body.slice(0, 4).get_string_from_ascii() == "RIFF" and body.slice(8, 12).get_string_from_ascii() == "WEBP"):
		load_error = loaded_image.load_webp_from_buffer(body)
	elif(body.size() > 2 and body.slice(0, 2).get_string_from_ascii() == "BM"):
		load_error = loaded_image.load_bmp_from_buffer(body)
	elif(get_header("content-type").contains("svg") or text().strip_edges().begins_with("<svg")):
		load_error = loaded_image.load_svg_from_buffer(body)

	if(load_error != OK):
		push_warning("HTTPResponse: The body of [" + url + "] is not a supported image.")
		return null
	return loaded_image

## Returns the body as an [ImageTexture], or [code]null[/code] if it is not a supported image (see [method image]).
## [br][br]
## If [param mipmaps] is true, mipmaps are generated so the texture stays smooth when shown smaller than it is.
func texture(mipmaps : bool = true) -> ImageTexture:
	var loaded_image : Image = image()
	if(loaded_image == null):
		return null
	if(mipmaps):
		loaded_image.generate_mipmaps()
	return ImageTexture.create_from_image(loaded_image)

## Returns a readable message of why the request failed, or "" if it was [member ok]:
## the [member error] if the request could not be done, the "message" or "error" field
## of a JSON answer, or the HTTP status otherwise.
func get_error_message() -> String:
	if(ok):
		return ""
	if(error != ""):
		return error

	var data : Variant = _parse_json(false)
	if(data is Dictionary):
		for key in ["message", "error"]:
			if(data.has(key) and str(data[key]) != ""):
				return str(data[key])
	return ("HTTP %d %s" % [status, status_text]).strip_edges()

func _parse_json(warn : bool) -> Variant:
	var raw_text : String = text()
	if(raw_text.strip_edges() == ""):
		return null

	var parser : JSON = JSON.new()
	if(parser.parse(raw_text) != OK):
		if(warn):
			push_warning("HTTPResponse: The body of [" + url + "] is not valid JSON ("
				+ parser.get_error_message() + " at line " + str(parser.get_error_line()) + "):\n" + raw_text.left(500))
		return null
	return parser.data
