extends "res://scripts/save/capture_view.gd"
## Focused publication feedback, not the Increment-3 slot browser.
var cleanup_button: Button
var recovery_button: Button
var _scope := {}

func translated(key: String, fallback: String) -> String:
	return Copy.text(_definitions,locale(),key,fallback,{},"save-publication")

func configure_presentation(definitions: RefCounted, presentation: RefCounted) -> void:
	_definitions = definitions
	_presentation = presentation
	get_child(0).get_child(0).text = translated("title","Save game")
	capture_button.text = translated("action.save","Save game")
	cleanup_button.text = translated("action.cleanup","Retry file cleanup")
	recovery_button.text = translated("action.recovery","Retry storage recovery")
	placeholder.text = translated("placeholder","No matching world preview")

func _init() -> void:
	super()
	get_child(0).get_child(0).text = "Save game"
	capture_button.pressed.disconnect(capture)
	capture_button.pressed.connect(publish)
	capture_button.text = "Save game"
	cleanup_button = Button.new()
	cleanup_button.text = "Retry file cleanup"
	cleanup_button.hide()
	cleanup_button.pressed.connect(func():
		var checked: Dictionary = coordinator.retry_cleanup()
		status.text = translated("result.cleanup_complete","Cleanup complete. Save result unchanged.") if checked.ok else Copy.outcome(checked,_definitions,locale())
		status.tooltip_text = str(checked.get("reason",""))
		cleanup_button.visible = not checked.ok)
	get_child(0).add_child(cleanup_button)
	recovery_button = Button.new()
	recovery_button.text = "Retry storage recovery"
	recovery_button.hide()
	recovery_button.pressed.connect(func():
		var checked: Dictionary = coordinator.retry_recovery()
		if not coordinator.pending(): show_outcome(checked)
		else:
			status.text = Copy.outcome(checked,_definitions,locale())
			status.tooltip_text = str(checked.get("reason","")))
	get_child(0).add_child(recovery_button)
	for button in [capture_button,cleanup_button,recovery_button]:
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.clip_text = false

func show_candidate(snapshot: Dictionary, png := PackedByteArray()) -> void:
	super.show_candidate(snapshot,png)

func bind(owner: RefCounted, value: Dictionary) -> void:
	if coordinator != null and coordinator.pending(): return
	if coordinator != null and coordinator != owner and coordinator.progress.is_connected(on_progress): coordinator.progress.disconnect(on_progress)
	super.bind(owner,value)
	_scope.clear()
	capture_button.disabled = false
	recovery_button.hide()
	details.text = ""
	preview.texture = null
	placeholder.show()
	status.text = translated("idle","Save this moment. A matching preview is unavailable.")
	if not coordinator.progress.is_connected(on_progress): coordinator.progress.connect(on_progress)

func on_progress(value: Dictionary) -> void:
	if value.get("session") != _scope.get("session") or value.get("operation") != _scope.get("operation"): return
	var text := {"capturing":"Capturing settled state…","encoding":"Preparing save… Gameplay may continue.","staging":"Writing and checking save…","committing":"Committing save…","recovery_required":"Storage recovery required. Save commitment is not yet known."}
	if text.has(value.kind): status.text = translated("phase."+value.kind,text[value.kind])
	if value.get("metadata") is Dictionary: show_candidate({"metadata":value.metadata})

func publish() -> void:
	if coordinator == null or capture_button.disabled: return
	capture_button.disabled = true
	_attempt += 1
	_scope = request.duplicate(true)
	_scope.operation = str(request.operation).left(96)+":press-"+str(_attempt)
	result = await coordinator.publish(_scope)
	if coordinator.pending():
		status.text = Copy.outcome(result,_definitions,locale())
		status.tooltip_text = str(result.get("reason",""))
		recovery_button.show()
		return
	show_outcome(result)

func show_outcome(value: Dictionary) -> void:
	recovery_button.hide()
	status.text = translated("result.committed","Save committed.") if value.get("committed",false) else translated("result.unavailable","Save unavailable:")+" "+Copy.outcome(value,_definitions,locale())
	status.tooltip_text = str(value.get("reason",value.get("kind","unknown")))
	cleanup_button.visible = not value.get("warnings",[]).is_empty()
	if cleanup_button.visible:
		status.text += " "+capture_text("result.cleanup_pending","File cleanup is pending. Retry file cleanup.")
		status.tooltip_text += " "+str(value.warnings[0])
	# A committed target is now stale; a new selection/reservation is required.
	capture_button.disabled = value.get("committed",false)
