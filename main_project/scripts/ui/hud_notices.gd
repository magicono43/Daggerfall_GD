extends RefCounted
## Finite UI work. DFU PopupText timing, bounded/semantic UI-007 retention.
# Read-only Messages page. A sequence number addresses a live slot only.
const CAPACITY := 50
var _recent := PackedStringArray()
var sequence := 0

func message_ids(session: String) -> Array:
	if session.is_empty() or session!=scope: return []
	return range(sequence-_recent.size()+1,sequence+1)

func message(session: String, id: int) -> String:
	if session.is_empty() or session!=scope or id<=sequence-_recent.size() or id>sequence: return ""
	return _recent[(id-1)%CAPACITY]

var scope := ""
var policy := {}
var current := {}
var queued: Array = []
var announcement := {}
var timer := 0.0
var _next_delay := 1.0
var _last_time := -1.0

func bind(session: String, configuration: Dictionary) -> void:
	if scope != session: retire(scope)
	scope = session; policy = configuration.duplicate(true)

func retire(session: String) -> void:
	if scope != session: return
	_recent.clear()
	sequence = 0
	scope = ""; current.clear(); queued.clear(); announcement.clear(); policy.clear()
	timer = 0; _last_time = -1; _next_delay = 1

func advance(now: float) -> void:
	var elapsed := maxf(0,now-_last_time) if _last_time >= 0 else 0.0
	_last_time = now
	if policy.is_empty(): return
	if not announcement.is_empty() and now >= announcement.until: announcement.clear()
	# Check each deadline even while hidden. A policy rebind can leave
	# shorter-lived rows behind older ones. Avoid copying the queue per frame.
	if not queued.is_empty():
		for i in range(queued.size()-1,-1,-1):
			if now >= queued[i].queue_until: queued.remove_at(i)
	if not current.is_empty() and now >= current.queue_until:
		current.clear(); timer = 0
	if current.is_empty() and not queued.is_empty(): current = queued.pop_front()
	if current.is_empty(): timer = 0; return
	# Integrate row boundaries separately so long frames use the changing backlog.
	while elapsed > 0 and not current.is_empty():
		var speed := 1.0+float(policy.acceleration)*maxi(0,1+queued.size()-int(policy.rows))
		var remaining := maxf(0,(timer+float(policy.scroll_seconds))/speed)
		if elapsed < remaining:
			timer -= elapsed*speed; break
		elapsed -= remaining
		timer = -float(policy.scroll_seconds)+_next_delay
		_next_delay = float(policy.scroll_seconds)
		current = queued.pop_front() if not queued.is_empty() else {}
	if current.is_empty(): timer = 0

func clear_aim(now: float) -> void:
	if policy.is_empty(): return
	if current.get("aim",false): advance(now)
	if announcement.get("aim",false): announcement.clear()
	queued = queued.filter(func(n: Dictionary): return not n.get("aim",false))
	if not current.get("aim",false): return
	current = queued.pop_front() if not queued.is_empty() else {}
	# Removing a scrolling prompt completes its transition immediately.
	# Keep the remaining delay requested by messages arriving during scroll.
	if current.is_empty(): timer = 0
	elif timer < 0: timer += _next_delay
	_next_delay = float(policy.scroll_seconds)

func submit(session: String, descriptor: Dictionary, now: float) -> String:
	if session.is_empty() or session != scope or policy.is_empty(): return "stale"
	if not descriptor.get("key") is String or descriptor.key.is_empty() or descriptor.key.length() > 256 or not descriptor.get("context") is String or descriptor.context.length() > 512 or not descriptor.get("text") is String or descriptor.text.is_empty() or descriptor.text.length() > 2048 or descriptor.get("channel","routine") not in ["routine","announcement"]: return "invalid"
	for key in ["group","supersedes"]:
		if not descriptor.get(key,"") is String or descriptor.get(key,"").length() > 256: return "invalid"
	# After filtering and validation, before any transient HUD merge or replacement.
	if _recent.size()<CAPACITY: _recent.append(descriptor.text)
	else: _recent[sequence%CAPACITY] = descriptor.text
	sequence += 1
	advance(now)
	var n := descriptor.duplicate(true)
	n.count = 1; n.last = now; n.queue_until = now+float(policy.queued_seconds)
	n.until = now+float(policy.announcement_duration)
	var group: String = n.get("supersedes","")
	if not group.is_empty():
		var stale := func(old: Dictionary): return old.get("group","") == group and int(old.get("order",0)) <= int(n.get("order",0))
		queued = queued.filter(func(old: Dictionary): return not stale.call(old))
		if stale.call(current): current.clear()
		if stale.call(announcement): announcement.clear()
		elif announcement.get("group") == group: n.channel = "routine"
	if n.get("channel","routine") == "announcement":
		if announcement.is_empty() or (not group.is_empty() and announcement.get("group","") == group):
			announcement = n; return "announcement"
		n.channel = "routine"
	if policy.merge:
		var candidates: Array = [current] if not current.is_empty() else []
		candidates.append_array(queued)
		for old: Dictionary in candidates:
			if old.key == n.key and old.context == n.context and old.text == n.text and now-old.last <= float(policy.merge_seconds):
				old.count += 1; old.last = now
				return "merged"
	# DFU callers vary the initial hold. Retain the HUD profile's time scale.
	var hold := float(policy.duration)*clampf(float(n.get("hold_scale",1.0)),0.0,5.0)
	if current.is_empty():
		current = n; timer = hold; _next_delay = float(policy.scroll_seconds)
		return "displayed"
	if queued.size() >= int(policy.capacity): queued.pop_front()
	queued.append(n)
	if timer >= 0: timer = maxf(timer,hold)
	else: _next_delay = maxf(_next_delay,hold)
	return "queued"

func scroll_fraction() -> float: return clampf(-timer/float(policy.get("scroll_seconds",1)),0,1)
func rows() -> Array:
	if current.is_empty(): return []
	var values: Array = [text_for(current)]
	for i in mini(queued.size(),int(policy.rows)): values.append(text_for(queued[i]))
	return values
func text_for(n: Dictionary) -> String:
	if n.is_empty(): return ""
	return str(policy.repeat_template).replace("{text}",n.text).replace("{count}",str(n.count)) if n.count > 1 else n.text
