# PROTOTYPE - NOT FOR PRODUCTION
# Question: Do template-personality neighbors plus a grid studio make one block feel like home?
# Date: 2026-12-06
#
# The player's studio in The Larkspur: a W x D floor grid where furniture snaps
# to tiles and space is the puzzle. Rugs sit on their own layer under furniture.
class_name Apartment
extends Node3D

signal changed(message: String)

var size := Vector2i(6, 6)
var catalog: Dictionary = {}
var occupied: Dictionary = {}   # Vector2i -> placed piece Dictionary (floor layer)
var rug_cells: Dictionary = {}  # Vector2i -> placed piece Dictionary (rug layer)
var pieces: Array = []

var building := false
var selected_id := ""
var selected_rot := 0
var hover_cell := Vector2i(-1, -1)

var _ghost: Node3D
var _grid: Node3D
var _footprint: MeshInstance3D
var _ok_mat: StandardMaterial3D
var _bad_mat: StandardMaterial3D


func setup(furniture: Dictionary, studio_size: Array) -> void:
	catalog = furniture
	size = Vector2i(int(studio_size[0]), int(studio_size[1]))
	_build_room()
	_ok_mat = _flat(Color(0.3, 1.0, 0.5, 0.45))
	_bad_mat = _flat(Color(1.0, 0.3, 0.3, 0.45))
	_footprint = MeshInstance3D.new()
	_footprint.mesh = BoxMesh.new()
	_footprint.visible = false
	add_child(_footprint)
	# grid lines, shown only while decorating
	_grid = Node3D.new()
	add_child(_grid)
	var line_mat := _flat(Color(1, 1, 1, 0.35))
	for i in range(size.x + 1):
		var a := MeshInstance3D.new()
		a.mesh = BoxMesh.new()
		(a.mesh as BoxMesh).size = Vector3(0.03, 0.01, size.y)
		a.position = Vector3(i, 0.02, size.y / 2.0)
		a.material_override = line_mat
		_grid.add_child(a)
	for i in range(size.y + 1):
		var b := MeshInstance3D.new()
		b.mesh = BoxMesh.new()
		(b.mesh as BoxMesh).size = Vector3(size.x, 0.01, 0.03)
		b.position = Vector3(size.x / 2.0, 0.02, i)
		b.material_override = line_mat
		_grid.add_child(b)
	_grid.visible = false
	# a starter futon and lamp, like a real move-in day
	place("futon", Vector2i(0, 0), 0)
	place("floor_lamp", Vector2i(2, 0), 0)


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _box(sz: Vector3, pos: Vector3, color: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	mi.material_override = Chibi.mat(color)
	add_child(mi)
	return mi


func _build_room() -> void:
	var w := float(size.x)
	var d := float(size.y)
	_box(Vector3(w, 0.2, d), Vector3(w / 2, -0.1, d / 2), "#c9955c")  # wood floor
	# floor planks, one stripe per tile row so the grid reads
	for z in size.y:
		_box(Vector3(w, 0.01, 0.03), Vector3(w / 2, 0.005, z), "#a87a48")
	_box(Vector3(w + 0.2, 3.0, 0.2), Vector3(w / 2, 1.5, -0.1), "#f3d9b1")   # back wall
	_box(Vector3(0.2, 3.0, d), Vector3(-0.1, 1.5, d / 2), "#e9c9a0")         # left wall
	_box(Vector3(w + 0.2, 0.25, 0.25), Vector3(w / 2, 0.12, -0.05), "#8a5a3a")  # trim
	_box(Vector3(0.25, 0.25, d), Vector3(-0.05, 0.12, d / 2), "#8a5a3a")
	# window onto the alley: frame, glass, sill
	_box(Vector3(1.8, 1.3, 0.05), Vector3(w * 0.7, 1.75, 0.01), "#ffffff")
	_box(Vector3(1.6, 1.1, 0.06), Vector3(w * 0.7, 1.75, 0.02), "#9fd3ff")
	_box(Vector3(2.0, 0.08, 0.25), Vector3(w * 0.7, 1.08, 0.1), "#ffffff")
	# a radiator that clanks (it does not, it is a box)
	_box(Vector3(1.2, 0.6, 0.15), Vector3(w * 0.7, 0.35, 0.1), "#d0d0d8")
	# poster on the left wall
	_box(Vector3(0.05, 1.0, 0.75), Vector3(0.01, 1.7, d * 0.55), "#ff7b9c")
	# doormat outside the front edge: the way out
	_box(Vector3(1.0, 0.03, 0.6), Vector3(w / 2, 0.015, d + 0.4), "#7a4b3a")
	var light := OmniLight3D.new()
	light.position = Vector3(w / 2, 2.6, d / 2)
	light.light_color = Color(1.0, 0.85, 0.65)
	light.light_energy = 1.4
	light.omni_range = 9.0
	add_child(light)


func door_local() -> Vector3:
	return Vector3(size.x / 2.0, 0, size.y + 0.4)


func footprint(id: String, rot: int) -> Vector2i:
	var s: Array = catalog[id]["size"]
	var fp := Vector2i(int(s[0]), int(s[1]))
	return Vector2i(fp.y, fp.x) if rot % 2 == 1 else fp


func cells_for(id: String, cell: Vector2i, rot: int) -> Array:
	var fp := footprint(id, rot)
	var out: Array = []
	for x in fp.x:
		for z in fp.y:
			out.append(cell + Vector2i(x, z))
	return out


func can_place(id: String, cell: Vector2i, rot: int) -> bool:
	var layer: String = catalog[id].get("layer", "floor")
	for c in cells_for(id, cell, rot):
		if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y:
			return false
		if layer == "rug" and rug_cells.has(c):
			return false
		if layer != "rug" and occupied.has(c):
			return false
	return true


func _model(id: String) -> Node3D:
	var scene: PackedScene = load("res://assets/kaykit_furniture/%s.gltf" % catalog[id]["model"])
	var n: Node3D = scene.instantiate()
	var s: float = catalog[id].get("scale", 1.0)
	n.scale = Vector3(s, s, s)
	return n


func _center(id: String, cell: Vector2i, rot: int) -> Vector3:
	var fp := footprint(id, rot)
	return Vector3(cell.x + fp.x / 2.0, 0, cell.y + fp.y / 2.0)


func place(id: String, cell: Vector2i, rot: int) -> bool:
	if not can_place(id, cell, rot):
		return false
	var n := _model(id)
	n.position = _center(id, cell, rot)
	if catalog[id].get("layer", "floor") == "rug":
		n.position.y = 0.0
	n.rotation.y = -rot * PI / 2.0
	add_child(n)
	var piece := {"id": id, "cell": cell, "rot": rot, "node": n}
	pieces.append(piece)
	var target := rug_cells if catalog[id].get("layer", "floor") == "rug" else occupied
	for c in cells_for(id, cell, rot):
		target[c] = piece
	return true


func remove_at(cell: Vector2i) -> String:
	var piece: Dictionary = occupied.get(cell, rug_cells.get(cell, {}))
	if piece.is_empty():
		return ""
	var target := rug_cells if catalog[piece["id"]].get("layer", "floor") == "rug" else occupied
	for c in cells_for(piece["id"], piece["cell"], piece["rot"]):
		target.erase(c)
	piece["node"].queue_free()
	pieces.erase(piece)
	return piece["id"]


func blocks_walk(local: Vector3) -> bool:
	var c := Vector2i(floori(local.x), floori(local.z))
	return occupied.has(c)


func furnished_tiles() -> int:
	return occupied.size()


# --- build mode -------------------------------------------------------------

func start_build() -> void:
	building = true
	_grid.visible = true


func stop_build() -> void:
	building = false
	_grid.visible = false
	select("")


func select(id: String) -> void:
	selected_id = id
	selected_rot = 0
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if id != "":
		_ghost = _model(id)
		add_child(_ghost)
	_refresh_ghost()


func rotate_selected() -> void:
	selected_rot = (selected_rot + 1) % 4
	_refresh_ghost()


func hover(local: Vector3) -> void:
	hover_cell = Vector2i(floori(local.x), floori(local.z))
	_refresh_ghost()


func _refresh_ghost() -> void:
	if selected_id == "" or hover_cell.x < -50:
		_footprint.visible = false
		return
	var fp := footprint(selected_id, selected_rot)
	# keep the piece anchored so the hovered tile sits inside it
	var cell := hover_cell - Vector2i((fp.x - 1) / 2, (fp.y - 1) / 2)
	var ok := can_place(selected_id, cell, selected_rot)
	var center := _center(selected_id, cell, selected_rot)
	_ghost.position = center + Vector3(0, 0.05, 0)
	_ghost.rotation.y = -selected_rot * PI / 2.0
	(_footprint.mesh as BoxMesh).size = Vector3(fp.x - 0.06, 0.04, fp.y - 0.06)
	_footprint.position = Vector3(center.x, 0.03, center.z)
	_footprint.material_override = _ok_mat if ok else _bad_mat
	_footprint.visible = true


func click() -> void:
	if not building:
		return
	if selected_id == "":
		# pick up whatever is under the cursor so it can be moved
		var id := remove_at(hover_cell)
		if id != "":
			select(id)
			changed.emit("Picked up the %s. Click to put it down, R to rotate, Q to put it away." % catalog[id]["name"])
		return
	var fp := footprint(selected_id, selected_rot)
	var cell := hover_cell - Vector2i((fp.x - 1) / 2, (fp.y - 1) / 2)
	if place(selected_id, cell, selected_rot):
		var name: String = catalog[selected_id]["name"]
		select("")
		changed.emit("Placed the %s. %d of %d floor tiles used." % [name, occupied.size(), size.x * size.y])
	else:
		changed.emit("That doesn't fit there.")
