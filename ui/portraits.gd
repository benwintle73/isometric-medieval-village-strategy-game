class_name Portraits
extends Node
## Photographs the real models for the interface, so the picture always matches the person.

var cache := {}

func get_tex(key: String, make: Callable, cam_size: float, at: Vector3, px := 128) -> Texture2D:
	if cache.has(key): return cache[key]
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 75, 0)
	l.light_energy = 0.85
	vp.add_child(l)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.9, 0.86, 0.85)
	e.ambient_light_energy = 0.5
	we.environment = e
	vp.add_child(we)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = cam_size
	c.rotation_degrees = Vector3(-24, 32, 0) if not key.begins_with("p") else Vector3(-6, 30, 0)
	c.position = at + c.basis.z * 20.0
	vp.add_child(c)
	vp.add_child(make.call())
	add_child(vp)
	cache[key] = vp.get_texture()
	return cache[key]

func person(v) -> Texture2D:
	var g: bool = v.occ == "guard"
	var ch: bool = v.age < Defs.WORK_AGE
	var rt: bool = v.age >= Defs.RETIRE_AGE
	return get_tex("p%d%s%s%s" % [v.look, g, ch, rt], func():
		var a := Actor.new()
		a.build_villager(v.look, g, ch, rt)
		a.animate(0.0, "idle", 1, 0, false)
		a.rotation.y = 0.45
		return a, 0.86 if not ch else 0.70, Vector3(0, 0.97 if not ch else 0.73, 0))

func thing(type: String) -> Texture2D:
	if type == "field":
		return get_tex("field", func():
			var r := Node3D.new()
			for i in 4:
				var s := MeshInstance3D.new()
				s.mesh = Models.soil(); s.material_override = Kit.material()
				s.position = Vector3(i % 2 - 0.5, 0, i / 2 - 0.5)
				r.add_child(s)
			for i in 3:
				var s := MeshInstance3D.new()
				s.mesh = Models.sheaf(); s.material_override = Kit.material()
				s.position = Vector3(-0.5 + i * 0.5, 0.05, 0.4 - i * 0.42)
				s.scale = Vector3.ONE * 1.4
				r.add_child(s)
			return r, 2.6, Vector3(0, 0.25, 0))
	if type.begins_with("goods_"):
		return get_tex(type, func():
			var s := MeshInstance3D.new()
			s.mesh = Models.goods(type.substr(6)); s.material_override = Kit.material()
			return s, 0.95 if type == "goods_timber" else 0.60, Vector3(0, 0.15, 0))
	var sz: float = {"cottage": 3.2, "barn": 5.6, "bakery": 3.8, "watchpost": 4.6, "brazier": 1.5, "well": 2.0, "granary": 3.0, "fishery": 2.7, "market": 2.9, "bridge": 7.0, "bell_frame": 4.2}.get(type, 3.0)
	var y: float = {"watchpost": 1.8, "bell_frame": 1.5, "cottage": 0.9, "barn": 1.2, "brazier": 0.45, "well": 0.65, "granary": 0.85, "bridge": 0.0, "fishery": 0.35}.get(type, 0.8)
	return get_tex("b_" + type, func():
		var s := MeshInstance3D.new()
		s.mesh = Models.building(type, 0); s.material_override = Kit.material()
		return s, sz, Vector3(0, y, 0))
