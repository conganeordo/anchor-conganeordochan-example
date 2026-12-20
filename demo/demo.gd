extends Node2D
const Player = preload("res://addons/anchor/playback/anchor_player.gd")
const FILE = "res://character/Conganeordochan.anchor.json"
const Motion = ["Idle","Wave","Walk","Run","Jump","Fall","Land","Hurt"]
const HINT = ["Breath, hair follow-through and natural blinks.","Arm lift, wrist swing, and a return to rest.","Ground marks scroll at the planted-foot speed.","Faster footfalls with a short airborne phase.","Takeoff continues into Fall, then Land.","Start midair and continue to touchdown.","Planted feet absorb the impact and recover.","Brief recoil and recovery."]
const SPEEDS = [1.0,0.5,0.25]
const SPEED_LABELS = ["1×","½×","¼×"]
const STAGE_SCALE := 0.91
const ROOT_POSITION := Vector2(324,574)
const EYE_BANKS = [
	["eye white R","eye white L","iris R","iris L","lash R","lash L"],
	["eye near","eye far"]
]
const IRIS = ["irisNear","irisFar"]
@export_file("*.json") var actor_path := FILE
var player: Node2D
var title: Label
var detail: Label
var status: Label
var current := 0
var mode := 0
var choices: Array[Button] = []
var speed_btn: Button
var gaze_btn: Button
var blink_btn: Button
var fringe_btn: Button
var world_distance := 0.0
var airborne_height := 0.0
var _chain: Array[String] = []
var _blink_time := -1.0
var _blink_variant := -1
var _gaze := 0
var _gaze_ids: Array[int] = []
var _fringe_id := -1
var _fringe_visible := true
var _fringe_hidden := false
var _blink_eyes: Array[String] = []

func _ready() -> void:
	player = Player.new()
	player.position = ROOT_POSITION
	player.scale = Vector2.ONE * STAGE_SCALE
	add_child(player)
	player.set_process(false)
	if not player.load_file(actor_path):
		push_error("Cannot open Anchor actor: " + actor_path)
		label("Anchor actor could not be opened.",Vector2(570,145),19,Color("#e9a99a"))
		return
	label("ANCHOR 2D   /   CONGANEORDO-CHAN",Vector2(568,55),14,Color("#7bc7c4"))
	title = label("",Vector2(566,76),46,Color("#f3f7f7"))
	detail = label("",Vector2(569,138),15,Color("#a4b8c2"))
	var motion_grid := grid(Vector2(569,174))
	for i in Motion.size():
		var action := button(motion_grid,"%d   %s" % [i+1,Motion[i]],select.bind(i))
		action.disabled = not _has_clip(Motion[i])
		if action.disabled:
			action.tooltip_text = "This action is not present in this rig."
		choices.append(action)
	speed_btn = button(motion_grid,"Speed   1×   / S",change_speed)
	button(motion_grid,"Play / Pause",toggle_play)
	label("FACE AND LAYERS",Vector2(569,397),13,Color("#7bc7c4"))
	var face_grid := grid(Vector2(569,422))
	button(face_grid,"Neutral",set_neutral)
	gaze_btn = button(face_grid,"Glance / Focus",change_gaze)
	blink_btn = button(face_grid,"Blink",start_blink)
	fringe_btn = button(face_grid,"Hide fringe",toggle_fringe)
	status = label("",Vector2(569,521),15,Color("#b9ccce"))
	label("1–8 Switch clip    Space Play / Pause",Vector2(569,555),14,Color("#a4b8c2"))
	label("Editable rig   •   %s layers   •   %s points" % [player.view.rig.layers.size(),player.view.rig.points.size()],Vector2(569,581),14,Color("#7bc7c4"))
	_fringe_id = player.lookup(player.view.rig.layers,"fringe and crest")
	fringe_btn.disabled = _fringe_id < 0
	if _fringe_id >= 0:
		_fringe_visible = player.view.rig.layers[_fringe_id].visible
	for bank in EYE_BANKS:
		var complete := true
		for eye in bank:
			var id: int = player.lookup(player.view.rig.layers,eye)
			if id < 0 or player.view.rig.layers[id].assets.size() < 3:
				complete = false
				break
		if complete:
			_blink_eyes.assign(bank)
			break
	blink_btn.disabled = _blink_eyes.is_empty()
	if blink_btn.disabled:
		blink_btn.tooltip_text = "This rig does not include three textures for both eyes."
	for name in IRIS:
		var pin_id: int = player.lookup(player.view.rig.points,name)
		if pin_id >= 0:
			_gaze_ids.append(pin_id)
	gaze_btn.disabled = _gaze_ids.size() != IRIS.size()
	player.animation_finished.connect(_on_finished)
	for i in Motion.size():
		if _has_clip(Motion[i]):
			select(i)
			break

