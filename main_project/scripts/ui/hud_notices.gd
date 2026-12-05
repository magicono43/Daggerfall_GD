extends RefCounted
## Finite session UI work only. Monotonic real seconds; no SAVE or gameplay clock.
var scope := ""
var policy := {}
var current := {}
var queued: Array = []
var announcement := {}

func bind(session: String, configuration: Dictionary) -> void:
	if scope != session: retire(scope)
	scope = session; policy = configuration.duplicate(true)

func retire(session: String) -> void:
	if scope != session: return
	scope = ""; current.clear(); queued.clear(); announcement.clear(); policy.clear()

func advance(now: float) -> void:
	queued = queued.filter(func(n: Dictionary): return now < n.queue_until)
	if not announcement.is_empty() and now >= announcement.until: announcement.clear()
	if not current.is_empty() and now >= current.until: current.clear()
	if current.is_empty() and not queued.is_empty():
		current = queued.pop_front(); current.until = now+float(policy.duration)

func submit(session: String, descriptor: Dictionary, now: float) -> String:
	if session.is_empty() or session != scope or policy.is_empty(): return "stale"
	if not descriptor.get("key") is String or descriptor.key.is_empty() or descriptor.key.length() > 256 or not descriptor.get("context") is String or descriptor.context.length() > 512 or not descriptor.get("text") is String or descriptor.text.is_empty() or descriptor.text.length() > 2048 or descriptor.get("channel","routine") not in ["routine","announcement"]: return "invalid"
	for key in ["group","supersedes"]:
		if not descriptor.get(key,"") is String or descriptor.get(key,"").length() > 256: return "invalid"
	advance(now)
	var n := descriptor.duplicate(true)
	n.count = 1; n.created = now; n.last = now; n.until = now+float(policy.duration); n.queue_until = now+float(policy.queued_seconds)
	if n.get("channel","routine") == "announcement":
		# A group is explicit owner supersession, never inferred from text.
		var group: String = n.get("supersedes","")
		if not group.is_empty():
			queued = queued.filter(func(old: Dictionary): return old.get("group","") != group)
			if current.get("group","") == group: current.clear()
		if announcement.is_empty() or (not group.is_empty() and announcement.get("group","") == group):
			announcement = n; return "announcement"
		# Distinct announcements follow ordinary ordering, without replacing one another.
		n.channel = "routine"
	if policy.merge:
		var candidates: Array = [current] if not current.is_empty() else []
		candidates.append_array(queued)
		for old: Dictionary in candidates:
			if old.key == n.key and old.context == n.context and now-old.last <= float(policy.merge_seconds):
				old.count += 1; old.last = now
				# A burst never extends the finite display/queue lifetime.
				return "merged"
	if current.is_empty(): current = n; return "displayed"
	if queued.size() >= int(policy.capacity): queued.pop_front()
	queued.append(n); return "queued"

func text_for(n: Dictionary) -> String:
	if n.is_empty(): return ""
	return str(policy.repeat_template).replace("{text}",n.text).replace("{count}",str(n.count)) if n.count > 1 else n.text
