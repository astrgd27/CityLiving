# PROTOTYPE - NOT FOR PRODUCTION
# Question: Do template-personality neighbors plus a grid studio make one block feel like home?
# Date: 2026-12-06
#
# Builds the whole slice in code: Juniper Street, five neighbors, the studio,
# the real-time clock and the UI. Deliberately one big file: it is throwaway.
extends Node3D

const CITY := "res://assets/kaykit_city/%s.gltf"
const GREETINGS := {"wave": "Wave", "nod": "Nod", "bow": "Bow", "high_five": "High-five", "fist_bump": "Fist bump", "hug": "Hug"}
const BUCKET_NAMES := {"morning": "Morning", "afternoon": "Afternoon", "evening": "Evening", "night": "Night"}

var T: Dictionary
var items: Dictionary
var furniture: Dictionary
var personalities: Dictionary
var neighbor_data: Array

var city_name := "Port Calliope"
var started := false
var clock_offset := 0
var inventory: Dictionary = {}
var store_day := ""
var bucket := ""

var player: Chibi
var neighbors: Array[Neighbor] = []
var apartment: Apartment
var inside := false
var talking_to: Neighbor = null

var camera: Camera3D
var sun: DirectionalLight3D
var env: Environment
var street_lights: Array[OmniLight3D] = []

var spots: Dictionary = {}
var homes: Dictionary = {}
var player_door := Vector3.ZERO
var store_door := Vector3.ZERO

# UI
var ui: CanvasLayer
var clock_label: Label
var hint_label: Label
var prompt_label: Label
var bag_label: Label
var toast_label: Label
var toast_time := 0.0
var talk_panel: PanelContainer
var talk_name: Label
var talk_tag: Label
var talk_hearts: Label
var heart_row: HBoxContainer
var heart_full: ImageTexture
var heart_empty: ImageTexture
var talk_text: Label
var talk_buttons: HFlowContainer
var build_panel: PanelContainer
var name_panel: PanelContainer
var name_edit: LineEdit


func _ready() -> void:
	randomize()
	T = _json("res://data/tuning.json")
	items = _json("res://data/items.json")
	furniture = _json("res://data/furniture.json")
	furniture.erase("_comment")
	personalities = _json("res://data/personalities.json")
	neighbor_data = _json("res://data/neighbors.json")
	for id in T["starting_items"]:
		inventory[id] = inventory.get(id, 0) + 1
	_setup_input()
	_build_environment()
	_build_block()
	_build_people()
	apartment = Apartment.new()
	apartment.position = Vector3(0, 0, 400)
	add_child(apartment)
	apartment.setup(furniture, T["studio_size"])
	apartment.changed.connect(_toast)
	_build_ui()
	_update_clock(true)


func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _setup_input() -> void:
	var keys := {
		"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"interact": [KEY_E, KEY_SPACE], "build": [KEY_B], "rotate": [KEY_R], "discard": [KEY_Q],
		"clock_back": [KEY_BRACKETLEFT], "clock_fwd": [KEY_BRACKETRIGHT], "cancel": [KEY_ESCAPE],
	}
	for action in keys:
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


# --- world ------------------------------------------------------------------

func _spawn(model: String, pos: Vector3, rot_deg: float = 0.0, extra_scale: float = 1.0) -> Node3D:
	var scene: PackedScene = load(CITY % model)
	var n: Node3D = scene.instantiate()
	var s: float = T["city_scale"] * extra_scale
	n.scale = Vector3(s, s, s)
	n.position = pos + Vector3(0, -0.4, 0)  # tile tops sit at y = 0
	n.rotation_degrees.y = rot_deg
	add_child(n)
	return n


