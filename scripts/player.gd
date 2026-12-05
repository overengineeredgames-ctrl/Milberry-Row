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
var character_instance: Node3D
var character_animation_player: AnimationPlayer
var current_character_animation: StringName = &""

func _ready() -> void:
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.35
    capsule.height = 1.4
    $CollisionShape3D.shape = capsule
    _build_imported_character()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_imported_character() -> void:
    # Diesel is a rigged GLB stored at the repository root.
    var character_scene: PackedScene = load("res://Diesel (1).glb") as PackedScene
    if character_scene == null:
        push_error("Could not load Diesel (1).glb. Check that the GLB is in the project root.")
        return
    character_instance = character_scene.instantiate() as Node3D
    if character_instance == null:
        push_error("Diesel.glb did not instantiate as a Node3D.")
        return
    character_instance.name = "PlayerCharacter"
    character_instance.position = Vector3(0, -0.7, 0)
    character_instance.rotation.y = PI
    add_child(character_instance)
    character_animation_player = _find_animation_player(character_instance)
    if character_animation_player != null:
        _play_character_animation(["Idle", "idle"])

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null

func _play_character_animation(candidates: Array[String]) -> void:
    if character_animation_player == null:
        return
    for candidate in candidates:
        var animation_name := StringName(candidate)
        if character_animation_player.has_animation(animation_name):
            if current_character_animation != animation_name:
                character_animation_player.play(animation_name)
                current_character_animation = animation_name
            return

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
        _play_character_animation(["Run", "run", "Walk", "walk"])
    else:
        _play_character_animation(["Idle", "idle"])
