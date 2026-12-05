extends CharacterBody3D

@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.0
@export var jump_velocity: float = 4.5
@export var look_sensitivity: float = 0.003
@export var gravity: float = 14.0

var move_input: Vector2 = Vector2.ZERO
var sprinting: bool = false
var jumping: bool = false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var character_instance: Node3D
var character_animation_player: AnimationPlayer
var current_character_animation: StringName = &""
var character_skeleton: Skeleton3D
var procedural_bones: Array[Dictionary] = []
var procedural_time: float = 0.0
var use_procedural_animation: bool = false

func _ready() -> void:
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.35
    capsule.height = 1.4
    $CollisionShape3D.shape = capsule
    _build_imported_character()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_imported_character() -> void:
    var character_scene := load("res://Diesel (1).glb") as PackedScene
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
        var available := character_animation_player.get_animation_list()
        print("Milberry Row character animations: ", available)
        if not _play_best_animation(["idle", "breath", "stand", "rest"]):
            if available.size() > 0:
                character_animation_player.play(available[0])
                current_character_animation = available[0]
    else:
        print("No AnimationPlayer found in Diesel model; using procedural bone animation.")

    character_skeleton = _find_skeleton(character_instance)
    if character_skeleton != null:
        _prepare_procedural_bones()
        if character_animation_player == null or character_animation_player.get_animation_list().is_empty():
            use_procedural_animation = true
    else:
        push_warning("Diesel model has no Skeleton3D. It cannot be procedurally animated.")

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null

func _find_skeleton(node: Node) -> Skeleton3D:
    if node is Skeleton3D:
        return node as Skeleton3D
    for child in node.get_children():
        var found := _find_skeleton(child)
        if found != null:
            return found
    return null

func _play_best_animation(words: Array[String]) -> bool:
    if character_animation_player == null:
        return false
    for animation_name in character_animation_player.get_animation_list():
        var lower_name := String(animation_name).to_lower()
        for word in words:
            if lower_name.contains(word):
                if current_character_animation != animation_name:
                    character_animation_player.play(animation_name)
                    current_character_animation = animation_name
                return true
    return false

func _prepare_procedural_bones() -> void:
    procedural_bones.clear()
    for bone_index in range(character_skeleton.get_bone_count()):
        var bone_name := String(character_skeleton.get_bone_name(bone_index)).to_lower()
        var kind := ""
        if bone_name.contains("arm") and not bone_name.contains("forearm") and not bone_name.contains("hand"):
            kind = "arm"
        elif bone_name.contains("upleg") or bone_name.contains("thigh"):
            kind = "leg"
        if kind == "":
            continue

        var side := 1.0
        if bone_name.contains("left") or bone_name.contains("l_") or bone_name.begins_with("l"):
            side = -1.0
        elif bone_name.contains("right") or bone_name.contains("r_") or bone_name.begins_with("r"):
            side = 1.0

        procedural_bones.append({
            "index": bone_index,
            "kind": kind,
            "side": side,
            "base": character_skeleton.get_bone_pose_rotation(bone_index)
        })

func _update_procedural_animation(delta: float, moving: bool, running: bool) -> void:
    if not use_procedural_animation or character_skeleton == null:
        return
    procedural_time += delta * (9.0 if running else 6.0)
    var stride := sin(procedural_time) if moving else 0.0

    for bone_data in procedural_bones:
        var bone_index: int = bone_data["index"]
        var kind: String = bone_data["kind"]
        var side: float = bone_data["side"]
        var base_rotation: Quaternion = bone_data["base"]
        var angle := 0.0

        if kind == "leg":
            angle = stride * 0.48 * side if moving else sin(procedural_time * 0.7 + side) * 0.015
            character_skeleton.set_bone_pose_rotation(
                bone_index,
                base_rotation * Quaternion(Vector3.RIGHT, angle)
            )
        elif kind == "arm":
            # Lower the arms from a rigid T-pose, then swing them gently while walking.
            angle = 0.85 if not moving else 0.85 + stride * 0.22
            character_skeleton.set_bone_pose_rotation(
                bone_index,
                base_rotation * Quaternion(Vector3.FORWARD, angle * side)
            )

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

    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    var moving := is_on_floor() and horizontal_speed > 0.15
    if character_animation_player != null and not character_animation_player.get_animation_list().is_empty():
        if moving:
            _play_best_animation(["run", "walk", "locomotion", "move"])
        else:
            _play_best_animation(["idle", "breath", "stand", "rest"])
    _update_procedural_animation(delta, moving, is_running)
