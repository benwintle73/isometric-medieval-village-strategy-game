class_name Icons
extends Node
## Photographs the game's own models once each, for buttons. Also the moving portrait.
static var me: Icons
static var mat: ShaderMaterial
var made := {}
var face: SubViewport
var doll: Puppet
var doll_u: U

func _ready() -> void:
	me = self
	Scan.ready_(); mat = Scan.make(preload("res://shaders/scan.gdshader")); mat.set_shader_parameter("lit", 1.0)
	face = _studio(256, 0.3, Vector3(0, 0.80, 0), 0.12); face.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE

func _studio(px: int, size: float, at: Vector3, tilt: float, yaw := PI / 4) -> SubViewport:
	var v := SubViewport.new(); v.size = Vector2i(px, px); v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(v)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = size; v.add_child(c)
	c.position = at + Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt)) * 20; c.look_at(at); c.near = 1; c.far = 50
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.75, 0.80, 0.92); e.ambient_light_energy = 0.42; c.environment = e
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.85, 0.9 if yaw > 0.5 else 0.6, 0); s.light_energy = 0.85; s.light_color = Color(1, 0.96, 0.88); v.add_child(s)
	return v

static func tex(k: String) -> Texture2D:
	if not me.made.has(k) and ResourceLoader.exists("res://assets/icons/%s.svg" % k): me.made[k] = load("res://assets/icons/%s.svg" % k)
	if not me.made.has(k) and ResourceLoader.exists("res://assets/icons/%s.png" % k): me.made[k] = load("res://assets/icons/%s.png" % k)
	if not me.made.has(k) and k in ["king", "igiant"]:
		var b := Body.new(); b.build("people", "man" if k == "king" else "giant"); b.arms_down(); for q in ["L", "R"]: b.rot("uarm." + q, Vector3(0, 0, 0.12 if q == "L" else -0.12))
		for w in (["crown", "beard_full", "hair_long"] if k == "king" else ["hair_long", "beard_full"]): b.wear(w)
		b.dye([Color(0.80, 0.58, 0.45), Color(0.42, 0.37, 0.32) if k == "king" else Color(0.34, 0.16, 0.08), Color(0.40, 0.10, 0.10), Color(0.3, 0.2, 0.2), Color(0.27, 0.18, 0.12), Color(0.8, 0.7, 0.4), Color.WHITE, Color.WHITE, Color.WHITE]); b.mat.set_shader_parameter("lit", 1.0); b.pose()
		var v := me._studio(256, 0.40, Vector3(b.info.hc[0], b.info.hc[1] - 0.02, b.info.hc[2]), 0.05, 0.4); v.add_child(b); me.made[k] = v.get_texture()
	if not me.made.has(k):
		var m := Models.get_(k); var b := m.get_aabb(); var flat := k.begins_with("i") or k in ["heart", "crown", "king"]
		var v := me._studio(256, maxf(b.size.y, b.size.length() * 0.80) * (1.0 if not flat else 1.02) if not flat else maxf(b.size.x, b.size.y) * 1.12, b.get_center(), 0.55 if not flat else 0.15, PI / 4 if not flat else 0.25)
		var i := MeshInstance3D.new(); i.mesh = m; v.add_child(i)
		if k in D.PRETTY:
			var fl := MeshInstance3D.new(); fl.mesh = Flora.mesh(k, 0 if k == "garden" else 5, Flora.FULL); var fm: ShaderMaterial = Flora.mat.duplicate(); fm.set_shader_parameter("lit", 1.0); fm.set_shader_parameter("snow", 0.0); fl.material_override = fm; v.add_child(fl)
		for q in m.get_surface_count():
			var o: Material = m.surface_get_material(q)
			if o == Scan.mat: i.set_surface_override_material(q, mat)
			elif o is ShaderMaterial: o = o.duplicate(); o.set_shader_parameter("lit", 1.0); o.set_shader_parameter("snow", 0.0); i.set_surface_override_material(q, o)
		me.made[k] = v.get_texture()
	return me.made[k]

## Point the portrait at somebody.
static func portrait(u: U) -> void:
	me.doll_u = u
	if me.doll == null: me.doll = Puppet.new(); me.face.add_child(me.doll)
	if me.doll.sig != Puppet.signature(u): me.doll.build(u); me.doll.body.mat.set_shader_parameter("lit", 1.0); me.doll.body.mat.set_shader_parameter("snow", 0.0)
	var c: Camera3D = me.face.get_child(0); var at := Vector3(0, 0.5, 0); c.size = 1.3; var b := me.doll.body
	if u.kind == "robot": at = Vector3(0, 0.80, 0.02); c.size = 0.42
	elif u.kind in ["folk", "zombie", "giant", "raider"] or D.CREW.has(u.kind): at = Vector3(b.info.hc[0], b.info.hc[1] - 0.012, b.info.hc[2]) ; c.size = 0.27
	elif u.kind == "cow": at = Vector3(0, 0.55, 0.3); c.size = 1.0
	elif u.kind in ["pig", "sheep"]: at = Vector3(0, 0.40, 0.25); c.size = 0.75
	elif u.kind == "horse": at = Vector3(0, 0.80, 0.42); c.size = 0.72
	elif u.kind == "dog": at = Vector3(0, 0.355, 0.17); c.size = 0.33
	elif u.kind == "cat": at = Vector3(0, 0.135, 0.075); c.size = 0.165
	c.look_at_from_position(at + Vector3(0.42, 0.10, 0.9).normalized() * 20, at)

func _process(dt: float) -> void:
	if doll and doll_u:
		var keep := [doll_u.anim, doll_u.face]
		doll_u.anim = "idle"; doll_u.face = Vector2(0.0, 1); doll.animate(doll_u, dt, 1.0); doll.rig.scale = Vector3.ONE; doll.body.mat.set_shader_parameter("dark", 0.0)
		doll_u.anim = keep[0]; doll_u.face = keep[1]