func _sign(text: String, pos: Vector3, size: int = 64, color := Color(1, 0.95, 0.8)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 14
	l.modulate = color
	l.outline_modulate = Color(0.2, 0.12, 0.25)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.012
	l.position = pos
	add_child(l)
	return l


func _ground(size: Vector3, pos: Vector3, color: String) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = Chibi.mat(color)
	add_child(mi)


func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 40.0
	add_child(camera)


func _build_block() -> void:
	var tile: float = 2.0 * T["city_scale"]
	# grassy hill under everything, so the edges are not a void
	_ground(Vector3(200, 1, 200), Vector3(0, -0.95, 0), "#8fcf72")
	# Juniper Street, running east-west, with a crosswalk by the park
	for i in range(-4, 5):
		var model := "road_straight_crossing" if i == -1 else "road_straight"
		_spawn(model, Vector3(i * tile, 0, 0), 90.0)
	# north side of the street: the buildings you can live in, cheapest to fanciest
	var north := [
		["building_G", "", -32], ["building_A", "The Larkspur", -24], ["building_D", "Victorian Flats", -16],
		["building_E", "Garden Apts", -8], ["building_C", "Cannery Lofts", 0], ["building_H", "The Halcyon", 8],
		["building_B", "Corner Store", 16], ["building_F", "", 24], ["building_G", "", 32],
	]
	for b in north:
		_spawn(b[0], Vector3(b[2], 0, -tile), 0.0)
		if b[1] != "":
			_sign(b[1], Vector3(b[2], 14.5 if b[1] == "The Halcyon" else 11.5, -tile + 2), 72)
	homes = {"The Larkspur": Vector3(-24, 0, -4.6), "Victorian flats": Vector3(-16, 0, -4.6), "The Halcyon": Vector3(8, 0, -4.6)}
	player_door = Vector3(-25.2, 0, -4.4)
	store_door = Vector3(15.2, 0, -4.4)
	_sign("Your place (3B)", Vector3(player_door.x, 3.2, player_door.z), 40, Color(1, 0.85, 0.4))
	_sign("Freebies", Vector3(store_door.x, 3.2, store_door.z), 40, Color(0.6, 1, 0.75))
	# south side: low sidewalk, hedges and the pocket park, so nothing tall blocks the camera
	for x in range(-4, 5):
		_spawn("base", Vector3(x * tile, 0, tile), 0.0)
	for x in [-32, -26, -22, 8, 12, 18, 24, 30]:
		_spawn("bush", Vector3(x, 0.4, 6.5 + (x % 3)), randf() * 360.0, 1.6)
	_ground(Vector3(22, 0.2, 6.6), Vector3(-8, 0.05, tile + 0.4), "#7cc55f")
	_sign("Juniper Pocket Park", Vector3(-8, 3.5, tile + 4.5), 56, Color(0.85, 1, 0.8))
	spots = {
		"park_bench_w": Vector3(-14, 0, 6.2), "park_bench_e": Vector3(-2, 0, 6.2), "park_center": Vector3(-8, 0, 8.0),
		"larkspur_stoop": Vector3(-22.5, 0, -4.4), "victorian_stoop": Vector3(-15, 0, -4.4),
		"halcyon_door": Vector3(9.5, 0, -4.4), "store_front": Vector3(17.5, 0, -4.4), "street_corner": Vector3(27, 0, 2.5),
	}
	for p in [Vector3(-14, 0.55, 7.4), Vector3(-2, 0.55, 7.4)]:
		_spawn("bench", p, 180.0, 1.2)
	for p in [Vector3(-18, 0.55, 9.5), Vector3(-11, 0.55, 10.5), Vector3(-5, 0.55, 10.5), Vector3(2, 0.55, 9.5), Vector3(-8, 0.55, 11)]:
		_spawn("bush", p, randf() * 360.0, 1.8)
	_spawn("watertower", Vector3(-8, 0.55, 11.5), 0.0, 0.8)
	for sl in [Vector3(-28, 0, -3.9), Vector3(-12, 0, -3.9), Vector3(4, 0, -3.9), Vector3(20, 0, -3.9), Vector3(-17, 0.15, 5.2), Vector3(1, 0.15, 5.2)]:
		_spawn("streetlight", sl, 90.0 if sl.z < 0 else -90.0, 1.0)
		var l := OmniLight3D.new()
		l.position = sl + Vector3(0, 3.6, 0.9 if sl.z < 0 else -0.9)
		l.light_color = Color(1.0, 0.8, 0.5)
		l.omni_range = 9.0
		l.light_energy = 2.0
		add_child(l)
		street_lights.append(l)
	_spawn("firehydrant", Vector3(-19, 0, -4.2), 0.0)
	_spawn("dumpster", Vector3(-29, 0, -4.6), 0.0)
	_spawn("box_A", Vector3(14, 0, -4.4), 30.0)
	_spawn("trash_A", Vector3(-6, 0, -4.4), 0.0)
	_spawn("car_taxi", Vector3(-6, 0, 2.2), 90.0)
	_spawn("car_sedan", Vector3(22, 0, -2.2), -90.0)
	_spawn("car_hatchback", Vector3(-20, 0, 2.2), 90.0)


func _build_people() -> void:
	player = Chibi.new()
	add_child(player)
	player.build({"skin": "#f0c8a0", "hair": "#3b2a20", "hair_style": "cap", "top": "#ff8c42", "bottom": "#3d5a80", "accessory": "none"})
	player.position = player_door + Vector3(1.5, 0, 1.5)
	for d in neighbor_data:
		var n := Neighbor.new()
		add_child(n)
		n.setup(d, T["neighbor_speed"])
		n.position = homes.get(d["home"], Vector3.ZERO)
		neighbors.append(n)


# --- clock ------------------------------------------------------------------

func _now() -> Dictionary:
	var bias: int = Time.get_time_zone_from_system()["bias"]
	var unix: float = Time.get_unix_time_from_system() + bias * 60 + clock_offset * 3600
	var d := Time.get_datetime_dict_from_unix_time(int(unix))
	d["unix"] = unix
	d["hour_f"] = d["hour"] + d["minute"] / 60.0
	d["day_key"] = "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]
	return d


func _bucket_for(h: float) -> String:
	for b in T["time_buckets"]:
		var r: Array = T["time_buckets"][b]
		if (h >= r[0] and h < r[1]) or (h + 24 >= r[0] and h + 24 < r[1]):
			return b
	return "night"


func _update_clock(force: bool = false) -> void:
	var now := _now()
	var h: float = now["hour_f"]
	var days := ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
	var hr12 := int(now["hour"]) % 12
	clock_label.text = "%s   %s %d:%02d %s   %s%s" % [
		city_name, days[now["weekday"]], 12 if hr12 == 0 else hr12, now["minute"],
		"AM" if now["hour"] < 12 else "PM", BUCKET_NAMES[_bucket_for(h)],
		"" if clock_offset == 0 else "   (clock %+dh)" % clock_offset]
	_apply_light(h)
	var b := _bucket_for(h)
	if b != bucket or force:
		bucket = b
		for n in neighbors:
			var spot: String = n.data["schedule"][b]
			if spot == "home":
				n.go_to(homes.get(n.data["home"], Vector3.ZERO), true)
			else:
				n.go_to(spots[spot], false)


func _apply_light(h: float) -> void:
	# keyframes: hour, sun color, sun energy, sky color, ambient energy
	var keys := [
		[0.0, Color(0.45, 0.5, 0.85), 0.25, Color(0.08, 0.1, 0.22), 0.35],
		[5.5, Color(0.6, 0.55, 0.8), 0.3, Color(0.25, 0.25, 0.45), 0.4],
		[7.0, Color(1.0, 0.75, 0.55), 0.7, Color(0.98, 0.78, 0.65), 0.4],
		[10.0, Color(1.0, 0.96, 0.88), 0.95, Color(0.55, 0.78, 0.98), 0.32],
		[16.5, Color(1.0, 0.9, 0.75), 0.9, Color(0.6, 0.78, 0.98), 0.32],
		[19.0, Color(1.0, 0.6, 0.45), 0.7, Color(0.98, 0.6, 0.5), 0.5],
		[20.5, Color(0.55, 0.5, 0.85), 0.35, Color(0.2, 0.18, 0.4), 0.4],
		[24.0, Color(0.45, 0.5, 0.85), 0.25, Color(0.08, 0.1, 0.22), 0.35],
	]
	var i := 0
	while i < keys.size() - 2 and h >= keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var c: Array = keys[i + 1]
	var t: float = clampf((h - a[0]) / (c[0] - a[0]), 0.0, 1.0)
	sun.light_color = (a[1] as Color).lerp(c[1], t)
	sun.light_energy = lerpf(a[2], c[2], t)
	env.background_color = (a[3] as Color).lerp(c[3], t)
	env.ambient_light_color = env.background_color.lerp(Color.WHITE, 0.25)
	env.ambient_light_energy = lerpf(a[4], c[4], t)
	var day := h >= 6.5 and h < 19.5
	var sun_angle := -35.0 if not day else -25.0 - 40.0 * sin(clampf((h - 6.5) / 13.0, 0, 1) * PI)
	sun.rotation_degrees = Vector3(sun_angle, -35.0 + (h - 12.0) * 6.0, 0)
	for l in street_lights:
		l.visible = not day


# --- loop -------------------------------------------------------------------

var _dbg := 0.0
var _debug_hop := -1

func _process(delta: float) -> void:
	_dbg += delta
	if _dbg > 3.0:
		_dbg = 0.0
		print("fps=%d player=%s" % [Engine.get_frames_per_second(), player.position])
	if not started:
		_follow_camera(delta, true)
		return
	_update_clock()
	if toast_time > 0:
		toast_time -= delta
		toast_label.modulate.a = clampf(toast_time, 0, 1)
	if talking_to == null and not apartment.building:
		_move_player(delta)
	else:
		player.moving = false
	_follow_camera(delta)
	for n in neighbors:
		n.attention = player if (not inside and n.visible and n.position.distance_to(player.position) < float(T["talk_range"])) else null
	_update_prompt()
	if apartment.building:
		_update_build_hover()


func _move_player(delta: float) -> void:
	var dir := Vector3(Input.get_axis("left", "right"), 0, Input.get_axis("up", "down"))
	player.moving = dir.length() > 0.1
	if not player.moving:
		return
	dir = dir.normalized()
	var step := dir * float(T["player_speed"]) * delta
	if inside:
		step *= 0.45
		var next := player.position + step
		var local := next - apartment.position
		var w := apartment.size
		local.x = clampf(local.x, 0.3, w.x - 0.3)
		local.z = clampf(local.z, 0.3, w.y + 0.6)
		if not apartment.blocks_walk(local) or apartment.blocks_walk(player.position - apartment.position):
			player.position = apartment.position + local
	else:
		var next := player.position + step
		if _walkable(next):
			player.position = next
		elif _walkable(Vector3(next.x, 0, player.position.z)):
			player.position.x = next.x
		elif _walkable(Vector3(player.position.x, 0, next.z)):
			player.position.z = next.z
	player.face_towards(player.position + dir)


func _walkable(p: Vector3) -> bool:
	if p.x < -35 or p.x > 35:
		return false
	if p.z >= -4.9 and p.z <= 5.0:
		return true
	# the pocket park
	return p.x > -19.5 and p.x < 3.5 and p.z <= 11.5


func _follow_camera(delta: float, snap: bool = false) -> void:
	var target: Vector3
	var focus: Vector3
	if inside:
		focus = apartment.position + Vector3(apartment.size.x / 2.0, 0.5, apartment.size.y / 2.0)
		target = focus + Vector3(5.5, 8.5, 8.5)
	else:
		focus = player.position + Vector3(0, 1.0, 0)
		target = focus + Vector3(0, 19.0, 14.0)
	if snap or inside:
		camera.position = target
	else:
		camera.position = camera.position.lerp(target, clampf(delta * 5.0, 0, 1))
	camera.look_at(focus if inside else camera.position - Vector3(0, 19.0, 14.0), Vector3.UP)


func _nearest_neighbor() -> Neighbor:
	var best: Neighbor = null
	var best_d: float = T["talk_range"]
	for n in neighbors:
		if not n.visible:
			continue
		var d := n.position.distance_to(player.position)
		if d < best_d:
			best_d = d
			best = n
	return best


func _update_prompt() -> void:
	if talking_to != null or apartment.building:
		prompt_label.text = ""
		return
	if inside:
		var near_door := player.position.distance_to(apartment.position + apartment.door_local()) < 1.4
		prompt_label.text = "[E] Head outside" if near_door else "[B] Decorate your studio"
		return
	if player.position.distance_to(player_door) < T["door_range"]:
		prompt_label.text = "[E] Go home to your studio"
	elif player.position.distance_to(store_door) < T["door_range"]:
		prompt_label.text = "[E] Grab today's corner store freebies"
	else:
		var n := _nearest_neighbor()
		prompt_label.text = "[E] Talk to %s" % n.data["name"] if n else ""


func _unhandled_input(event: InputEvent) -> void:
	if not started:
		return
	if apartment.building:
		_build_input(event)
		return
	if talking_to != null:
		if event.is_action_pressed("cancel"):
			_end_talk()
		return
	if event.is_action_pressed("clock_back") or event.is_action_pressed("clock_fwd"):
		var lim: int = T["clock_offset_limit_hours"]
		clock_offset = clampi(clock_offset + (1 if event.is_action_pressed("clock_fwd") else -1), -lim, lim)
		_update_clock(true)
		_toast("Clock shifted %+d hours from real time (limit ±%d)." % [clock_offset, lim])
	elif event.is_action_pressed("interact"):
		_interact()
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_F2, KEY_F3, KEY_F4]:
		# DEBUG: hop to your door / the park / the corner store (for playtest capture)
		inside = false
		player.position = {KEY_F2: player_door + Vector3(0, 0, 1.0), KEY_F3: Vector3(-9, 0, 6.6), KEY_F4: store_door + Vector3(0, 0, 1.0)}[event.keycode]
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		# DEBUG: hop next to the next neighbor who is out and about
		for i in neighbors.size():
			_debug_hop = (_debug_hop + 1) % neighbors.size()
			var n := neighbors[_debug_hop]
			if n.visible and not n.going_home:
				inside = false
				player.position = n.position + Vector3(0, 0, 1.6)
				player.face_towards(n.position)
				break
	elif event.is_action_pressed("build") and inside:
		apartment.start_build()
		build_panel.visible = true
		_toast("Decorating. Pick furniture on the right, click a tile to place it. Click placed furniture to move it. [B] to finish.")


