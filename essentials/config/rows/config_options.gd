class_name ConfigOptions
extends ConfigRow
## Row of the SCN_ConfigMenu with a drop down list with the options of a property of ConfigData. With items_source
## STATIC the items of the list are set in the scene and values has the value of each one, the others fill the list by
## themselves.
## Children: a Label with the name and the OptionButton Options

## Where the items of the list come from
enum ItemsSource {
	## The items of Options in the scene, with values
	STATIC,
	## System, and the languages with translations (Config.get_languages())
	LANGUAGES,
	## Automatic, and every screen
	SCREENS,
	## The audio output devices (AudioServer.get_output_device_list())
	AUDIO_OUTPUT_DEVICES,
	## Default (the size of the project), and the sizes of Config.RESOLUTIONS that fit in the screen
	RESOLUTIONS,
}

## Value of each item of Options, in order. Filled by itself if items_source isn't STATIC
@export var values : Array = []
@export var items_source : ItemsSource = ItemsSource.STATIC

@onready var options : OptionButton = $Options


func refresh() -> void:
	_fill_items()

	var current : Variant = Config.data.get(property)
	var index : int = -1

	# With a value that isn't one of the items, none is selected
	for i in values.size():
		if(values_equal(values[i], current)):
			index = i
			break

	options.select(index)


func set_editable(editable : bool) -> void:
	options.disabled = not editable


func _setup() -> void:
	options.item_selected.connect(_on_item_selected)


## The items of a source that isn't STATIC, again only if they changed (a screen or a device was connected...)
func _fill_items() -> void:
	var items : Array[String] = []
	var new_values : Array = []

	match items_source:
		ItemsSource.STATIC:
			return
		ItemsSource.LANGUAGES:
			items.append(tr("System"))
			new_values.append("")
			for language in Config.get_languages():
				items.append(Config.get_language_name(language))
				new_values.append(language)
		ItemsSource.SCREENS:
			items.append(tr("Automatic"))
			new_values.append(-1)
			for screen in DisplayServer.get_screen_count():
				items.append(tr("Screen") + " " + str(screen + 1))
				new_values.append(screen)
		ItemsSource.AUDIO_OUTPUT_DEVICES:
			for device in AudioServer.get_output_device_list():
				items.append(tr("System") if device == "Default" else device)
				new_values.append(device)
		ItemsSource.RESOLUTIONS:
			items.append(tr("Default"))
			new_values.append(Vector2i.ZERO)
			var screen_size : Vector2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
			var current : Vector2i = Config.data.get(property)
			for size in Config.RESOLUTIONS:
				if((size.x <= screen_size.x and size.y <= screen_size.y) or size == current):
					items.append("%d x %d" % [size.x, size.y])
					new_values.append(size)
			# A size of the config file that isn't in the list
			if(not new_values.has(current)):
				items.append("%d x %d" % [current.x, current.y])
				new_values.append(current)

	if(new_values == values and options.item_count == items.size()):
		return

	values = new_values
	options.clear()

	for item in items:
		options.add_item(item)


func _on_item_selected(index : int) -> void:
	if(index >= 0 and index < values.size()):
		Config.data.set(property, values[index])