func _has_clip(clip_name: String) -> bool:
	return player.view.rig.clips.has(clip_name)

func label(value: String, at: Vector2, pt: int, tint: Color) -> Label:
	var item := Label.new()
	item.text = value
	item.position = at
	item.add_theme_font_size_override("font_size",pt)
	item.modulate = tint
	add_child(item)
	return item

func grid(at: Vector2) -> GridContainer:
	var item := GridContainer.new()
	item.columns = 2
	item.position = at
	item.add_theme_constant_override("h_separation",8)
	item.add_theme_constant_override("v_separation",7)
	add_child(item)
	return item

func button(parent: Control,value: String,callback: Callable) -> Button:
	var item := Button.new()
	item.text = value
	item.custom_minimum_size = Vector2(166,34)
	item.pressed.connect(callback)
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(item)
	return item

func select(index: int) -> void:
	if title == null or index < 0 or index >= Motion.size() or not _has_clip(Motion[index]):
		return
	current = index
	world_distance = 0.0
	_chain.clear()
	if index == 4 and _has_clip("Fall"):
		_chain.append("Fall")
	if (index == 4 or index == 5) and _has_clip("Land"):
		_chain.append("Land")
	title.text = Motion[index]
	detail.text = HINT[index]
	for i in choices.size():
		choices[i].modulate = Color("#7bc7c4") if i==index else Color("#d8e6ee")
	_begin_clip(Motion[index])

func _begin_clip(clip_name: String) -> void:
	_clear_gaze_targets()
	player.loop = clip_name in ["Idle","Walk","Run"]
	if not player.play_clip(clip_name):
		push_error("Clip failed: " + clip_name)
		_chain.clear()
		return
	_apply_gaze()
	_sync_stage()

func _on_finished() -> void:
	if not _chain.is_empty():
		_begin_clip(_chain.pop_front())

func change_speed() -> void:
	mode = (mode + 1) % SPEEDS.size()
	player.speed = SPEEDS[mode]
	speed_btn.text = "Speed   %s   / S" % SPEED_LABELS[mode]

func toggle_play() -> void:
	if not _has_clip(Motion[current]):
		return
	if player.playing:
		player.pause()
	elif player.view.rig.cursor >= player.view.rig.duration:
		select(current)
	else:
		player.play(false)

func set_neutral() -> void:
	_clear_gaze_targets()
	player.seek(player.view.rig.cursor)
	_gaze = 0
	gaze_btn.text = "Glance / Focus"
	_clear_blink()
	_sync_stage()

func change_gaze() -> void:
	if gaze_btn.disabled:
		return
	_gaze = 1 if _gaze != 1 else 2
	_clear_gaze_targets()
	player.seek(player.view.rig.cursor)
	_apply_gaze()
	gaze_btn.text = "Glance ✓" if _gaze==1 else "Focus ✓"
	_sync_stage()

func _clear_gaze_targets() -> void:
	for pin_id in _gaze_ids:
		player.targets.erase(pin_id)

func _apply_gaze() -> void:
	if _gaze == 0:
		return
	var offset := Vector2(1.9,-0.65) if _gaze==1 else Vector2(-0.8,0.4)
	var positions: Array[Vector2] = []
	for pin_id in _gaze_ids:
		positions.append(player.view.rig.points[pin_id].p)
	for i in IRIS.size():
		player.set_target(IRIS[i],positions[i]+offset,0.7)