func _interact() -> void:
	if inside:
		if player.position.distance_to(apartment.position + apartment.door_local()) < 1.4:
			inside = false
			player.position = player_door + Vector3(0, 0, 1.2)
			_toast("Back out on Juniper Street.")
		return
	if player.position.distance_to(player_door) < T["door_range"]:
		inside = true
		player.position = apartment.position + apartment.door_local() + Vector3(0, 0, -0.9)
		_toast("Home sweet studio. 6 x 6 tiles. Every one counts.")
		return
	if player.position.distance_to(store_door) < T["door_range"]:
		var day: String = _now()["day_key"]
		if store_day == day:
			_toast("The clerk shakes their head: one bag of freebies a day. Come back tomorrow.")
			return
		store_day = day
		var keys := items.keys()
		var got: Array = []
		for i in int(T["store_freebies_per_day"]):
			var id: String = keys[randi() % keys.size()]
			inventory[id] = inventory.get(id, 0) + 1
			got.append(items[id]["name"])
		_refresh_bag()
		_toast("The clerk slides you a bag: %s." % ", ".join(got))
		return
	var n := _nearest_neighbor()
	if n:
		_start_talk(n)


# --- dialogue ---------------------------------------------------------------

func _pick(arr: Array) -> String:
	return arr[randi() % arr.size()]


