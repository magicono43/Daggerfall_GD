extends RefCounted
## Optional DEV-only observations. No timer in the production view. Raw times
## are milliseconds, separated from input waits, screenshots and frame caps.
var samples := {"walk_ms":[],"opens":{}}

func observe(_started: int, shell: RefCounted) -> void:
	if samples.walk_ms.size() < 1800:
		samples.walk_ms.append(shell.update_costs.automap_usec / 1000.0)

func open(h: RefCounted, label: String) -> void:
	var start := Time.get_ticks_usec()
	h.key(KEY_V,true)
	var submitted := Time.get_ticks_usec()
	for i in 12:
		await RenderingServer.frame_post_draw
		if h.shell.automap_view.active(): break
	samples.opens[label] = {"to_draw_ms":(Time.get_ticks_usec()-start)/1000.0,"input_ms":(submitted-start)/1000.0}
	h.key(KEY_V,false)
	await h.present_frames(3)

func reopen(h: RefCounted) -> void:
	# Freeze the same disclosed set across release/recreate.
	var token = h.core.gates.acquire("DEV-map-reopen",h.core.snapshot().session,["simulation"])
	for i in 3:
		h.shell.automap_view.close()
		await h.present_frames(3)
		await open(h,"warm"+str(i))
		h.check("warm map opens "+str(i),true,h.shell.automap_view.active())
		if not h.shell.automap_view.active(): break
	h.core.gates.release(token,"DEV-map-reopen")

func sample(h: RefCounted, label: String) -> void:
	var map: Control = h.shell.automap_view
	var target: SubViewport = map._viewport
	var rid := target.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var ids: Array = map._entries.keys()
	ids.sort()
	var row := {"size":str(target.size),"position":str(map.model.position),"mode":map.mode,
		"segments":ids.size(),"set":JSON.stringify(ids).sha256_text(),"groups":map._nodes.size(),
		"materials":map._materials.size(),"poll_ms":[],"passes":{}}
	samples[label] = row
	for i in 24:
		var start := Time.get_ticks_usec()
		map.poll()
		row.poll_ms.append((Time.get_ticks_usec()-start)/1000.0)
	# Compare the historical stable Cutout path. The old transparent shader
	# loses the D3D12 device on this route. Also time the shipping default.
	for mode in ([0] if map.mode == 0 else [0,map.mode]):
		# Same trajectory on both builds, independent of shipped reset values.
		map.mode = mode
		map.center = map.model.position
		map.pivot = map.center
		map.pitch = 55.0
		map.distance = 18.0
		map.yaw = 0.0
		map.slice_y = map.center.y+2.0
		map.update_camera()
		map.camera.fov = 55.0
		map.update_materials()
		for active in [false,true]:
			var data := {"cpu_ms":[],"gpu_ms":[],"command_ms":[],"scheduled":0,"draws":[]}
			row.passes[str(mode)+("-active" if active else "-idle")] = data
			for i in 40:
				await h.host.get_tree().process_frame
				var start := Time.get_ticks_usec()
				if active:
					map.command("rotate_right",false,1.0/float(map.profile.camera.rotate_dps))
					map.command("slice_up",false,0.02/float(map.profile.camera.height_mps))
					map.camera.fov = 55.0
				var elapsed := Time.get_ticks_usec()-start
				var scheduled := target.render_target_update_mode != SubViewport.UPDATE_DISABLED
				await RenderingServer.frame_post_draw
				# The server consumes UPDATE_ONCE after the draw. Some backends
				# retain that property on the node. Acknowledge only a consumed
				# one-shot, so the next sample counts fresh requests exclusively.
				if target.render_target_update_mode == SubViewport.UPDATE_ONCE:
					target.render_target_update_mode = SubViewport.UPDATE_DISABLED
				if i < 8: continue
				if active: data.command_ms.append(elapsed/1000.0)
				if scheduled:
					data.scheduled += 1
					data.draws.append(target.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
					data.cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
					data.gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			if active: h.check("orbit and slice draw all samples "+label+str(mode),32,data.scheduled)
			else: h.check("unchanged viewport stays idle "+label+str(mode),0,data.scheduled)
			h.check("timed view retains its disclosed population "+label+str(mode)+str(active),row.segments,map._entries.size())
	RenderingServer.viewport_set_measure_render_time(rid,false)
	h.write(h.sandbox.path_join("timing.json"),JSON.stringify(samples))
	map.recenter()
