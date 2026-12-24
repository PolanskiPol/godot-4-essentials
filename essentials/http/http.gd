class_name HTTP
extends RefCounted

## Awaitable HTTP requests, like JavaScript's [code]await fetch(...)[/code].
## [br][br]
## [codeblock]
## var response : HTTPResponse = await HTTP.fetch("https://example.com/api/items")
## if(response.ok):
##     var items : Array = response.json()
## [/codeblock]
## No node is needed: every request creates its own [HTTPRequest] and frees it once answered,
## so any number of requests can be done at the same time.
## [br][br]
## In web exports, requests are done with the browser's [code]fetch()[/code] through [JavaScriptBridge]
## (see [member use_browser_fetch]).

class _Waiter extends RefCounted:
	signal done

## In web exports, do the requests with the browser's [code]fetch()[/code] instead of [HTTPRequest].
## Calling the browser directly allows choosing the [code]credentials[/code] (cookies) sent with each request,
## and the timeout aborts the browser's request too.
static var use_browser_fetch : bool = true
## Directory where [method download] saves the files outside of web exports.
static var downloads_directory : String = "user://downloads"

## Biggest body, in bytes, sent with the option [code]keepalive[/code]. The limit of the browsers is 64 KB,
## shared by all the requests on their way.
const KEEPALIVE_MAX_BODY : int = 60000

const _METHODS : Dictionary[String, int] = {
	"GET": HTTPClient.METHOD_GET,
	"HEAD": HTTPClient.METHOD_HEAD,
	"POST": HTTPClient.METHOD_POST,
	"PUT": HTTPClient.METHOD_PUT,
	"DELETE": HTTPClient.METHOD_DELETE,
	"OPTIONS": HTTPClient.METHOD_OPTIONS,
	"TRACE": HTTPClient.METHOD_TRACE,
	"CONNECT": HTTPClient.METHOD_CONNECT,
	"PATCH": HTTPClient.METHOD_PATCH,
}

# Every browser request answers through its own JavaScript callback, so simultaneous
# requests never take each other's answer.
static var _callback_count : int = 0

## Does a request to [param url] and returns its [HTTPResponse] once answered. Must be awaited.
## [br][br]
## [param options] works like the options of JavaScript's [code]fetch()[/code]:
## [br]- [code]method[/code]: [String] ("GET", "POST"...) or [enum HTTPClient.Method].
## GET by default, POST if a body is sent.
## [br]- [code]headers[/code]: [Dictionary] ({"Name": "value"}) or [PackedStringArray] (["Name: value"]).
## [br]- [code]body[/code]: [String] or [PackedByteArray] sent as is. A [Dictionary] or [Array] is sent as JSON.
## [br]- [code]json[/code]: any value, sent as JSON with [code]Content-Type: application/json[/code].
## [br]- [code]form[/code]: [Dictionary] sent URL-encoded with [code]Content-Type: application/x-www-form-urlencoded[/code],
## like an HTML form (see [method form_body]).
## [br]- [code]timeout[/code]: seconds to wait before giving up. 0 (default) waits forever.
## [br]- [code]credentials[/code]: web only, "omit", "same-origin" (default) or "include", as in JavaScript.
## [br]- [code]keepalive[/code]: web only, if true the request goes on even if the page is closed meanwhile, to save something
## when the player leaves. Browsers refuse it for big bodies: over [constant KEEPALIVE_MAX_BODY] it's sent without it.
static func fetch(url : String, options : Dictionary = {}) -> HTTPResponse:
	var headers : Dictionary[String, String] = headers_to_dictionary(options.get("headers", {}))
	var body : PackedByteArray = PackedByteArray()
	var has_body : bool = true
	if(options.has("json")):
		body = JSON.stringify(options.json).to_utf8_buffer()
		_set_default_header(headers, "Content-Type", "application/json")
	elif(options.has("form")):
		body = form_body(options.form).to_utf8_buffer()
		_set_default_header(headers, "Content-Type", "application/x-www-form-urlencoded")
	elif(options.get("body") is Dictionary or options.get("body") is Array):
		body = JSON.stringify(options.body).to_utf8_buffer()
		_set_default_header(headers, "Content-Type", "application/json")
	elif(options.get("body") is PackedByteArray):
		body = options.body
	elif(options.get("body") != null):
		body = str(options.body).to_utf8_buffer()
	else:
		has_body = false

	var method : int = _parse_method(options.get("method", HTTPClient.METHOD_POST if has_body else HTTPClient.METHOD_GET))
	var timeout : float = float(options.get("timeout", 0.0))

	if(OS.has_feature("web") and use_browser_fetch):
		return await _fetch_browser(
			url,
			method,
			headers,
			body,
			timeout,
			str(options.get("credentials", "same-origin")),
			bool(options.get("keepalive", false)) and body.size() <= KEEPALIVE_MAX_BODY
		)
	return await _fetch_native(url, method, headers, body, timeout)