func _tier(n: Neighbor) -> String:
	var h := n.hearts(T["points_per_heart"], T["max_hearts"])
	if h >= 4:
		return "close"
	if h >= 2:
		return "friendly"
	return "stranger"


func _say(n: Neighbor, line: String, item_id: String = "") -> void:
	var p: Dictionary = personalities[n.data["personality"]]
	var h := n.hearts(T["points_per_heart"], T["max_hearts"])
	var you: String = p["nickname"] if h >= int(T["nickname_heart_threshold"]) else p["stranger_address"]
	line = line.replace("{catch}", n.data["catchphrase"]).replace("{you}", you).replace("{city}", city_name)
	if item_id != "":
		line = line.replace("{item}", items[item_id]["name"].to_lower())
	if line.length() > 0:
		line = line[0].to_upper() + line.substr(1)
	talk_text.text = line
	_refresh_talk_header(n)


func _refresh_talk_header(n: Neighbor) -> void:
	var p: Dictionary = personalities[n.data["personality"]]
	var h := n.hearts(T["points_per_heart"], T["max_hearts"])
	talk_name.text = n.data["name"]
	talk_tag.text = "%s · %s · lives in %s" % [p["label"], n.data["subtype"], n.data["home"]] if n.data["subtype"] != "Rare" else "%s · lives in %s" % [p["label"], n.data["home"]]
	for c in heart_row.get_children():
		c.queue_free()
	for i in int(T["max_hearts"]):
		var tr := TextureRect.new()
		tr.texture = heart_full if i < h else heart_empty
		tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		heart_row.add_child(tr)
	var into: int = n.points % int(T["points_per_heart"])
	talk_hearts.text = "  %d/%d to next" % [into, T["points_per_heart"]] if h < int(T["max_hearts"]) else "  Best friends"


