# PROTOTYPE - NOT FOR PRODUCTION
# Question: Do template-personality neighbors plus a grid studio make one block feel like home?
# Date: 2026-12-06
#
# A neighbor: data from neighbors.json, walks to the spot its schedule names for
# the current time of day, idles around it, and goes indoors when "home".
class_name Neighbor
extends Chibi

var data: Dictionary
var points := 0
var last_chat_unix := -1.0e12
var gift_day := ""
var greet_day := ""
var talking := false
var speed := 2.2
var going_home := false
var attention: Node3D = null  # set when the player is close: stop and look at them

var _target := Vector3.ZERO
var _anchor := Vector3.ZERO
var _idle_timer := 0.0
var _tag: Label3D


func setup(d: Dictionary, move_speed: float) -> void:
	data = d
	speed = move_speed
	build(d["look"])
	_tag = Label3D.new()
	_tag.text = d["name"]
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.position = Vector3(0, 2.35, 0)
	_tag.font_size = 56
	_tag.pixel_size = 0.01
	_tag.outline_size = 10
	_tag.modulate = Color(1, 1, 1)
	_tag.outline_modulate = Color(0.15, 0.1, 0.2)
	_tag.no_depth_test = true
	add_child(_tag)


func hearts(points_per_heart: int, max_hearts: int) -> int:
	return mini(points / points_per_heart, max_hearts)


func go_to(spot: Vector3, home: bool) -> void:
	_anchor = spot
	_target = spot
	going_home = home
	if not home and not visible:
		visible = true


func _process(delta: float) -> void:
	super._process(delta)
	if talking:
		moving = false
		return
	if attention != null and not going_home and global_position.distance_to(_anchor) < 2.5:
		moving = false
		face_towards(attention.global_position)
		return
	var to := _target - global_position
	to.y = 0
	if to.length() > 0.15:
		moving = true
		var step := to.normalized() * speed * delta
		if step.length() > to.length():
			step = to
		global_position += step
		face_towards(global_position + step)
	else:
		moving = false
		if going_home:
			visible = false
			return
		_idle_timer -= delta
		if _idle_timer <= 0.0:
			_idle_timer = randf_range(3.0, 7.0)
			var off := Vector3(randf_range(-1.2, 1.2), 0, randf_range(-0.8, 0.8))
			_target = _anchor + off
