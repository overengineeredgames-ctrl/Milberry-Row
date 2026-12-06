extends CanvasLayer

var player: CharacterBody3D
var joystick_touch: int = -1
var look_touch: int = -1
var joystick_origin: Vector2 = Vector2.ZERO
var pickup_button: Button
var flashlight_button: Button
var map_button: Button
var run_button: Button
var inventory_label: Label
var prompt_label: Label
var story_label: Label
var map_panel: Panel
var map_label: Label
var joystick_base: Panel
var joystick_knob: Panel

func _ready() -> void:
    player = get_parent().get_node("Player") as CharacterBody3D
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    joystick_base = Panel.new()
    joystick_base.name = "MovementJoystick"
    joystick_base.anchor_top = 1.0
    joystick_base.anchor_bottom = 1.0
    joystick_base.position = Vector2(28, -190)
    joystick_base.size = Vector2(150, 150)
    joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var base_style := StyleBoxFlat.new()
    base_style.bg_color = Color(0.10, 0.16, 0.15, 0.42)
    base_style.border_color = Color(0.78, 0.86, 0.81, 0.72)
    base_style.set_border_width_all(3)
    base_style.set_corner_radius_all(75)
    joystick_base.add_theme_stylebox_override("panel", base_style)
    root.add_child(joystick_base)
    joystick_knob = Panel.new()
    joystick_knob.position = Vector2(44, 44)
    joystick_knob.size = Vector2(62, 62)
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var knob_style := StyleBoxFlat.new()
    knob_style.bg_color = Color(0.78, 0.86, 0.81, 0.82)
    knob_style.border_color = Color(0.95, 0.98, 0.95, 0.9)
    knob_style.set_border_width_all(2)
    knob_style.set_corner_radius_all(31)
    joystick_knob.add_theme_stylebox_override("panel", knob_style)
    joystick_base.add_child(joystick_knob)

    inventory_label = Label.new()
    inventory_label.position = Vector2(18, 16)
    inventory_label.add_theme_font_size_override("font_size", 16)
    inventory_label.add_theme_color_override("font_color", Color(1, 0.94, 0.75, 0.95))
    root.add_child(inventory_label)
    story_label = Label.new()
    story_label.anchor_left = 0.5
    story_label.anchor_right = 0.5
    story_label.position = Vector2(-260, 54)
    story_label.size = Vector2(520, 44)
    story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    story_label.add_theme_font_size_override("font_size", 18)
    story_label.add_theme_color_override("font_color", Color(0.95, 0.91, 0.78, 0.95))
    story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    root.add_child(story_label)
    prompt_label = Label.new()
    prompt_label.anchor_left = 0.5
    prompt_label.anchor_right = 0.5
    prompt_label.anchor_top = 1.0
    prompt_label.anchor_bottom = 1.0
    prompt_label.position = Vector2(-160, -96)
    prompt_label.size = Vector2(320, 42)
    prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt_label.add_theme_font_size_override("font_size", 20)
    prompt_label.add_theme_color_override("font_color", Color(1, 0.94, 0.75, 1))
    root.add_child(prompt_label)
    pickup_button = _make_button(root, "INTERACT", Vector2(-178, -260))
    flashlight_button = _make_button(root, "LIGHT: F", Vector2(-178, -196))
    map_button = _make_button(root, "MAP: M", Vector2(-178, -132))
    run_button = _make_button(root, "RUN", Vector2(-178, -68))
    pickup_button.visible = false
    flashlight_button.visible = false
    map_button.visible = false
    pickup_button.pressed.connect(func(): player.interact())
    flashlight_button.pressed.connect(func(): player.toggle_flashlight())
    map_button.pressed.connect(func(): player.toggle_map())
    run_button.button_down.connect(func(): player.sprinting = true)
    run_button.button_up.connect(func(): player.sprinting = false)
    map_panel = Panel.new()
    map_panel.anchor_left = 0.5
    map_panel.anchor_right = 0.5
    map_panel.anchor_top = 0.5
    map_panel.anchor_bottom = 0.5
    map_panel.offset_left = -175
    map_panel.offset_right = 175
    map_panel.offset_top = -145
    map_panel.offset_bottom = 145
    map_panel.visible = false
    root.add_child(map_panel)
    map_label = Label.new()
    map_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_label.text = "MILBERRY ROW\n\n       DENSE FOREST\n   🌲   🌲   🌲   🌲\n\n      ┌ VILLAGE ┐\n      │  HOUSES  │\n      └────┬─────┘\n           │ ROAD\n           │\n         HOME"
    map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    map_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    map_label.add_theme_font_size_override("font_size", 19)
    map_label.add_theme_color_override("font_color", Color(0.12, 0.15, 0.12, 1))
    map_panel.add_child(map_label)
    player.map_visibility_changed.connect(func(is_visible: bool): map_panel.visible = is_visible)
    player.story_state_changed.connect(_show_story)

func _make_button(parent: Control, caption: String, button_offset: Vector2) -> Button:
    var button := Button.new()
    button.text = caption
    button.size = Vector2(150, 54)
    button.anchor_left = 1.0
    button.anchor_right = 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = button_offset
    button.add_theme_font_size_override("font_size", 17)
    parent.add_child(button)
    return button

func _show_story(message: String) -> void:
    story_label.text = message

func _process(_delta: float) -> void:
    if player == null: return
    inventory_label.text = player.get_inventory_summary()
    prompt_label.text = player.get_interaction_prompt()
    pickup_button.visible = not prompt_label.text.is_empty() or player.driving
    flashlight_button.visible = player.flashlight_owned and not player.driving
    map_button.visible = player.map_owned and not player.driving
    flashlight_button.text = "LIGHT: ON" if player.flashlight_on else "LIGHT: OFF"
    pickup_button.text = "GET OUT" if player.driving else "INTERACT"
    joystick_base.visible = not player.controls_locked
    run_button.visible = not player.driving
    if player.driving:
        run_button.visible = false
        prompt_label.text = "DRIVE: UP TO ACCELERATE • LEFT/RIGHT TO STEER • INTERACT TO EXIT"

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if joystick_base.get_global_rect().has_point(event.position) and joystick_touch == -1:
                joystick_touch = event.index
                joystick_origin = joystick_base.get_global_rect().get_center()
                _update_joystick(event.position)
            elif look_touch == -1:
                look_touch = event.index
        else:
            if event.index == joystick_touch:
                joystick_touch = -1
                player.move_input = Vector2.ZERO
                joystick_knob.position = Vector2(44, 44)
            if event.index == look_touch:
                look_touch = -1
    elif event is InputEventScreenDrag:
        if event.index == joystick_touch:
            _update_joystick(event.position)
        elif event.index == look_touch and not player.driving:
            player.rotate_y(-event.relative.x * player.look_sensitivity)
            var head := player.get_node("Head") as Node3D
            head.rotate_x(-event.relative.y * player.look_sensitivity)
            head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _update_joystick(touch_position: Vector2) -> void:
    var direction := ((touch_position - joystick_origin) / 55.0).limit_length(1.0)
    player.move_input = direction
    joystick_knob.position = Vector2(44, 44) + direction * 44.0
