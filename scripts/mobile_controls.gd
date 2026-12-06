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
var map_panel: Panel
var map_label: Label

func _ready() -> void:
    player = get_parent().get_node("Player") as CharacterBody3D

    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)

    var hint := Label.new()
    hint.text = "LEFT: MOVE     RIGHT: LOOK"
    hint.position = Vector2(18, 14)
    hint.add_theme_font_size_override("font_size", 16)
    hint.add_theme_color_override("font_color", Color(0.9, 0.92, 0.86, 0.8))
    hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(hint)

    inventory_label = Label.new()
    inventory_label.position = Vector2(18, 40)
    inventory_label.add_theme_font_size_override("font_size", 16)
    inventory_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.75, 0.95))
    inventory_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(inventory_label)

    prompt_label = Label.new()
    prompt_label.anchor_left = 0.5
    prompt_label.anchor_right = 0.5
    prompt_label.anchor_top = 1.0
    prompt_label.anchor_bottom = 1.0
    prompt_label.position = Vector2(-150, -92)
    prompt_label.size = Vector2(300, 42)
    prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt_label.add_theme_font_size_override("font_size", 20)
    prompt_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.75, 1.0))
    prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(prompt_label)

    pickup_button = _make_button(root, "PICK UP", Vector2(-178, -260))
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
    map_label.text = "MILBERRY ROW\n\n       DENSE FOREST\n   🌲   🌲   🌲   🌲\n\n      ┌ VILLAGE ┐\n      │  HOUSES  │\n      └────┬─────┘\n           │ PATH\n           │\n        YOU ARE HERE"
    map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    map_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    map_label.add_theme_font_size_override("font_size", 19)
    map_label.add_theme_color_override("font_color", Color(0.12, 0.15, 0.12, 1.0))
    map_panel.add_child(map_label)

    player.map_visibility_changed.connect(_on_map_visibility_changed)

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

func _process(_delta: float) -> void:
    if player == null:
        return
    inventory_label.text = player.get_inventory_summary()
    prompt_label.text = player.get_interaction_prompt()
    pickup_button.visible = not prompt_label.text.is_empty()
    flashlight_button.visible = player.flashlight_owned
    map_button.visible = player.map_owned
    flashlight_button.text = "LIGHT: ON" if player.flashlight_on else "LIGHT: OFF"

func _on_map_visibility_changed(map_is_visible: bool) -> void:
    map_panel.visible = map_is_visible

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.48 and joystick_touch == -1:
                joystick_touch = event.index
                joystick_origin = event.position
            elif look_touch == -1:
                look_touch = event.index
        else:
            if event.index == joystick_touch:
                joystick_touch = -1
                player.move_input = Vector2.ZERO
            if event.index == look_touch:
                look_touch = -1
    elif event is InputEventScreenDrag:
        if event.index == joystick_touch:
            player.move_input = ((event.position - joystick_origin) / 75.0).limit_length(1.0)
        elif event.index == look_touch:
            player.rotate_y(-event.relative.x * player.look_sensitivity)
            var head := player.get_node("Head") as Node3D
            head.rotate_x(-event.relative.y * player.look_sensitivity)
            head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
