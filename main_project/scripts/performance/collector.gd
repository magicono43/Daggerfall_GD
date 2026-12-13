extends RefCounted
## One writer, producer and interval clock per instance. Never share a stack
## between threads or coroutines. All elapsed times are monotonic wall µs.
const MAX_NAMES := 64
const MAX_SAMPLES := 2048
const MAX_DEPTH := 24
var _groups := {}
var _prefix := ""
var _limit := 0
var _metrics := {}
var _stack := []
var _serial := 0
var _clock: Callable
var _errors := 0
var _evicted := 0

func start(producer: String, cadence: String, groups: Array, limit := MAX_SAMPLES, clock := Callable()) -> bool:
	retire()
	if not valid_label(producer) or not valid_label(cadence) or groups.is_empty() or groups.size() > 12 or limit < 1 or limit > MAX_SAMPLES:
		return false
	for group in groups:
		if not group is String or not valid_label(group):
			retire()
			return false
		_groups[group] = true
	_prefix = producer + "/" + cadence + "/"
	_limit = limit
	_clock = clock
	return true

static func valid_label(label: String) -> bool:
	return label.length() <= 48 and label.is_valid_ascii_identifier()

func enabled(group: String) -> bool:
	return _groups.has(group)

func reset() -> void:
	_metrics.clear()
	_stack.clear()
	_errors = 0
	_evicted = 0

func retire() -> void:
	reset()
	_groups.clear()
	_prefix = ""
	_clock = Callable()

func _now() -> int:
	return _clock.call() if _clock.is_valid() else Time.get_ticks_usec()

func begin(group: String, label: String) -> int:
	if not enabled(group): return 0
	if _stack.size() >= MAX_DEPTH or not valid_label(label):
		_invalid_span()
		return 0
	_serial += 1
	_stack.append({"id":_serial,"group":group,"label":label,"start":_now(),"children":0})
	return _serial

func end(token: int) -> void:
	if token == 0 or _groups.is_empty(): return
	if _stack.is_empty() or _stack.back().id != token:
		_invalid_span()
		return
	var item: Dictionary = _stack.pop_back()
	var elapsed := _now() - int(item.start)
	if elapsed < item.children:
		_invalid_span()
		return
	if not _stack.is_empty():
		var parent: Dictionary = _stack.back()
		parent.children += elapsed
	_record(item.group,item.label,"inclusive","us",elapsed)
	_record(item.group,item.label,"exclusive","us",elapsed-item.children)

func _invalid_span() -> void:
	_errors += 1
	_stack.clear()

func elapsed_us(group: String, label: String, value: int) -> void:
	if enabled(group): _record(group,label,"elapsed","us",value)

func count_work(group: String, label: String, value := 1) -> void:
	if enabled(group): _record(group,label,"work","count",value)

func gauge(group: String, label: String, value: float, unit: String) -> void:
	if enabled(group): _record(group,label,"gauge",unit,value)

func _record(group: String, label: String, kind: String, unit: String, value: float) -> void:
	if not valid_label(label) or not valid_label(unit) or not is_finite(value) or (kind != "gauge" and value < 0):
		_errors += 1
		return
	var key := _prefix + group + "/" + label + "/" + kind
	if not _metrics.has(key):
		if _metrics.size() >= MAX_NAMES:
			_errors += 1
			return
		_metrics[key] = {"unit":unit,"kind":kind,"seen":0,"values":[]}
	var row: Dictionary = _metrics[key]
	if row.unit != unit:
		_errors += 1
		return
	if row.seen < _limit:
		row.values.append(value)
	else:
		row.values[row.seen % _limit] = value
		_evicted += 1
	row.seen += 1

static func stats(values: Array, unit: String, kind: String) -> Dictionary:
	var n := values.size()
	var row := {"n":n,"unit":unit,"kind":kind}
	if n == 0: return row
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0.0
	for v: float in sorted: total += v
	if kind != "gauge": row.total = total
	row.mean = total / n
	row.median = (sorted[floori((n-1)*0.5)] + sorted[floori(n*0.5)]) * 0.5
	# Nearest rank. Short tails are descriptive only (often the maximum).
	row.p95 = sorted[ceili(n*0.95)-1]
	row.p99 = sorted[ceili(n*0.99)-1]
	row.maximum = sorted.back()
	return row

func stop() -> Dictionary:
	if not _stack.is_empty(): _invalid_span()
	var rows := {}
	for key: String in _metrics:
		var metric: Dictionary = _metrics[key]
		rows[key] = stats(metric.values,metric.unit,metric.kind)
		rows[key].seen = metric.seen
	var result := {"metrics":rows,"errors":_errors,"evicted":_evicted,"limit":_limit}
	retire()
	return result
