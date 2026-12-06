# PROTOTYPE - NOT FOR PRODUCTION
# Question: Do template-personality neighbors plus a grid studio make one block feel like home?
# Date: 2026-12-06
#
# A cute primitive-shape person. Stand-in for the Quaternius base characters,
# whose host was not reachable from the build machine.
class_name Chibi
extends Node3D

var moving := false
var _t := 0.0
var _body: Node3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D


static func mat(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.85
	return m


func _part(mesh: Mesh, color: String, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color)
	mi.position = pos
	(parent if parent else _body).add_child(mi)
	return mi


func build(look: Dictionary) -> void:
	_body = Node3D.new()
	add_child(_body)
	var skin: String = look.get("skin", "#e0b090")
	var hair: String = look.get("hair", "#333333")
	var top: String = look.get("top", "#6699cc")
	var bottom: String = look.get("bottom", "#333344")
	# legs
	var leg := CapsuleMesh.new()
	leg.radius = 0.11
	leg.height = 0.45
	_leg_l = _part(leg, bottom, Vector3(-0.13, 0.22, 0))
	_leg_r = _part(leg, bottom, Vector3(0.13, 0.22, 0))
	# torso
	var torso := CapsuleMesh.new()
	torso.radius = 0.3
	torso.height = 0.75
	_part(torso, top, Vector3(0, 0.68, 0))
	# arms
	var arm := CapsuleMesh.new()
	arm.radius = 0.08
	arm.height = 0.45
	var al := _part(arm, top, Vector3(-0.34, 0.68, 0))
	al.rotation.z = 0.25
	var ar := _part(arm, top, Vector3(0.34, 0.68, 0))
	ar.rotation.z = -0.25
	# head
	var head := SphereMesh.new()
	head.radius = 0.4
	head.height = 0.78
	_part(head, skin, Vector3(0, 1.38, 0))
	# eyes and blush (front is -Z)
	var eye := SphereMesh.new()
	eye.radius = 0.055
	eye.height = 0.11
	_part(eye, "#1b1b22", Vector3(-0.14, 1.4, -0.36))
	_part(eye, "#1b1b22", Vector3(0.14, 1.4, -0.36))
	var blush := SphereMesh.new()
	blush.radius = 0.05
	blush.height = 0.03
	var b1 := _part(blush, "#ff9aa8", Vector3(-0.23, 1.3, -0.33))
	b1.scale = Vector3(1.3, 0.7, 1)
	var b2 := _part(blush, "#ff9aa8", Vector3(0.23, 1.3, -0.33))
	b2.scale = Vector3(1.3, 0.7, 1)
	_build_hair(look.get("hair_style", "cap"), hair)
	_build_accessory(look.get("accessory", "none"), look.get("accessory_color", "#222222"))
	var h: float = look.get("height", 1.0)
	scale = Vector3(h, h, h)


func _cap(color: String, r: float, y: float) -> MeshInstance3D:
	var cap := SphereMesh.new()
	cap.radius = r
	cap.height = r
	cap.is_hemisphere = true
	return _part(cap, color, Vector3(0, y, 0.02))


func _build_hair(style: String, color: String) -> void:
	match style:
		"bald_ring":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.33
			ring.outer_radius = 0.43
			var r := _part(ring, color, Vector3(0, 1.32, 0.03))
			r.rotation.x = 0.15
		"bun":
			_cap(color, 0.43, 1.42)
			var bun := SphereMesh.new()
			bun.radius = 0.17
			bun.height = 0.34
			_part(bun, color, Vector3(0, 1.86, 0.12))
		"flat":
			var box := BoxMesh.new()
			box.size = Vector3(0.78, 0.22, 0.78)
			_part(box, color, Vector3(0, 1.7, 0.02))
			_cap(color, 0.42, 1.4)
		"long":
			_cap(color, 0.44, 1.38)
			var back := BoxMesh.new()
			back.size = Vector3(0.8, 0.75, 0.25)
			_part(back, color, Vector3(0, 1.2, 0.28))
		"spiky":
			_cap(color, 0.42, 1.42)
			for i in 6:
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = 0.1
				cone.height = 0.3
				var a := TAU * i / 6.0
				var c := _part(cone, color, Vector3(cos(a) * 0.2, 1.84, sin(a) * 0.2 + 0.05))
				c.rotation = Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
		_:
			_cap(color, 0.43, 1.4)


func _build_accessory(kind: String, color: String) -> void:
	match kind:
		"beanie":
			_cap(color, 0.45, 1.5)
			var pom := SphereMesh.new()
			pom.radius = 0.08
			pom.height = 0.16
			_part(pom, "#ffffff", Vector3(0, 1.97, 0))
		"glasses":
			var lens := TorusMesh.new()
			lens.inner_radius = 0.06
			lens.outer_radius = 0.085
			var l1 := _part(lens, color, Vector3(-0.14, 1.4, -0.38))
			l1.rotation.x = PI / 2
			var l2 := _part(lens, color, Vector3(0.14, 1.4, -0.38))
			l2.rotation.x = PI / 2
		"sunglasses":
			var bar := BoxMesh.new()
			bar.size = Vector3(0.5, 0.12, 0.05)
			_part(bar, color, Vector3(0, 1.41, -0.38))
		"foil_hat":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.3
			cone.height = 0.5
			var m := _part(cone, color, Vector3(0, 1.98, 0))
			(m.material_override as StandardMaterial3D).metallic = 0.8
			(m.material_override as StandardMaterial3D).roughness = 0.3


func face_towards(target: Vector3) -> void:
	var d := target - global_position
	d.y = 0
	if d.length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)


func _process(delta: float) -> void:
	if _body == null:
		return
	if moving:
		_t += delta * 10.0
		_body.position.y = abs(sin(_t)) * 0.08
		_leg_l.rotation.x = sin(_t) * 0.6
		_leg_r.rotation.x = -sin(_t) * 0.6
	else:
		_t += delta * 2.0
		_body.position.y = lerpf(_body.position.y, 0.0, delta * 8.0)
		_body.scale.y = 1.0 + sin(_t) * 0.015
		_leg_l.rotation.x = 0.0
		_leg_r.rotation.x = 0.0
