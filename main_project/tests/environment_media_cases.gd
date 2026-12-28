extends "res://tests/native_cases.gd"
## One authorized replacement through discovery, commitment and real playback.
const PACK := "coast.cinema"
const TARGET := "creation.intro.0"

func install(c: RefCounted) -> void:
	var root: String = c.mods.root.path_join("Mods/CoastCinema")
	var info := manifest(PACK)
	info.content = ["exports.json","targets.json"]
	info.capabilities = ["data.media-v1"]
	write(root+"/mod.json",JSON.stringify(info))
	put_bytes(root+"/marker.webm",FileAccess.get_file_as_bytes(NativeFixture.ROOT+"/vp8-vorbis.bytes"))
	write(root+"/exports.json",JSON.stringify(Fixture.envelope("exports","add",[Fixture.export_entry("marker","marker.webm","webm-v1","video")])))
	var replacement := Fixture.target(TARGET,PACK,"marker","video")
	replacement.value.merge({"skip":"back","ambience_gain":0.25})
	for bad in [{"skip":"none"},{"skip":"typo"},{"ambience_gain":2}]:
		check("invalid intro policy "+str(bad),false,c.providers.media.validate_record(TARGET,replacement.value.merged(bad,true)).is_empty())
	write(root+"/targets.json",JSON.stringify(Fixture.envelope("targets","add",[replacement])))
	c.mods.rescan()
	check("marker package enabled",true,c.mods.edit(PACK,"toggle").ok and c.mods.save_profile().ok)

func exercise(h: Control, audit: RefCounted) -> void:
	sandbox = audit.fixture.sandbox
	var c: RefCounted = h.controller
	install(c)
	c.select_folder(audit.fixture.classic_source)
	await audit.wait_route()
	check("marker package published",true,c.route=="main_menu" and c.mods.locked)
	if c.route!="main_menu":
		audit.observations.failure = str(c.prepared_content).left(800)
		return
	var shell: RefCounted = h.session_shell
	var video: Control = shell.video_playback
	var mix: RefCounted = shell.ambience_requests
	var listener := func(result: Dictionary): outcomes.append(result.duplicate(true))
	video.terminal.connect(listener)
	var other: int = mix.acquire("ambient-owner","",0.6)
	for test in ["preparation","preference","playing","keep","removed"]:
		var attempt := scope(test)
		var replacement: bool = test in ["preparation","preference"]
		if test=="preference": check("explicit skip preference",true,video.preferences.select_skip("any").ok)
		var gain := 1.0 if test=="keep" else 0.25
		var start: int = video.measurements.frames
		var before := outcomes.size()
		var begun: Dictionary = video.request(TARGET,attempt,current) if replacement else video.request("creation.intro.1",attempt,current,"none","cinematic",gain)
		check(test+" admission",true,begun.ok)
		if not begun.ok: break
		if replacement: check(test+" effective policy","any" if test=="preference" else "back",video._attempt.skip)
		if test=="preference": check("restore authored policy",true,video.preferences.select_skip("authored").ok)
		check(test+" applies lowest gain",minf(0.6,gain),mix.effective(""))
		if test in ["playing","removed"]:
			for frame in 300:
				if video.measurements.frames>start: break
				await h.get_tree().process_frame
			check("classic playback active before cancellation",true,video.measurements.frames>start)
		var parent := video.get_parent()
		var slot := video.get_index()
		if test=="removed":
			parent.remove_child(video)
			check("removed view already ending",false,video.cancel(attempt))
		else:
			check(test+" cancellation accepted once",true,video.cancel(attempt) and not video.cancel(attempt))
		for frame in 120:
			if outcomes.size()>before: break
			await h.get_tree().process_frame
		check(test+" one cleaned terminal",true,outcomes.size()==before+1 and outcomes.back().kind=="Cancelled" and shell.windows.top().is_empty() and video._rect.texture==null and mix.effective("")==0.6)
		if test=="removed":
			parent.add_child(video)
			parent.move_child(video,slot)
	mix.release(other,"ambient-owner")
	var clip := {"id":"vp8-vorbis","target":TARGET}
	await present_clip(h,video,clip)
	check("replacement source",PACK,outcomes.back().source.get("provider"))
	check("no leaked owner, texture or worker",true,mix.effective("")==1 and video._rect.texture==null and Native.adapter().invoke("workers").active==0)
	video.terminal.disconnect(listener)
	audit.observations.video = video.measurements.duplicate(true)
	audit.observations.codecs = Native.capabilities()
