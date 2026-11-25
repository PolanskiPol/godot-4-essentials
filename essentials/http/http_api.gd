class_name HTTPApi
extends RefCounted

## Client of an API: every request goes to [member base_url] with the [member default_options].
## [br][br]
## [codeblock]
## var api : HTTPApi = HTTPApi.new("https://example.com/api/", {"headers": {"Authorization": "Bearer " + token}})
## var response : HTTPResponse = await api.fetch("login.php", {"form": {"user": user, "pass": password}})
## [/codeblock]

## Prefix of every endpoint. Endpoints that are a full URL ("http://..." or "https://...") ignore it.
var base_url : String = ""
## Options of every request (see [method HTTP.fetch]). The options of each request override them,
## and their headers are added to these ones.
var default_options : Dictionary = {}

func _init(api_base_url : String = "", options : Dictionary = {}) -> void:
	base_url = api_base_url
	default_options = options

## Same as [method HTTP.fetch], to [member base_url] + [param endpoint]. Must be awaited.
func fetch(endpoint : String, options : Dictionary = {}) -> HTTPResponse:
	return await HTTP.fetch(get_url(endpoint), _merge_options(options))

## Same as [method HTTP.fetch_json], to [member base_url] + [param endpoint]. Must be awaited.
func fetch_json(endpoint : String, options : Dictionary = {}) -> Variant:
	return await HTTP.fetch_json(get_url(endpoint), _merge_options(options))

## Same as [method HTTP.download], to [member base_url] + [param endpoint]. Must be awaited.
func download(endpoint : String, file_name : String, options : Dictionary = {}, open_file : bool = true) -> String:
	return await HTTP.download(get_url(endpoint), file_name, _merge_options(options), open_file)

## Returns the full URL of [param endpoint].
func get_url(endpoint : String) -> String:
	if(endpoint.begins_with("http://") or endpoint.begins_with("https://")):
		return endpoint
	return base_url + endpoint

func _merge_options(options : Dictionary) -> Dictionary:
	var merged : Dictionary = default_options.duplicate()
	merged.merge(options, true)
	var headers : Dictionary[String, String] = HTTP.headers_to_dictionary(default_options.get("headers", {}))
	headers.merge(HTTP.headers_to_dictionary(options.get("headers", {})), true)
	merged["headers"] = headers
	return merged