func _add_points(n: Neighbor, pts: int) -> void:
	var before := n.hearts(T["points_per_heart"], T["max_hearts"])
	n.points += pts
	var after := n.hearts(T["points_per_heart"], T["max_hearts"])
	if after > before:
		_toast("%s's friendship grew! %d heart%s." % [n.data["name"], after, "" if after == 1 else "s"])


func _start_talk(n: Neighbor) -> void:
	talking_to = n
	n.talking = true
	n.face_towards(player.position)
	player.face_towards(n.position)
	var p: Dictionary = personalities[n.data["personality"]]
	var tier := _tier(n)
	var line := _pick(p["hello"][tier])
	if randf() < 0.5:
		line += " " + _pick(p["time"][bucket])
	talk_panel.visible = true
	_say(n, line)
	_show_main_buttons()


func _end_talk() -> void:
	if talking_to:
		talking_to.talking = false
	talking_to = null
	talk_panel.visible = false


func _clear_buttons() -> void:
	for c in talk_buttons.get_children():
		c.queue_free()


func _button(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 40)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(cb)
	talk_buttons.add_child(b)


func _show_main_buttons() -> void:
	_clear_buttons()
	_button("Chat", _on_chat)
	_button("Greet...", _show_greet_buttons)
	_button("Give gift...", _show_gift_buttons)
	_button("Bye", _on_bye)


