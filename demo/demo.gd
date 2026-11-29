extends Node2D
## TouchKit Lite demo: twin-stick shooter in ~100 lines.
## Left stick moves, right stick aims and shoots, "Dash" dashes, the "Touch:" UI button
## cycles Auto/Always/Never.
## On desktop the mouse acts as a finger, and WASD / arrows + Space also work.

const SPEED := 280.0
const DASH_SPEED := 900.0
const FIRE_RATE := 0.12

var player := Vector2(640, 360)
var aim := Vector2.RIGHT
var dash_time := 0.0
var fire_cd := 0.0
var bullets := []   # [position, velocity, life]
var hint: Label


func _ready() -> void:
	_ensure_actions()
	TouchControls.mode = TouchControls.Mode.ALWAYS   # so the demo shows them on PC too
	TouchControls.add_layout("game", {
		"move": {"type": "stick", "action": "move", "pos": Vector2(0.14, 0.74), "radius": 100},
		"aim": {"type": "stick", "action": "aim", "pos": Vector2(0.86, 0.72), "radius": 90},
		"dash": {"type": "button", "action": "dash", "label": "Dash", "pos": Vector2(0.68, 0.86), "radius": 50},
	})
	TouchControls.show_layout("game")
	var layer := CanvasLayer.new()
	add_child(layer)
	hint = Label.new()
	hint.position = Vector2(16, 12)
	hint.add_theme_font_size_override("font_size", 20)
	layer.add_child(hint)
	# The mode switch is a normal UI button, NOT a touch control: in "Never" mode every
	# touch control is hidden, so a touch "Mode" button could never bring them back.
	# In your game, put this option in the settings menu.
	var mode_btn := Button.new()
	mode_btn.text = "Touch: Always"
	mode_btn.add_theme_font_size_override("font_size", 20)
	mode_btn.custom_minimum_size = Vector2(190, 48)
	mode_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mode_btn.offset_left = -210
	mode_btn.offset_right = -20
	mode_btn.offset_top = 14
	mode_btn.focus_mode = Control.FOCUS_NONE
	mode_btn.pressed.connect(func():
		TouchControls.set_mode((TouchControls.mode + 1) % 3)
		mode_btn.text = "Touch: " + ["Auto", "Always", "Never"][TouchControls.mode])
	layer.add_child(mode_btn)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dash") and dash_time <= 0.0:
		dash_time = 0.15


func _process(delta: float) -> void:
	var size := get_viewport_rect().size
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var aim_in := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if aim_in.length() > 0.1:
		aim = aim_in.normalized()
	elif move.length() > 0.1:
		aim = move.normalized()
	dash_time -= delta
	var speed := DASH_SPEED if dash_time > 0.0 else SPEED
	var dir := move if dash_time <= 0.0 or move.length() > 0.1 else aim
	player = (player + dir * speed * delta).clamp(Vector2(20, 20), size - Vector2(20, 20))
	fire_cd -= delta
	if aim_in.length() > 0.5 and fire_cd <= 0.0:
		fire_cd = FIRE_RATE
		bullets.append([player + aim * 26.0, aim * 700.0, 1.2])
	for b in bullets:
		b[0] += b[1] * delta
		b[2] -= delta
	bullets = bullets.filter(func(b): return b[2] > 0.0)
	hint.text = "TouchKit Lite demo   |   left: move   right: aim + shoot"
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.08, 0.13))
	for x in range(0, int(size.x), 64):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1, 1, 1, 0.04))
	for y in range(0, int(size.y), 64):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.04))
	for b in bullets:
		draw_circle(b[0], 6.0, Color(1.0, 0.8, 0.3))
	draw_circle(player, 20.0, Color(0.45, 0.85, 1.0) if dash_time <= 0.0 else Color.WHITE)
	draw_line(player, player + aim * 34.0, Color.WHITE, 4.0)


## Creates the demo's input actions at runtime so it works without touching the Input Map.
func _ensure_actions() -> void:
	var keys := {
		"move_left": [KEY_A], "move_right": [KEY_D], "move_up": [KEY_W], "move_down": [KEY_S],
		"aim_left": [KEY_LEFT], "aim_right": [KEY_RIGHT], "aim_up": [KEY_UP], "aim_down": [KEY_DOWN],
		"dash": [KEY_SPACE],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
