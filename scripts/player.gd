extends CharacterBody3D

signal inventory_changed(items: Array[String])
signal flashlight_changed(is_on: bool)
signal map_visibility_changed(is_visible: bool)
signal story_state_changed(message: String)

@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.0
@export var look_sensitivity: float = 0.003
@export var gravity: float = 14.0

var move_input: Vector2 = Vector2.ZERO
var sprinting: bool = false
var inventory: Array[String] = []
var flashlight_owned: bool = false
var flashlight_on: bool = false
var map_owned: bool = false
var map_visible: bool = false
var driving: bool = false
var drive_speed: float = 0.0
var car: Node3D
var car_speed: float = 0.0
var controls_locked: bool = true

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
    pickup_ray.target_position = Vector3(0, 0, -3.2)
    pickup_ray.collision_mask = 2
    pickup_ray.collide_with_areas = true
    camera.add_child(pickup_ray)
    flashlight = SpotLight3D.new()
    flashlight.name = "FlashlightBeam"
    flashlight.spot_range = 24.0
    flashlight.spot_angle = 34.0
    flashlight.light_energy = 2.2
    flashlight.shadow_enabled = true
    flashlight.visible = false
    camera.add_child(flashlight)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    # Start low, as if waking up in bed, then raise the viewpoint.
    head.position.y = 0.20
    var wake_tween := create_tween()
    wake_tween.tween_property(head, "position:y", 0.65, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    wake_tween.tween_callback(func():
        controls_locked = false
        story_state_changed.emit("You wake up. Get out of bed and find what you need.")
    )

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not driving:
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
    if driving:
        _drive_vehicle(delta)
        return
    if controls_locked:
        velocity = Vector3.ZERO
        return
    var keyboard_input := Vector2.ZERO
    if Input.is_key_pressed(KEY_A): keyboard_input.x -= 1.0
    if Input.is_key_pressed(KEY_D): keyboard_input.x += 1.0
    if Input.is_key_pressed(KEY_W): keyboard_input.y -= 1.0
    if Input.is_key_pressed(KEY_S): keyboard_input.y += 1.0
    var input_dir := move_input if move_input.length() > 0.01 else keyboard_input
    input_dir = input_dir.limit_length(1.0)
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    var speed := sprint_speed if sprinting or Input.is_key_pressed(KEY_SHIFT) else walk_speed
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0
    move_and_slide()

func _drive_vehicle(delta: float) -> void:
    if car == null:
        driving = false
        return
    var keyboard_throttle := 0.0
    if Input.is_key_pressed(KEY_W): keyboard_throttle += 1.0
    if Input.is_key_pressed(KEY_S): keyboard_throttle -= 1.0
    var throttle := -move_input.y if absf(move_input.y) > 0.05 else keyboard_throttle
    var steering := move_input.x
    if Input.is_key_pressed(KEY_A): steering -= 1.0
    if Input.is_key_pressed(KEY_D): steering += 1.0
    car_speed = move_toward(car_speed, throttle * 15.0, 7.0 * delta)
    car.rotate_y(-steering * 0.75 * delta * clampf(absf(car_speed) / 5.0, 0.0, 1.0))
    car.position += -car.global_basis.z * car_speed * delta
    # Third-person chase camera: follow behind and above the vehicle.
    global_position = car.global_position + Vector3(0.0, 0.45, 0.0)
    rotation.y = car.rotation.y
    head.rotation.x = deg_to_rad(-12.0)
    head.position = Vector3(0.0, 2.7, 6.2)

func get_interaction_prompt() -> String:
    if pickup_ray == null or controls_locked or driving:
        return ""
    pickup_ray.force_raycast_update()
    if not pickup_ray.is_colliding():
        return ""
    var target := pickup_ray.get_collider()
    if target is Area3D:
        if target.has_meta("pickup_type"):
            return "PICK UP: " + String(target.get_meta("display_name", "ITEM"))
        if target.has_meta("action_type"):
            return String(target.get_meta("prompt", "INTERACT"))
    return ""

func interact() -> void:
    if pickup_ray == null or controls_locked:
        return
    if driving:
        exit_car()
        return
    pickup_ray.force_raycast_update()
    if not pickup_ray.is_colliding():
        return
    var target := pickup_ray.get_collider()
    if not target is Area3D:
        return
    if target.has_meta("pickup_type"):
        var item_type := String(target.get_meta("pickup_type"))
        if item_type == "flashlight" and not flashlight_owned:
            flashlight_owned = true
            inventory.append("Flashlight")
        elif item_type == "map" and not map_owned:
            map_owned = true
            inventory.append("Map")
        else:
            return
        target.queue_free()
        inventory_changed.emit(inventory.duplicate())
        story_state_changed.emit("Added " + item_type.capitalize() + " to inventory.")
        return
    if not target.has_meta("action_type"):
        return
    match String(target.get_meta("action_type")):
        "closet":
            var door := target.get_parent().get_node_or_null("ClosetDoorHinge") as Node3D
            if door:
                var opened := not bool(target.get_meta("opened", false))
                target.set_meta("opened", opened)
                door.rotation.y = deg_to_rad(-105 if opened else 0)
                story_state_changed.emit("The closet is open. Take the map and flashlight." if opened else "The closet is closed.")
        "house_door":
            var home := target.get_parent() as Node3D
            var door := home.get_node_or_null("FrontDoorHinge") as Node3D
            if door:
                var opened := not bool(target.get_meta("opened", false))
                target.set_meta("opened", opened)
                door.rotation.y = deg_to_rad(100 if opened else 0)
                target.set_meta("prompt", "CLOSE FRONT DOOR" if opened else "OPEN FRONT DOOR")
                story_state_changed.emit("You opened the front door. Head outside to the car." if opened else "You closed the front door.")
        "car_door":
            var vehicle := target.get_parent() as Node3D
            var entry := vehicle.get_node_or_null("CarEntryInteraction") as Area3D
            var door := vehicle.get_node_or_null("DriverDoorHinge") as Node3D
            var opened := not bool(target.get_meta("opened", false))
            target.set_meta("opened", opened)
            if entry:
                entry.set_meta("opened", opened)
                entry.set_meta("prompt", "GET IN CAR" if opened else "OPEN DRIVER DOOR")
            if door:
                door.rotation.y = deg_to_rad(-95 if opened else 0)
            story_state_changed.emit("You opened the driver's door. Walk through the doorway to get in." if opened else "You closed the driver's door.")
        "car_entry":
            var vehicle := target.get_parent() as Node3D
            if bool(target.get_meta("opened", false)):
                enter_car(vehicle)
            else:
                story_state_changed.emit("Open the driver's door first.")

func enter_car(vehicle: Node3D) -> void:
    car = vehicle
    driving = true
    car_speed = 0.0
    global_position = car.global_position + Vector3(-0.48, 0.55, 0.15)
    rotation.y = car.rotation.y
    head.rotation.x = 0.0
    head.position = Vector3(0.0, 0.95, 0.0)
    story_state_changed.emit("Drive down the forest road to Milberry Row. Use the joystick to steer and accelerate.")

func exit_car() -> void:
    if car == null:
        return
    driving = false
    car_speed = 0.0
    global_position = car.global_position + car.global_basis.x * -1.85 + Vector3(0, 0.15, 0.25)
    rotation.y = car.rotation.y
    var entry := car.get_node_or_null("CarEntryInteraction") as Area3D
    if entry:
        entry.set_meta("opened", false)
        entry.set_meta("prompt", "OPEN DRIVER DOOR")
    var door := car.get_node_or_null("DriverDoorHinge") as Node3D
    if door:
        door.rotation.y = 0.0
    head.position = Vector3.ZERO
    head.rotation.x = 0.0
    car = null
    story_state_changed.emit("You got out of the car.")

func toggle_flashlight() -> void:
    if not flashlight_owned or driving:
        return
    flashlight_on = not flashlight_on
    flashlight.visible = flashlight_on
    flashlight_changed.emit(flashlight_on)

func toggle_map() -> void:
    if not map_owned or driving:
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