func _show_greet_buttons() -> void:
	_clear_buttons()
	for g in GREETINGS:
		_button(GREETINGS[g], _on_greet.bind(g))
	_button("Back", _show_main_buttons)


func _show_gift_buttons() -> void:
	_clear_buttons()
	var any := false
	for id in inventory:
		if inventory[id] > 0:
			any = true
			_button("%s x%d" % [items[id]["name"], inventory[id]], _on_gift.bind(id))
	if not any:
		talk_text.text = "(Your bag is empty. The corner store hands out freebies once a day.)"
	_button("Back", _show_main_buttons)


func _on_chat() -> void:
	var n := talking_to
	var p: Dictionary = personalities[n.data["personality"]]
	var now: float = _now()["unix"]
	if now - n.last_chat_unix < float(T["chat_cooldown_minutes"]) * 60.0:
		_say(n, _pick(p["tired"]))
		return
	n.last_chat_unix = now
	var tier := _tier(n)
	_say(n, _pick(p["chat"][tier] + p["time"][bucket]))
	_add_points(n, T["chat_points"])
	_refresh_talk_header(n)


func _on_greet(g: String) -> void:
	var n := talking_to
	var p: Dictionary = personalities[n.data["personality"]]
	var day: String = _now()["day_key"]
	if g == n.data["greeting"]:
		_say(n, _pick(p["greet_right"]))
		if n.greet_day != day:
			n.greet_day = day
			_add_points(n, T["greeting_right_points"])
			_refresh_talk_header(n)
	else:
		_say(n, _pick(p["greet_wrong"]))
	_show_main_buttons()


func _on_gift(id: String) -> void:
	var n := talking_to
	var p: Dictionary = personalities[n.data["personality"]]
	var day: String = _now()["day_key"]
	if n.gift_day == day:
		_say(n, _pick(p["gift_done"]))
		_show_main_buttons()
		return
	n.gift_day = day
	inventory[id] -= 1
	_refresh_bag()
	var kind := "gift_neutral"
	var pts: int = T["gift_neutral_points"]
	if id in n.data["loves"]:
		kind = "gift_love"
		pts = T["gift_love_points"]
	elif id in n.data["likes"]:
		kind = "gift_like"
		pts = T["gift_like_points"]
	elif id in n.data["dislikes"]:
		kind = "gift_dislike"
		pts = 0
	_say(n, _pick(p[kind]), id)
	_add_points(n, pts)
	_refresh_talk_header(n)
	_show_main_buttons()