func start_blink() -> void:
	if blink_btn.disabled:
		return
	_blink_time = 0.0
	_blink_variant = -1
	_set_blink_texture(1)

func _set_blink_texture(index: int) -> void:
	if index == _blink_variant:
		return
	_blink_variant = index
	for eye in _blink_eyes:
		var id: int = player.lookup(player.view.rig.layers,eye)
		player.set_texture(eye,player.view.rig.layers[id].assets[index].tex)

func _clear_blink() -> void:
	if _blink_variant >= 0:
		for eye in _blink_eyes:
			player.set_texture(eye,null)
	_blink_time = -1.0
	_blink_variant = -1

func toggle_fringe() -> void:
	_fringe_hidden = not _fringe_hidden
	fringe_btn.text = "Show fringe" if _fringe_hidden else "Hide fringe"
	_sync_stage()

func _unhandled_key_input(event: InputEvent) -> void:
	if title != null and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_8:
			select(event.keycode - KEY_1)
		elif event.keycode == KEY_S:
			change_speed()
		elif event.keycode == KEY_SPACE:
			toggle_play()

func _process(delta: float) -> void:
	advance_demo(delta)

func advance_demo(delta: float) -> void:
	if title == null or delta < 0.0:
		return
	var remaining := delta
	for i in 3:
		if remaining <= 0.0 or not player.playing:
			break
		var rig = player.view.rig
		var clip_name: String = rig.current
		var slice := remaining
		if not player.loop:
			var time_left: float = (rig.duration-rig.cursor)/(rig.fps*player.speed)
			slice = minf(slice,maxf(0.000001,time_left+0.000001))
		if clip_name in ["Walk","Run"]:
			var speed := 205.35652173913041 if clip_name=="Walk" else 297.933333333
			world_distance += speed*STAGE_SCALE*player.speed*slice
		_clear_gaze_targets()
		player.advance(slice)
		remaining -= slice
		if _gaze != 0 and player.targets.is_empty():
			_apply_gaze()
	if _blink_time >= 0.0:
		_blink_time += delta*player.speed
		if _blink_time < 0.045:
			_set_blink_texture(1)
		elif _blink_time < 0.102:
			_set_blink_texture(2)
		elif _blink_time < 0.151:
			_set_blink_texture(1)
		else:
			_clear_blink()
	_sync_stage()

func _sync_stage() -> void:
	var rig = player.view.rig
	var phase := clampf(player.normalized_phase(),0.0,1.0)
	airborne_height = 0.0
	if rig.current == "Jump":
		var t := clampf((rig.cursor-13.0)/(rig.duration-13.0),0.0,1.0)
		airborne_height = 48.0*sin(t*PI/2.0)
	elif rig.current == "Fall":
		airborne_height = 48.0*cos(phase*PI/2.0)
	player.position = ROOT_POSITION-Vector2(0.0,airborne_height*STAGE_SCALE)
	if _fringe_id >= 0:
		var visible_now := _fringe_visible and not _fringe_hidden
		if rig.layers[_fringe_id].visible != visible_now:
			rig.layers[_fringe_id].visible = visible_now
			player.view.queue_redraw()
	status.text = "Preview: %s" % rig.current
	if rig.current in ["Jump","Fall","Land"]:
		status.text += "   |   Height: %.0f px" % airborne_height
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,960,640),Color("#101e26"))
	draw_rect(Rect2(36,34,498,572),Color("#1b3039"))
	draw_rect(Rect2(36,34,498,572),Color("#35525b"),false)
	draw_line(Vector2(58,575),Vector2(510,575),Color("#42616b"),1)
	draw_circle(Vector2(61,58),4,Color("#7bc7c4"))
	if current not in [2,3]:
		return
	for i in range(14):
		var px := 60.0+i*37.0-fposmod(world_distance,37.0)
		if px >= 58 and px <= 510:
			draw_line(Vector2(px,575),Vector2(px,581),Color("#719398"),1)
