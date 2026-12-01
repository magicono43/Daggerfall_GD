extends "res://tests/mod_cases.gd"
## Separate fresh application process, after explicit repair of fixture input.
func run(shell: Control, fixture: Dictionary) -> Dictionary:
	var controller: RefCounted = shell.controller
	check("fresh process reaches actual menu",true,controller.menu_entered)
	shell.session_shell.synchronize_startup()
	var materials: RefCounted = controller.providers.world_materials
	check("fresh process reloads accepted preference",fixture.expected_preset,controller.settings.effective[materials.SETTING])
	check("fresh process applies preference to AV",fixture.expected_preset,materials.selected)
	var decoded: Dictionary = controller.providers.media.export_resource("@loose","model","model")
	check("fresh process revalidates selected model",true,decoded.ok)
	if decoded.ok:
		var instance: Dictionary = preload("res://scripts/loc/dungeon_geometry.gd").model(decoded,{}, {},materials)
		check("fresh process new model binds preset",true,instance.ok)
		if instance.ok:
			var mesh: MeshInstance3D = instance.node.find_children("*","MeshInstance3D",true,false)[0]
			check("fresh process material outcome independently checked",BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,mesh.get_surface_override_material(0).texture_filter)
			preload("res://scripts/loc/dungeon_geometry.gd").release(instance.node)
	var passed := checks.size() == 6
	for item in checks: passed = passed and item.expected == item.actual
	return {"ok":passed,"fixture":"world-preference-relaunch-v1","count":checks.size(),"checks":checks,"engine":Engine.get_version_info(),"display":DisplayServer.get_name()}