func _on_bye() -> void:
	var n := talking_to
	_say(n, _pick(personalities[n.data["personality"]]["bye"]))
	_clear_buttons()
	await get_tree().create_timer(1.2).timeout
	if talking_to == n:
		_end_talk()


# --- build mode -------------------------------------------------------------

func _mouse_floor_local() -> Vector3:
	var mp := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	if abs(dir.y) < 0.001:
		return Vector3(-99, 0, -99)
	var t := -from.y / dir.y
	return from + dir * t - apartment.position


func _update_build_hover() -> void:
	apartment.hover(_mouse_floor_local())


func _build_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			apartment.hover(_mouse_floor_local())
			apartment.click()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			apartment.rotate_selected()
	elif event.is_action_pressed("rotate"):
		apartment.rotate_selected()
	elif event.is_action_pressed("discard"):
		apartment.select("")
	elif event.is_action_pressed("build") or event.is_action_pressed("cancel"):
		apartment.stop_build()
		build_panel.visible = false
		_toast("Looking good. %d of %d floor tiles furnished." % [apartment.furnished_tiles(), apartment.size.x * apartment.size.y])


# --- UI ---------------------------------------------------------------------

func _panel_style(alpha: float = 0.88) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.97, 0.9, alpha)
	sb.border_color = Color(0.95, 0.55, 0.45)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


func _label(text: String, size: int, color := Color(0.25, 0.18, 0.3)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _panel_style(0.8))
	top.position = Vector2(16, 12)
	ui.add_child(top)
	var tv := VBoxContainer.new()
	top.add_child(tv)
	clock_label = _label("", 22)
	tv.add_child(clock_label)
	hint_label = _label("WASD move · E interact · [ ] shift clock (±%dh)" % T["clock_offset_limit_hours"], 14, Color(0.45, 0.38, 0.5))
	tv.add_child(hint_label)

	bag_label = _label("", 16)
	var bag := PanelContainer.new()
	bag.add_theme_stylebox_override("panel", _panel_style(0.8))
	bag.anchor_left = 1.0
	bag.anchor_right = 1.0
	bag.offset_left = -330
	bag.offset_right = -16
	bag.offset_top = 12
	bag.add_child(bag_label)
	bag_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	ui.add_child(bag)
	_refresh_bag()

	prompt_label = _label("", 24, Color(1, 1, 1))
	prompt_label.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.25))
	prompt_label.add_theme_constant_override("outline_size", 8)
	prompt_label.anchor_left = 0.5
	prompt_label.anchor_right = 0.5
	prompt_label.anchor_top = 1.0
	prompt_label.anchor_bottom = 1.0
	prompt_label.offset_left = -300
	prompt_label.offset_right = 300
	prompt_label.offset_top = -60
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(prompt_label)

	toast_label = _label("", 20, Color(1, 1, 1))
	toast_label.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.3))
	toast_label.add_theme_constant_override("outline_size", 8)
	toast_label.anchor_left = 0.5
	toast_label.anchor_right = 0.5
	toast_label.offset_left = -420
	toast_label.offset_right = 420
	toast_label.offset_top = 110
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	ui.add_child(toast_label)

	talk_panel = PanelContainer.new()
	talk_panel.add_theme_stylebox_override("panel", _panel_style(0.95))
	talk_panel.anchor_left = 0.5
	talk_panel.anchor_right = 0.5
	talk_panel.anchor_top = 1.0
	talk_panel.anchor_bottom = 1.0
	talk_panel.offset_left = -440
	talk_panel.offset_right = 440
	talk_panel.offset_top = -250
	talk_panel.offset_bottom = -20
	talk_panel.visible = false
	ui.add_child(talk_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	talk_panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	talk_name = _label("", 28, Color(0.85, 0.35, 0.4))
	head.add_child(talk_name)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	heart_full = _heart_texture(true)
	heart_empty = _heart_texture(false)
	heart_row = HBoxContainer.new()
	heart_row.add_theme_constant_override("separation", 2)
	head.add_child(heart_row)
	talk_hearts = _label("", 16, Color(0.6, 0.45, 0.55))
	head.add_child(talk_hearts)
	talk_tag = _label("", 15, Color(0.5, 0.42, 0.55))
	v.add_child(talk_tag)
	talk_text = _label("", 22)
	talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	talk_text.custom_minimum_size = Vector2(800, 70)
	v.add_child(talk_text)
	talk_buttons = HFlowContainer.new()
	talk_buttons.add_theme_constant_override("h_separation", 8)
	talk_buttons.add_theme_constant_override("v_separation", 6)
	v.add_child(talk_buttons)

	build_panel = PanelContainer.new()
	build_panel.add_theme_stylebox_override("panel", _panel_style(0.92))
	build_panel.anchor_left = 1.0
	build_panel.anchor_right = 1.0
	build_panel.offset_left = -290
	build_panel.offset_right = -16
	build_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	build_panel.offset_top = 110
	build_panel.visible = false
	ui.add_child(build_panel)
	var bv := VBoxContainer.new()
	build_panel.add_child(bv)
	bv.add_child(_label("Furniture", 22, Color(0.85, 0.35, 0.4)))
	bv.add_child(_label("R / right-click rotate · Q put away · B done", 12, Color(0.5, 0.42, 0.55)))
	for id in furniture:
		var s: Array = furniture[id]["size"]
		var b := Button.new()
		b.text = "%s  (%dx%d)" % [furniture[id]["name"], s[0], s[1]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 15)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): apartment.select(id))
		bv.add_child(b)

	name_panel = PanelContainer.new()
	name_panel.add_theme_stylebox_override("panel", _panel_style(0.97))
	name_panel.anchor_left = 0.5
	name_panel.anchor_right = 0.5
	name_panel.anchor_top = 0.5
	name_panel.anchor_bottom = 0.5
	name_panel.offset_left = -300
	name_panel.offset_right = 300
	name_panel.offset_top = -120
	name_panel.offset_bottom = 120
	ui.add_child(name_panel)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 12)
	name_panel.add_child(nv)
	nv.add_child(_label("Welcome to Juniper Street!", 30, Color(0.85, 0.35, 0.4)))
	nv.add_child(_label("You just moved into a creaky studio in The Larkspur.\nWhat is this city called?", 18))
	name_edit = LineEdit.new()
	name_edit.text = city_name
	name_edit.add_theme_font_size_override("font_size", 22)
	name_edit.text_submitted.connect(func(_t): _begin())
	nv.add_child(name_edit)
	var go := Button.new()
	go.text = "Move in"
	go.add_theme_font_size_override("font_size", 22)
	go.pressed.connect(_begin)
	nv.add_child(go)
	name_edit.grab_focus.call_deferred()


