## A class to control process calls in order not to saturate the game with infinite function calls
## every frame.
class_name TickQueuer
extends Node

signal ticked

@export var autostart : bool = true
## The number of frames to await between ticks of different nodes. At 0, the next node ticks the next
## frame.
@export var frame_yield : int = 0
## The number of frames to await before restarting the tick queue. At 0, it restarts the next frame.
@export var queue_yield : int = 0
## If threaded, all associated tick functions will be moved to an external thread to reduce load in
## the main process. Before using this class in threaded mode, be sure to check the Godot guide for
## secure thread usage, THERE MAY BE ERRORS RELATED TO THREADS IF USED INCORRECTLY.
##
## If unsure, leave this to false.
#@export var threaded : bool = false # TODO: Implement threads


var _associated_tickers : Array[Callable]
var _queue_index : int = 0
var _frame_yielder : int = 0
var _queue_yielder : int = 0
var _started : bool = false
var _threads : Array[Thread]
var _thread_index : int = 0
var _available_thread : Thread

func _ready() -> void:
	if(autostart): start()
	if(threaded):
		for thread in 8:
			_threads[thread] = Thread.new()

		_available_thread = _threads[0]


func _process(delta: float) -> void:
	if(!_started): return
	if(_associated_tickers.size() == 0): return

	if(_queue_yielder < queue_yield and _queue_index == 0):
		_queue_yielder += 1
		_frame_yielder = frame_yield
		return

	_queue_yielder = 0

	if(_frame_yielder < frame_yield):
		_frame_yielder += 1
		return

	_frame_yielder = 0

	var ticker : Variant = _associated_tickers[_queue_index]
	var valid : bool = is_instance_valid(ticker)
	if(valid):
		ticker.call()
		ticked.emit()
		_queue_index += 1
	else:
		_associated_tickers.remove_at(_queue_index)

	if(_queue_index >= _associated_tickers.size()): _queue_index = 0


func start() -> void:
	_started = true


func subscribe(ticker : Callable) -> void:
	_associated_tickers.append(ticker)
