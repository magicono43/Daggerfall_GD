extends "res://tests/save_slot_cases.gd"
const Copy = preload("res://scripts/save/presentation.gd")

func csv_row(key: String, value: String, required := "", locale := "fr", operation := "add") -> String:
	return 'text-catalog-v1,text-token-v1,save-slots,%s,%s,%s,en,false,false,%s,false,"%s"\n' % [locale,key,operation,required,value.replace('"','""')]

func frames(shell: Control) -> void:
	await shell.get_tree().process_frame
	await shell.get_tree().process_frame

func control_texts(node: Node) -> Array:
	var result := []
	if node is Label or node is Button: result.append(node.text)
	for child in node.get_children(): result.append_array(control_texts(child))
	return result

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	var mods: RefCounted = shell.controller.mods
	var package: Dictionary = manifest("save.text.review")
	package.capabilities = ["text-catalog-v1"]
	package.content = ["slots.csv"]
	var folder: String = mods.root.path_join("Mods/save-text-review")
	write(folder.path_join("mod.json"),JSON.stringify(package))
	var csv := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	csv += csv_row("details.metadata","{slot:string:plain} / {character:string:plain}\nLieu {location:string:plain}\nRéel {real:string:plain}\nMonde {game:string:plain}","character:string:plain|game:string:plain|location:string:plain|real:string:plain|slot:string:plain")
	csv += csv_row("details.identity","Génération {generation:string:plain} / Emplacement {slot:string:plain} / Personnage {character:string:plain}","character:string:plain|generation:string:plain|slot:string:plain")
	csv += csv_row("unknown.character_name","Personnage inconnu")
	csv += csv_row("unknown.slot_name","Sauvegarde inconnue")
	csv += csv_row("unknown.known_location","Lieu inconnu")
	csv += csv_row("unknown.real_time","Heure inconnue")
	csv += csv_row("result.stale_confirmation","Sélection périmée")
	csv += csv_row("result.rename","Renommée")
	csv += csv_row("result.delete","Supprimée")
	csv += csv_row("result.invalid_label","Nom invalide")
	csv += csv_row("load.confirmation","Abandonner la progression ?")
	csv += csv_row("load.keep","Continuer à jouer")
	csv += csv_row("load.discard","{unexpected:string:plain}") # Unusable entry; base fallback must retain safe control.
	csv += csv_row("load.disclosure","Conséquences préparées")
	csv += csv_row("load.continue","Continuer le chargement")
	csv += csv_row("capture.complete","Candidat uniquement")
	write(folder.path_join("slots.csv"),csv)
	write(mods.root.path_join("Overrides/save-text.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"+csv_row("result.rename","Renommée libre","","fr","replace"))
	mods.rescan()
	mods.edit("save.text.review","toggle")
	if not initialize(shell,fixture): return terminal(fixture)
	var pause: int = core.gates.acquire("text-review",scope,["simulation"])
	var definitions: RefCounted = shell.controller.providers.definitions
	var presentation: RefCounted = shell.controller.providers.presentation
	presentation.locale = "fr"
	owners["base/character"].labels.character_name = "Unknown character"
	var saved: Dictionary = await manual("Literal {slot:string:plain} %s")
	check("text fixture commits through real SAVE",true,saved.get("committed",false))
	shell.session_shell.open_save_picker("save")
	picker = shell.session_shell.save_picker
	picker.choose(saved.identity)
	await frames(shell)
	var view: Control = shell.panel.get_child(shell.panel.get_child_count()-1)
	var visible: Array = control_texts(view)
	check("stock selected details use translated template",true,visible.any(func(value: String): return value.contains("Lieu Privateer's Hold") and value.contains("Réel ")))
	check("stock details preserve literal names and placeholder characters",true,visible.any(func(value: String): return value.contains("Literal {slot:string:plain} %s / Unknown character")))
	check("translated identity keeps exact generation",true,visible.any(func(value: String): return value.contains("Génération "+saved.identity.generation+" / Emplacement "+saved.identity.slot+" / Personnage 1")))
	picker.begin("new")
	picker.draft = " "
	await picker.submit()
	check("owner rejection uses translated feedback","Nom invalide",picker.feedback)
	check("translated rejection keeps name prompt","new",picker.prompt.get("action"))
	picker.cancel_prompt()
	picker.begin("rename")
	picker.draft = "Renamed identity"
	await picker.submit()
	check("loose text reaches actual rename feedback","Renommée libre",picker.feedback)
	check("rename feedback preserves diagnostic",true,picker.feedback_diagnostic.contains("renamed"))
	check("translated feedback cannot change saved identity",saved.identity,catalog.selected(saved.identity).reference.identity)
	picker.begin("delete")
	core.saves.manage(saved.identity,catalog.revision(),"rename","Changed externally")
	await picker.submit()
	check("stale confirmation uses resolved feedback","Sélection périmée",picker.feedback)
	check("translated stale confirmation preserves target",true,catalog.selected(saved.identity).ok)
	picker.choose(saved.identity)
	await frames(shell)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check("translated picker capture",OK,shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("save-text-picker.png")))
	picker.back()
	var context := {"character":"1","slot":"2","generation":"3"}
	check("independent English fallback before publication",true,Copy.details({},context).contains("Unknown character") and Copy.details({},context).contains("Character 1 · Slot 2 · Generation 3"))
	check("unknown display fields resolve without English sentinel matching",true,Copy.details({"character_name":"Unknown character","slot_name":"Known","known_location":"Place"},context,definitions,"fr",["character_name"]).contains("Personnage inconnu"))
	check("missing entry uses independent caller fallback","Fallback",Copy.text(definitions,"fr","test.absent","Fallback"))
	check("malformed entry falls back to complete base control","Discard and Continue",shell.session_shell.save_text("load.discard","Discard and Continue"))
	var publication := preload("res://scripts/save/publication_view.gd").new()
	publication.configure_presentation(definitions,presentation)
	publication.show_candidate({"metadata":catalog.selected(saved.identity).reference.metadata})
	check("publication inherits translated metadata",true,publication.details.text.contains("Réel ") and publication.details.text.contains("Lieu "))
	publication.free()
	var capture := preload("res://scripts/save/capture_view.gd").new()
	capture.configure_presentation(definitions,presentation)
	requester.target = core.saves.new_target("Candidate").target
	capture.bind(core.saves,request())
	capture.capture_button.pressed.emit()
	check("capture status uses resolved catalog","Candidat uniquement",capture.status.text)
	capture.free()
	# Real SAVE decoder and ITEM/TIME prepare; controlled remaining owner validators.
	requester.hold_preflight = true
	var selection: Dictionary = core.saves.load_selection(saved.identity,catalog.revision()).selection
	var clock: Dictionary = core.calendar.capture_snapshot()
	check("confirmation TIME capture ready",true,clock.ok)
	if not clock.ok: observations.clock_failure = clock; return terminal(fixture)
	shell.session_shell.request("load",selection)
	await frames(shell)
	visible = control_texts(shell.panel)
	check("stock native confirmation uses resolved prompt",true,visible.has("Abandonner la progression ?"))
	var cancel: Button
	for child in shell.panel.get_children():
		if child is Button and child.text == "Continuer à jouer": cancel = child
	check("translated Keep Playing control exists",true,cancel != null)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check("translated confirmation capture",OK,shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("save-text-confirmation.png")))
	if cancel != null: cancel.pressed.emit()
	check("translated Keep Playing preserves actual session",scope,core.snapshot().session)
	check("translated Keep Playing cancels load",false,core.busy())
	var source := PolicyProjection.new()
	source.value.prompt_manual = false
	core.saves.definitions = source
	requester.hold_preflight = false
	core.gates.release(pause,"text-review")
	check("disclosure policy activates in a new session",true,restart_session())
	requester.hold_preflight = true
	pause = core.gates.acquire("text-review",scope,["simulation"])
	clock = core.calendar.capture_snapshot()
	check("disclosure TIME capture ready",true,clock.ok)
	if not clock.ok: observations.clock_failure = clock; return terminal(fixture)
	requester.profile["mod/capture.example"].required = false
	requester.profile["mod/capture.example"].recovery = "test-only"
	requester.restore_consequence = "Owner consequence remains authoritative."
	owners["mod/capture.example"].reject = true
	var optional: Dictionary = await manual("Localized optional recovery")
	check("localized recovery uses committed optional record",true,optional.get("committed",false))
	selection = core.saves.load_selection(optional.identity,catalog.revision()).selection
	shell.session_shell.request("load",selection)
	await frames(shell)
	visible = control_texts(shell.panel)
	check("stock disclosure uses resolved copy",true,visible.has("Conséquences préparées") and visible.has("Continuer le chargement"))
	check("localized disclosure preserves owner consequence",true,visible.has("Owner consequence remains authoritative."))
	core.cancel(core.ticket())
	requester.hold_preflight = false
	core.saves.definitions = definitions
	shell.session_shell.open_save_picker("save")
	picker = shell.session_shell.save_picker
	picker.choose(saved.identity)
	picker.begin("delete")
	await frames(shell)
	view = shell.panel.get_child(shell.panel.get_child_count()-1)
	view.buttons.confirm.pressed.emit()
	check("actual delete handler uses translated feedback","Supprimée",picker.feedback)
	check("translated delete removes exact identity",false,catalog.selected(saved.identity).ok)
	picker.back()
	core.gates.release(pause,"text-review")
	presentation.locale = "en"
	return terminal(fixture)
