extends CharacterBody3D

signal inventory_changed(items: Array[String])
signal flashlight_changed(is_on: bool)
signal map_visibility_changed(is_visible: bool)

@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.0
@export var jump_velocity: float = 4.5
@export var look_sensitivity: float = 0.003
@export var gravity: float = 14.0

var move_input: Vector2 = Vector2.ZERO
var sprinting: bool = false
var jumping: bool = false
var inventory: Array[String] = []
var flashlight_owned: bool = false
var flashlight_on: bool = false
var map_owned: bool = false
var map_visible: bool = false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var pickup_ray: RayCast3D
var flashlight: SpotLight3D

func _ready() -> void:
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.35
    capsule.height = 1.4
    $CollisionShape3D.shape = capsule

    pickup_ray = RayCast3D.new()
    pickup_ray.name = "PickupRay"
    pickup_ray.target_position = Vector3(0, 0, -3.0)
    pickup_ray.collision_mask = 2
    pickup_ray.collide_with_areas = true
    pickup_ray.enabled = true
    camera.add_child(pickup_ray)

    flashlight = SpotLight3D.new()
    flashlight.name = "FlashlightBeam"
    flashlight.position = Vector3(0, -0.08, 0)
    flashlight.spot_range = 24.0
    flashlight.spot_angle = 34.0
    flashlight.light_energy = 2.2
    flashlight.shadow_enabled = true
    flashlight.visible = false
    camera.add_child(flashlight)

    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * look_sensitivity)
        head.rotate_x(-event.relative.y * look_sensitivity)
        head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
    elif event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    elif event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_E:
                interact()
            KEY_F:
                toggle_flashlight()
            KEY_M:
                toggle_map()
            KEY_ESCAPE:
                Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
    var keyboard_input := Vector2.ZERO
    if Input.is_key_pressed(KEY_A):
        keyboard_input.x -= 1.0
    if Input.is_key_pressed(KEY_D):
        keyboard_input.x += 1.0
    if Input.is_key_pressed(KEY_W):
        keyboard_input.y -= 1.0
    if Input.is_key_pressed(KEY_S):
        keyboard_input.y += 1.0

    var input_dir := move_input if move_input.length() > 0.01 else keyboard_input
    input_dir = input_dir.limit_length(1.0)
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    var is_running := sprinting or Input.is_key_pressed(KEY_SHIFT)
    var speed := sprint_speed if is_running else walk_speed
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed

    if not is_on_floor():
        velocity.y -= gravity * delta
    elif jumping or Input.is_key_pressed(KEY_SPACE):
        velocity.y = jump_velocity
        jumping = false

    move_and_slide()

func get_interaction_prompt() -> String:
    if pickup_ray == null:
        return ""
    pickup_ray.force_raycast_update()
    if not pickup_ray.is_colliding():
        return ""
    var target := pickup_ray.get_collider()
    if target is Area3D and target.has_meta("pickup_type"):
        return "PICK UP: " + String(target.get_meta("display_name", "ITEM"))
    return ""

func interact() -> void:
    if pickup_ray == null:
        return
    pickup_ray.force_raycast_update()
    if not pickup_ray.is_colliding():
        return

    var target := pickup_ray.get_collider()
    if not target is Area3D or not target.has_meta("pickup_type"):
        return

    var item_type := String(target.get_meta("pickup_type"))
    match item_type:
        "flashlight":
            if not flashlight_owned:
                flashlight_owned = true
                inventory.append("Flashlight")
        "map":
            if not map_owned:
                map_owned = true
                inventory.append("Map")

    target.queue_free()
    inventory_changed.emit(inventory.duplicate())

func toggle_flashlight() -> void:
    if not flashlight_owned:
        return
    flashlight_on = not flashlight_on
    flashlight.visible = flashlight_on
    flashlight_changed.emit(flashlight_on)

func toggle_map() -> void:
    if not map_owned:
        return
    map_visible = not map_visible
    map_visibility_changed.emit(map_visible)

func get_inventory_summary() -> String:
    var contents := "EMPTY"
    if not inventory.is_empty():
        contents = inventory[0]
        for index in range(1, inventory.size()):
            contents += " / " + inventory[index]
    return "INVENTORY  •  " + contents
