extends CanvasLayer

var player: CharacterBody3D
var joystick_touch: int = -1
var look_touch: int = -1
var joystick_origin: Vector2 = Vector2.ZERO
var joystick_vector: Vector2 = Vector2.ZERO
var look_last: Vector2 = Vector2.ZERO
var sprint_button: Button
var jump_button: Button

func _ready() -> void:
    player = get_parent().get_node("Player") as CharacterBody3D
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)

    var hint := Label.new()
    hint.text = "LEFT: MOVE     RIGHT: LOOK"
    hint.position = Vector2(18, 16)
    hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
    root.add_child(hint)

    sprint_button = _make_button(root, "SPRINT", Vector2(-190, -150), Vector2(150, 62))
    jump_button = _make_button(root, "JUMP", Vector2(-190, -75), Vector2(150, 62))
    sprint_button.button_down.connect(func(): player.sprinting = true)
    sprint_button.button_up.connect(func(): player.sprinting = false)
    jump_button.button_down.connect(func(): player.jumping = true)

func _make_button(parent: Control, caption: String, offset: Vector2, size: Vector2) -> Button:
    var b := Button.new()
    b.text = caption
    b.size = size
    b.anchor_left = 1.0
    b.anchor_right = 1.0
    b.anchor_top = 1.0
    b.anchor_bottom = 1.0
    b.position = offset
    b.add_theme_font_size_override("font_size", 20)
    parent.add_child(b)
    return b

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.48 and joystick_touch == -1:
                joystick_touch = event.index
                joystick_origin = event.position
            elif look_touch == -1:
                look_touch = event.index
                look_last = event.position
        else:
            if event.index == joystick_touch:
                joystick_touch = -1
                joystick_vector = Vector2.ZERO
                player.move_input = Vector2.ZERO
            if event.index == look_touch:
                look_touch = -1
    elif event is InputEventScreenDrag:
        if event.index == joystick_touch:
            joystick_vector = (event.position - joystick_origin) / 75.0
            joystick_vector = joystick_vector.limit_length(1.0)
            player.move_input = joystick_vector
        elif event.index == look_touch:
            player.rotate_y(-event.relative.x * player.look_sensitivity)
            var head := player.get_node("Head") as Node3D
            head.rotate_x(-event.relative.y * player.look_sensitivity)
            head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