## Same as [method fetch], but returns the answer parsed as JSON directly (see [method HTTPResponse.json]).
## Returns [code]null[/code] if the request fails or the answer is not JSON.
static func fetch_json(url : String, options : Dictionary = {}) -> Variant:
	var response : HTTPResponse = await fetch(url, options)
	if(!response.ok):
		push_warning("HTTP: Request to [" + url + "] failed: " + response.get_error_message())
		return null
	return response.json()

## Same as [method fetch], but returns the answer as a texture (PNG, JPG, WebP, BMP or SVG).
## Returns [code]null[/code] if the request fails or the answer is not an image.
static func fetch_texture(url : String, options : Dictionary = {}, mipmaps : bool = true) -> ImageTexture:
	if(url.strip_edges() == ""):
		return null
	var response : HTTPResponse = await fetch(url, options)
	if(!response.ok):
		return null
	return response.texture(mipmaps)

## Downloads what [param url] answers as the file [param file_name]. Must be awaited.
## [br][br]
## In web exports, the browser saves the file (it never opens in another tab). Otherwise, it's saved
## in [member downloads_directory] and opened with the default program if [param open_file] is true.
## [br][br]
## Returns "" once downloaded, or why it could not be (see [method HTTPResponse.get_error_message]).
## In web exports, the server must allow CORS: link to a file without CORS headers with [method OS.shell_open] instead.
static func download(url : String, file_name : String, options : Dictionary = {}, open_file : bool = true) -> String:
	var response : HTTPResponse = await fetch(url, options)
	if(!response.ok):
		return response.get_error_message()

	if(OS.has_feature("web")):
		var mime_type : String = response.get_header("content-type", "application/octet-stream")
		JavaScriptBridge.download_buffer(response.body, file_name.get_file(), mime_type)
		return ""

	DirAccess.make_dir_recursive_absolute(downloads_directory)
	var path : String = downloads_directory.path_join(file_name.get_file())
	var file : FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if(file == null):
		return "Can't write [" + path + "]: " + error_string(FileAccess.get_open_error())
	file.store_buffer(response.body)
	file.close()
	if(open_file):
		OS.shell_open(ProjectSettings.globalize_path(path))
	return ""

## Opens [param url] in a new tab sending [param fields] by POST, like submitting an HTML form.
## [br][br]
## Outside web exports the browser can't be asked to POST, so [param url] is opened without the fields.
static func open_post(url : String, fields : Dictionary) -> void:
	if(!OS.has_feature("web")):
		OS.shell_open(url)
		return

	JavaScriptBridge.eval("""
	(() => {
		const form = document.createElement('form');
		form.method = 'POST';
		form.action = %s;
		form.target = '_blank';
		const fields = %s;
		for (const name in fields) {
			const input = document.createElement('input');
			input.type = 'hidden';
			input.name = name;
			input.value = fields[name];
			form.appendChild(input);
		}
		document.body.appendChild(form);
		form.submit();
		form.remove();
	})();
	""" % [JSON.stringify(url), JSON.stringify(fields)])

## Encodes [param fields] as the body of an HTML form ([code]application/x-www-form-urlencoded[/code]):
## [code]{"user": "a&b", "pass": "1+1"}[/code] becomes [code]user=a%26b&pass=1%2B1[/code].
## Without encoding, a "+", "&" or "%" in a value changes on its way to the server.
static func form_body(fields : Dictionary) -> String:
	var pairs : PackedStringArray = []
	for key in fields:
		pairs.append(str(key).uri_encode() + "=" + str(fields[key]).uri_encode())
	return "&".join(pairs)

## Converts [param headers], a [Dictionary] ({"Name": "value"}) or an [Array] of "Name: value",
## into a [Dictionary] of [String]s.
static func headers_to_dictionary(headers : Variant) -> Dictionary[String, String]:
	var result : Dictionary[String, String] = {}
	if(headers is Dictionary):
		for key in headers:
			result[str(key)] = str(headers[key])
	elif(headers is Array or headers is PackedStringArray):
		for header in headers:
			var separator : int = str(header).find(":")
			if(separator == -1):
				continue
			result[str(header).left(separator).strip_edges()] = str(header).substr(separator + 1).strip_edges()
	return result

static func _set_default_header(headers : Dictionary[String, String], header_name : String, value : String) -> void:
	for key in headers:
		if(key.to_lower() == header_name.to_lower()):
			return
	headers[header_name] = value

static func _parse_method(method : Variant) -> int:
	if(method is int):
		return method
	var method_name : String = str(method).to_upper()
	if(!_METHODS.has(method_name)):
		push_error("HTTP: Unknown method [" + str(method) + "], using GET.")
		return HTTPClient.METHOD_GET
	return _METHODS[method_name]

static func _get_method_name(method : int) -> String:
	var method_name : Variant = _METHODS.find_key(method)
	return method_name if method_name != null else "GET"

