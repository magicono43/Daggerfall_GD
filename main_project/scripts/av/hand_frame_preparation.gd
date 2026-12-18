extends RefCounted
## A single low priority decoder per first-person layer. The worker sees
## detached bytes and frame addresses only. Rendering and mod access stay
## on the main thread, and a live sample never waits for its texture.
const Classic = preload("res://scripts/data/classic_access.gd")
const MAX_PIXELS := 2*1024*1024
var _worker: Thread
var _lock := Mutex.new()
var _pending := []
var _ready := []
var _generation := 0
var _running := false
var _remaining := MAX_PIXELS

func request(source: Dictionary, frames: Array) -> void:
	_lock.lock()
	_generation += 1
	_ready.clear()
	_pending.clear()
	if source.get("ok",false) and _remaining > 0:
		for frame: Dictionary in frames:
			_pending.append({"source":source,"frame":frame,"generation":_generation})
	_pending.reverse()
	var start := not _pending.is_empty() and not _running
	if start: _running = true
	_lock.unlock()
	if not start: return
	if _worker != null: _worker.wait_to_finish()
	_worker = Thread.new()
	if _worker.start(_decode,Thread.PRIORITY_LOW) != OK:
		_worker = null; _running = false; _pending.clear()

func _decode() -> void:
	while true:
		_lock.lock()
		if _pending.is_empty():
			_running = false
			_lock.unlock()
			return
		var item: Dictionary = _pending.pop_back()
		_lock.unlock()
		var frame: Dictionary = item.frame
		var loaded := Classic.decode_hand_frame(item.source,frame.record,frame.index)
		if not loaded.ok: continue
		var image: Image = loaded.image if loaded.has("image") else loaded.resource.image
		var pixels := image.get_width()*image.get_height()
		_lock.lock()
		if item.generation == _generation:
			if pixels <= _remaining:
				_remaining -= pixels
				_ready.append({"key":frame.key,"image":image,"provenance":loaded.provenance,"index":frame.record})
			else:
				_pending.clear()
		_lock.unlock()

func take() -> Array:
	_lock.lock()
	var batch := []
	for i in mini(2,_ready.size()): batch.append(_ready.pop_front())
	_lock.unlock()
	return batch

func busy() -> bool:
	if _worker == null: return not _ready.is_empty()
	if not _worker.is_alive():
		_worker.wait_to_finish()
		_worker = null
		return not _ready.is_empty()
	_lock.lock()
	var active := _running or not _ready.is_empty()
	_lock.unlock()
	return active

func clear() -> void:
	request({},[])
	if _worker != null:
		_worker.wait_to_finish()
		_worker = null
	_remaining = MAX_PIXELS