func _heart_texture(filled: bool) -> ImageTexture:
	# the default font has no heart glyph, so draw one: (x^2 + y^2 - 1)^3 - x^2 y^3 <= 0
	var sz := 28
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for py in sz:
		for px in sz:
			var x := (px - sz / 2.0 + 0.5) / (sz * 0.38)
			var y := -(py - sz / 2.0 + 0.5) / (sz * 0.38) + 0.15
			var f := pow(x * x + y * y - 1.0, 3) - x * x * y * y * y
			var inner := pow(x * x * 1.35 + y * y * 1.35 - 1.0, 3) - x * x * 1.35 * pow(y * 1.16, 3)
			if f <= 0.0:
				if filled:
					img.set_pixel(px, py, Color(0.93, 0.3, 0.42))
				elif inner > 0.0:
					img.set_pixel(px, py, Color(0.85, 0.6, 0.65))
	return ImageTexture.create_from_image(img)


func _begin() -> void:
	var t := name_edit.text.strip_edges()
	city_name = t if t != "" else "Port Calliope"
	name_panel.visible = false
	started = true
	name_edit.release_focus()
	_update_clock(true)
	_toast("Welcome to %s! Say hi to the neighbors. Each one has a favorite greeting." % city_name)


func _refresh_bag() -> void:
	var parts: Array = []
	for id in inventory:
		if inventory[id] > 0:
			parts.append("%s x%d" % [items[id]["name"], inventory[id]])
	bag_label.text = "Bag: " + (", ".join(parts) if parts.size() > 0 else "empty")


func _toast(msg: String) -> void:
	toast_label.text = msg
	toast_time = 5.0
	toast_label.modulate.a = 1.0
