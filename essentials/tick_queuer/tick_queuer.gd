## A class to control process calls in order not to saturate the game with infinite function calls
## every frame.
##
## The subscribed functions (tickers) are called in turns, one per frame, in the order they subscribed: with N
## tickers each one is called every N frames (more with frame_yield, queue_yield or min_queue_frames), and never two
## of them in the same frame. A ticker whose object was freed is removed by itself.
class_name TickQueuer
extends Node

signal ticked

## Frames the tickers are called in, see Node._process() and Node._physics_process()
enum ProcessCallback {
	## Every drawn frame: visuals, UI
	IDLE,
	## Every physics frame: gameplay, it doesn't change with the FPS
	PHYSICS,
}

@export var autostart : bool = true
@export var process_callback : ProcessCallback = ProcessCallback.IDLE:
	set(value):
		process_callback = value
		_update_processing()
## The number of frames to await between ticks of different nodes. At 0, the next node ticks the next
## frame.
@export var frame_yield : int = 0
## The number of frames to await before restarting the tick queue. At 0, it restarts the next frame.
@export var queue_yield : int = 0
## The fewest frames a whole turn of the queue lasts: with fewer tickers than this, the queue awaits the frames left
## before restarting, so every ticker is called every min_queue_frames frames at most (as long as the tickers fit).
## At 0, the turn lasts as many frames as it needs.
@export var min_queue_frames : int = 0
## If threaded, all associated tick functions will be moved to an external thread to reduce load in
## the main process. Before using this class in threaded mode, be sure to check the Godot guide for
## secure thread usage, THERE MAY BE ERRORS RELATED TO THREADS IF USED INCORRECTLY.
##
## If unsure, leave this to false.
#@export var threaded : bool = false # TODO: Implement threads


var _associated_tickers : Array[Callable]
var _queue_index : int = 0
## Frames left to await before the next tick, see frame_yield and queue_yield
var _wait_frames : int = 0
## Frames since the turn of the queue started, see min_queue_frames
var _queue_frames : int = 0
## Awaiting the restart of the queue (queue_yield, min_queue_frames), not between two tickers (frame_yield)
var _queue_waiting : bool = true
var _started : bool = false


func _ready() -> void:
	_wait_frames = queue_yield
	_update_processing()
	if(autostart): start()


func _process(_delta: float) -> void:
	_tick()


func _physics_process(_delta: float) -> void:
	_tick()


func start() -> void:
	_started = true


func stop() -> void:
	_started = false


func is_started() -> bool:
	return _started


## Adds ticker at the end of the queue, once
func subscribe(ticker : Callable) -> void:
	if(_find(ticker) < 0):
		_associated_tickers.append(ticker)


## The ticker is no longer called. The turns of the rest keep their order
func unsubscribe(ticker : Callable) -> void:
	var index : int = _find(ticker)

	if(index < 0):
		return

	_associated_tickers.remove_at(index)

	# The ticker that was next keeps its turn
	if(index < _queue_index):
		_queue_index -= 1


func is_subscribed(ticker : Callable) -> bool:
	return _find(ticker) >= 0


func get_ticker_count() -> int:
	return _associated_tickers.size()


func _tick() -> void:
	if(!_started): return
	if(_associated_tickers.size() == 0): return

	if(_wait_frames > 0):
		_wait_frames -= 1

		# The frames between two tickers are part of the turn
		if(not _queue_waiting):
			_queue_frames += 1

		return

	_queue_waiting = false
	_queue_frames += 1

	# The tickers of freed objects are removed without spending the frame
	while(_queue_index < _associated_tickers.size() and not _associated_tickers[_queue_index].is_valid()):
		_associated_tickers.remove_at(_queue_index)

	if(_queue_index < _associated_tickers.size()):
		var ticker : Callable = _associated_tickers[_queue_index]
		_queue_index += 1
		ticker.call()
		ticked.emit()

	if(_queue_index >= _associated_tickers.size()):
		_queue_index = 0
		_wait_frames = maxi(queue_yield, min_queue_frames - _queue_frames)
		_queue_waiting = true
		_queue_frames = 0
	else:
		_wait_frames = frame_yield


## Index of ticker in the queue, -1 if it isn't. Two bound callables (Callable.bind()) of the same method are equal
## whatever their arguments, so these are compared too
func _find(ticker : Callable) -> int:
	var arguments : Array = ticker.get_bound_arguments()

	for index in _associated_tickers.size():
		var other : Callable = _associated_tickers[index]

		if(other == ticker and other.get_bound_arguments() == arguments):
			return index

	return -1


func _update_processing() -> void:
	set_process(process_callback == ProcessCallback.IDLE)
	set_physics_process(process_callback == ProcessCallback.PHYSICS)
