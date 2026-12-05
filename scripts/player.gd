extends CharacterBody3D

@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.0
@export var jump_velocity: float = 4.5
@export var look_sensitivity: float = 0.003
@export var gravity: float = 14.0

var move_input: Vector2 = Vector2.ZERO
var sprinting: bool = false
var jumping: bool = false
var gait_time: float = 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var view_left_arm: Node3D
var view_right_arm: Node3D

func _ready() -> void:
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.35
    capsule.height = 1.4
    $CollisionShape3D.shape = capsule
    _build_player_body()
    _build_visible_hands()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _make_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    return material

func _make_box(parent: Node3D, part_name: String, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = position
    mesh_instance.material_override = material
    mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(mesh_instance)
    return mesh_instance

func _make_capsule(parent: Node3D, part_name: String, radius: float, height: float, position: Vector3, material: Material) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    mesh_instance.mesh = mesh
    mesh_instance.position = position
    mesh_instance.material_override = material
    mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(mesh_instance)
    return mesh_instance

func _build_player_body() -> void:
    var shirt := _make_material(Color(0.22, 0.24, 0.25))
    var pants := _make_material(Color(0.10, 0.12, 0.16))
    var boots := _make_material(Color(0.075, 0.055, 0.04))
    var skin := _make_material(Color(0.68, 0.48, 0.36))

    # The body is attached to the player so it is visible when looking down.
    _make_box(self, "Torso", Vector3(0.40, 0.44, 0.22), Vector3(0, -0.10, 0.10), shirt)
    left_leg = Node3D.new()
    left_leg.name = "LeftLegPivot"
    left_leg.position = Vector3(-0.13, -0.34, 0.08)
    add_child(left_leg)
    _make_capsule(left_leg, "LeftTrouserLeg", 0.075, 0.58, Vector3(0, -0.28, 0), pants)
    _make_box(left_leg, "LeftBoot", Vector3(0.15, 0.10, 0.27), Vector3(0, -0.57, -0.06), boots)

    right_leg = Node3D.new()
    right_leg.name = "RightLegPivot"
    right_leg.position = Vector3(0.13, -0.34, 0.08)
    add_child(right_leg)
    _make_capsule(right_leg, "RightTrouserLeg", 0.075, 0.58, Vector3(0, -0.28, 0), pants)
    _make_box(right_leg, "RightBoot", Vector3(0.15, 0.10, 0.27), Vector3(0, -0.57, -0.06), boots)

    left_arm = Node3D.new()
    left_arm.name = "LeftArmPivot"
    left_arm.position = Vector3(-0.27, 0.08, 0.08)
    add_child(left_arm)
    _make_capsule(left_arm, "LeftSleeve", 0.065, 0.48, Vector3(0, -0.23, 0), shirt)
    _make_capsule(left_arm, "LeftHand", 0.055, 0.14, Vector3(0, -0.48, -0.015), skin)

    right_arm = Node3D.new()
    right_arm.name = "RightArmPivot"
    right_arm.position = Vector3(0.27, 0.08, 0.08)
    add_child(right_arm)
    _make_capsule(right_arm, "RightSleeve", 0.065, 0.48, Vector3(0, -0.23, 0), shirt)
    _make_capsule(right_arm, "RightHand", 0.055, 0.14, Vector3(0, -0.48, -0.015), skin)

func _build_visible_hands() -> void:
    # Relaxed first-person arms. The wrists and fingers hang down naturally,
    # with the backs of the hands angled toward the camera rather than palms
    # held up in front of the player.
    var sleeve_material := _make_material(Color(0.18, 0.20, 0.21))
    var cuff_material := _make_material(Color(0.12, 0.13, 0.14))
    var skin_material := _make_material(Color(0.68, 0.48, 0.36))

    view_left_arm = Node3D.new()
    view_left_arm.name = "ViewLeftArm"
    view_left_arm.position = Vector3(-0.48, -0.78, -0.72)
    view_left_arm.rotation = Vector3(deg_to_rad(-8.0), deg_to_rad(12.0), deg_to_rad(-18.0))
    camera.add_child(view_left_arm)
    _make_capsule(view_left_arm, "ForearmSleeve", 0.078, 0.62, Vector3(0, -0.02, 0), sleeve_material)
    _make_capsule(view_left_arm, "WristCuff", 0.069, 0.11, Vector3(0, -0.30, 0), cuff_material)
    var left_palm := _make_box(view_left_arm, "Palm", Vector3(0.115, 0.15, 0.065), Vector3(0, -0.40, -0.015), skin_material)
    left_palm.rotation.x = deg_to_rad(-18.0)
    _make_capsule(view_left_arm, "IndexFinger", 0.019, 0.105, Vector3(0.037, -0.51, -0.025), skin_material)
    _make_capsule(view_left_arm, "MiddleFinger", 0.020, 0.12, Vector3(0.012, -0.52, -0.025), skin_material)
    _make_capsule(view_left_arm, "RingFinger", 0.019, 0.11, Vector3(-0.013, -0.515, -0.025), skin_material)
    _make_capsule(view_left_arm, "LittleFinger", 0.018, 0.095, Vector3(-0.038, -0.50, -0.02), skin_material)
    var left_thumb := _make_capsule(view_left_arm, "Thumb", 0.021, 0.09, Vector3(-0.075, -0.43, -0.015), skin_material)
    left_thumb.rotation.z = deg_to_rad(-35.0)

    view_right_arm = Node3D.new()
    view_right_arm.name = "ViewRightArm"
    view_right_arm.position = Vector3(0.48, -0.78, -0.72)
    view_right_arm.rotation = Vector3(deg_to_rad(-8.0), deg_to_rad(-12.0), deg_to_rad(18.0))
    camera.add_child(view_right_arm)
    _make_capsule(view_right_arm, "ForearmSleeve", 0.078, 0.62, Vector3(0, -0.02, 0), sleeve_material)
    _make_capsule(view_right_arm, "WristCuff", 0.069, 0.11, Vector3(0, -0.30, 0), cuff_material)
    var right_palm := _make_box(view_right_arm, "Palm", Vector3(0.115, 0.15, 0.065), Vector3(0, -0.40, -0.015), skin_material)
    right_palm.rotation.x = deg_to_rad(-18.0)
    _make_capsule(view_right_arm, "IndexFinger", 0.019, 0.105, Vector3(-0.037, -0.51, -0.025), skin_material)
    _make_capsule(view_right_arm, "MiddleFinger", 0.020, 0.12, Vector3(-0.012, -0.52, -0.025), skin_material)
    _make_capsule(view_right_arm, "RingFinger", 0.019, 0.11, Vector3(0.013, -0.515, -0.025), skin_material)
    _make_capsule(view_right_arm, "LittleFinger", 0.018, 0.095, Vector3(0.038, -0.50, -0.02), skin_material)
    var right_thumb := _make_capsule(view_right_arm, "Thumb", 0.021, 0.09, Vector3(0.075, -0.43, -0.015), skin_material)
    right_thumb.rotation.z = deg_to_rad(35.0)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * look_sensitivity)
        head.rotate_x(-event.relative.y * look_sensitivity)
        head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
    elif event is InputEventScreenDrag:
        rotate_y(-event.relative.x * look_sensitivity)
        head.rotate_x(-event.relative.y * look_sensitivity)
        head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
    elif event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    var input_dir := move_input
    if input_dir.length() < 0.01:
        input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    var speed := sprint_speed if sprinting or Input.is_key_pressed(KEY_SHIFT) else walk_speed
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed
    if not is_on_floor():
        velocity.y -= gravity * delta
    elif jumping or Input.is_key_pressed(KEY_SPACE):
        velocity.y = jump_velocity
        jumping = false
    move_and_slide()

    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    if is_on_floor() and horizontal_speed > 0.15:
        gait_time += delta * (10.0 if speed == sprint_speed else 7.0)
    else:
        gait_time = move_toward(gait_time, 0.0, delta * 5.0)
    var swing := sin(gait_time) * minf(horizontal_speed / sprint_speed, 1.0) * 0.48
    left_leg.rotation.x = swing
    right_leg.rotation.x = -swing
    left_arm.rotation.x = -swing * 0.7
    right_arm.rotation.x = swing * 0.7
    view_left_arm.rotation.x = -swing * 0.22
    view_right_arm.rotation.x = swing * 0.22