static func _fetch_native(
	url : String,
	method : int,
	headers : Dictionary[String, String],
	body : PackedByteArray,
	timeout : float
) -> HTTPResponse:
	var response : HTTPResponse = HTTPResponse.new()
	response.url = url

	var tree : SceneTree = Engine.get_main_loop() as SceneTree
	if(tree == null):
		response.error = "No SceneTree to do the request"
		return response

	var http_request : HTTPRequest = HTTPRequest.new()
	http_request.timeout = timeout
	# Requests keep going while the game is paused.
	http_request.process_mode = Node.PROCESS_MODE_ALWAYS
	# Deferred, as the root can't get children while it's setting up the scene (e.g. in a _ready()).
	tree.root.add_child.call_deferred(http_request)
	await http_request.ready

	var header_lines : PackedStringArray = []
	for key in headers:
		header_lines.append(key + ": " + headers[key])

	var request_error : Error = http_request.request_raw(url, header_lines, method as HTTPClient.Method, body)
	if(request_error != OK):
		http_request.queue_free()
		response.error = error_string(request_error)
		return response

	var answer : Array = await http_request.request_completed
	http_request.queue_free()

	var result : int = answer[0]
	response.status = answer[1]
	response.body = answer[3]
	for header in answer[2]:
		var separator : int = header.find(":")
		if(separator == -1):
			continue
		var header_name : String = header.left(separator).strip_edges().to_lower()
		var value : String = header.substr(separator + 1).strip_edges()
		response.headers[header_name] = (response.headers[header_name] + ", " + value) if response.headers.has(header_name) else value

	if(result != HTTPRequest.RESULT_SUCCESS):
		response.error = _get_result_name(result)
	response.ok = result == HTTPRequest.RESULT_SUCCESS and response.status >= 200 and response.status < 300
	return response

static func _get_result_name(result : int) -> String:
	for constant in ClassDB.class_get_enum_constants("HTTPRequest", "Result"):
		if(ClassDB.class_get_integer_constant("HTTPRequest", constant) == result):
			return constant.trim_prefix("RESULT_").capitalize()
	return "Request failed (" + str(result) + ")"

static func _fetch_browser(
	url : String,
	method : int,
	headers : Dictionary[String, String],
	body : PackedByteArray,
	timeout : float,
	credentials : String,
	keepalive : bool
) -> HTTPResponse:
	var response : HTTPResponse = HTTPResponse.new()
	response.url = url
	var waiter : _Waiter = _Waiter.new()

	var js_callback : JavaScriptObject = JavaScriptBridge.create_callback(func(args : Array) -> void:
		var data : Variant = JSON.parse_string(str(args[0]))
		if(data is Dictionary):
			response.ok = data.ok
			response.status = int(data.status)
			response.status_text = data.status_text
			response.url = data.url
			response.error = data.error
			for key in data.headers:
				response.headers[str(key).to_lower()] = str(data.headers[key])
			if(data.body != ""):
				response.body = Marshalls.base64_to_raw(data.body)
		else:
			response.error = "Invalid answer from the browser"
		waiter.done.emit()
	)

	_callback_count += 1
	var callback_name : String = "godotHTTPCallback_%d" % _callback_count
	JavaScriptBridge.get_interface("window").set(callback_name, js_callback)

	var config : Dictionary = {
		"url": url,
		"method": _get_method_name(method),
		"headers": headers,
		# Bodies travel as base64, so binary data survives the trip to JavaScript.
		"body": Marshalls.raw_to_base64(body) if !body.is_empty() else null,
		"credentials": credentials,
		"timeout": timeout,
		"keepalive": keepalive,
	}

	JavaScriptBridge.eval("""
	(() => {
		const callbackName = %s;
		const config = %s;
		const answer = (response) => {
			const callback = window[callbackName];
			delete window[callbackName];
			callback(JSON.stringify(response));
		};
		const toBase64 = (buffer) => {
			const bytes = new Uint8Array(buffer);
			let binary = '';
			for (let i = 0; i < bytes.length; i += 32768) {
				binary += String.fromCharCode.apply(null, bytes.subarray(i, i + 32768));
			}
			return btoa(binary);
		};

		const init = {method: config.method, headers: config.headers, credentials: config.credentials, keepalive: config.keepalive};
		if (config.body !== null) {
			init.body = Uint8Array.from(atob(config.body), (c) => c.charCodeAt(0));
		}
		let timer = null;
		if (config.timeout > 0) {
			const controller = new AbortController();
			init.signal = controller.signal;
			timer = setTimeout(() => controller.abort(), config.timeout * 1000);
		}

		fetch(config.url, init)
		.then((r) => r.arrayBuffer().then((buffer) => {
			const headers = {};
			r.headers.forEach((value, key) => { headers[key] = value; });
			answer({ok: r.ok, status: r.status, status_text: r.statusText, url: r.url || config.url, headers: headers, body: toBase64(buffer), error: ''});
		}))
		.catch((err) => {
			const error = (err && err.name === 'AbortError') ? 'Timeout' : (String(err) || 'Request failed');
			answer({ok: false, status: 0, status_text: '', url: config.url, headers: {}, body: '', error: error});
		})
		.finally(() => { if (timer !== null) clearTimeout(timer); });
	})();
	""" % [JSON.stringify(callback_name), JSON.stringify(config)], true)

	await waiter.done
	# Keeps the callback alive until it's called.
	js_callback = null
	return response
