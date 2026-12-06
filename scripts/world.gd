extends Node3D

var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.seed = 20261206
    _build_lighting()
    _build_ground()
    _build_paths()
    _build_forest()
    _build_village()
    _spawn_pickup("flashlight", "Flashlight", Vector3(-4.0, 0.55, -13.0))
    _spawn_pickup("map", "Village Map", Vector3(5.0, 0.55, -36.0))

func _material(color: Color, roughness: float = 1.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    return material

func _build_lighting() -> void:
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.035, 0.055, 0.075, 1.0)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.38, 0.43, 0.48, 1.0)
    environment.ambient_light_energy = 0.38
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.12, 0.16, 0.18, 1.0)
    environment.fog_density = 0.0045

    var world_environment := WorldEnvironment.new()
    world_environment.name = "WorldEnvironment"
    world_environment.environment = environment
    add_child(world_environment)

    var moon_light := DirectionalLight3D.new()
    moon_light.name = "Moonlight"
    moon_light.rotation_degrees = Vector3(-48, -28, 0)
    moon_light.light_color = Color(0.62, 0.7, 0.82, 1.0)
    moon_light.light_energy = 0.32
    moon_light.shadow_enabled = true
    add_child(moon_light)

func _build_ground() -> void:
    var ground := StaticBody3D.new()
    ground.name = "Ground"
    add_child(ground)

    var ground_mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(220, 220)
    ground_mesh.mesh = plane
    ground_mesh.material_override = _material(Color(0.10, 0.17, 0.10))
    ground.add_child(ground_mesh)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(220, 1.0, 220)
    collision.shape = shape
    collision.position.y = -0.5
    ground.add_child(collision)

func _make_visual_box(parent: Node3D, node_name: String, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.position = position
    instance.material_override = material
    parent.add_child(instance)
    return instance

func _make_solid_box(parent: Node3D, node_name: String, size: Vector3, box_position: Vector3, material: Material) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = box_position
    parent.add_child(body)

    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.material_override = material
    body.add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    return body

func _build_paths() -> void:
    var dirt := _material(Color(0.20, 0.18, 0.13))
    var path := MeshInstance3D.new()
    var path_mesh := BoxMesh.new()
    path_mesh.size = Vector3(4.5, 0.08, 38.0)
    path.mesh = path_mesh
    path.position = Vector3(0, 0.02, -17)
    path.material_override = dirt
    add_child(path)

    var street := MeshInstance3D.new()
    var street_mesh := BoxMesh.new()
    street_mesh.size = Vector3(43.0, 0.08, 5.0)
    street.mesh = street_mesh
    street.position = Vector3(0, 0.025, -42)
    street.material_override = dirt
    add_child(street)

func _build_forest() -> void:
    for i in range(190):
        var x := rng.randf_range(-104.0, 104.0)
        var z := rng.randf_range(-100.0, 100.0)
        if absf(x) < 25.0 and z > -66.0 and z < 20.0:
            continue
        if absf(x) < 5.0 and z > -38.0 and z < 4.0:
            continue
        _add_tree(Vector3(x, 0, z), rng.randf_range(0.82, 1.25))

func _add_tree(tree_position: Vector3, tree_scale: float) -> void:
    var tree := Node3D.new()
    tree.position = tree_position
    add_child(tree)

    var trunk := StaticBody3D.new()
    trunk.position = Vector3(0, 2.0 * tree_scale, 0)
    tree.add_child(trunk)

    var trunk_mesh := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.20 * tree_scale
    cylinder.bottom_radius = 0.34 * tree_scale
    cylinder.height = 4.0 * tree_scale
    trunk_mesh.mesh = cylinder
    trunk_mesh.material_override = _material(Color(0.16, 0.105, 0.065))
    trunk.add_child(trunk_mesh)

    var trunk_collision := CollisionShape3D.new()
    var trunk_shape := CylinderShape3D.new()
    trunk_shape.radius = 0.34 * tree_scale
    trunk_shape.height = 4.0 * tree_scale
    trunk_collision.shape = trunk_shape
    trunk.add_child(trunk_collision)

    var leaves := _material(Color(0.035, 0.105, 0.055))
    var upper := MeshInstance3D.new()
    var upper_cone := CylinderMesh.new()
    upper_cone.top_radius = 0.0
    upper_cone.bottom_radius = 1.55 * tree_scale
    upper_cone.height = 4.0 * tree_scale
    upper.mesh = upper_cone
    upper.position.y = 5.0 * tree_scale
    upper.material_override = leaves
    tree.add_child(upper)

    var lower := MeshInstance3D.new()
    var lower_cone := CylinderMesh.new()
    lower_cone.top_radius = 0.0
    lower_cone.bottom_radius = 1.9 * tree_scale
    lower_cone.height = 3.5 * tree_scale
    lower.mesh = lower_cone
    lower.position.y = 3.8 * tree_scale
    lower.material_override = leaves
    tree.add_child(lower)

func _build_village() -> void:
    var homes: Array[Vector2] = [
        Vector2(-13, -37),
        Vector2(0, -38),
        Vector2(13, -37),
        Vector2(-12, -55),
        Vector2(12, -55)
    ]
    for i in range(homes.size()):
        _build_house(Vector3(homes[i].x, 0, homes[i].y), i)

    var sign_post := _make_solid_box(self, "VillageSignPost", Vector3(0.16, 2.0, 0.16), Vector3(0, 1.0, -29), _material(Color(0.20, 0.12, 0.07)))
    var sign_board := _make_visual_box(sign_post, "VillageSign", Vector3(2.2, 0.8, 0.12), Vector3(0, 0.55, 0.0), _material(Color(0.24, 0.16, 0.09)))
    sign_board.position.z = 0.12

func _build_house(center: Vector3, house_index: int) -> void:
    var house := Node3D.new()
    house.name = "VillageHouse_%d" % house_index
    house.position = center
    add_child(house)

    var wall := _material(Color(0.28, 0.25, 0.20) if house_index % 2 == 0 else Color(0.25, 0.27, 0.25))
    var roof := _material(Color(0.075, 0.085, 0.09))
    var wood := _material(Color(0.17, 0.11, 0.07))
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.34, 0.42, 0.44)
    glass.emission_enabled = true
    glass.emission = Color(0.18, 0.22, 0.20)
    glass.emission_energy_multiplier = 0.5

    _make_solid_box(house, "LeftWall", Vector3(0.25, 3.0, 6.0), Vector3(-2.9, 1.5, 0), wall)
    _make_solid_box(house, "RightWall", Vector3(0.25, 3.0, 6.0), Vector3(2.9, 1.5, 0), wall)
    _make_solid_box(house, "BackWall", Vector3(6.0, 3.0, 0.25), Vector3(0, 1.5, -2.9), wall)
    _make_solid_box(house, "FrontLeftWall", Vector3(2.0, 3.0, 0.25), Vector3(-1.95, 1.5, 2.9), wall)
    _make_solid_box(house, "FrontRightWall", Vector3(2.0, 3.0, 0.25), Vector3(1.95, 1.5, 2.9), wall)

    var left_roof := _make_visual_box(house, "LeftRoof", Vector3(3.7, 0.28, 6.7), Vector3(-1.55, 3.05, 0), roof)
    left_roof.rotation.z = 0.48
    var right_roof := _make_visual_box(house, "RightRoof", Vector3(3.7, 0.28, 6.7), Vector3(1.55, 3.05, 0), roof)
    right_roof.rotation.z = -0.48

    _make_visual_box(house, "Door", Vector3(1.25, 2.35, 0.12), Vector3(0, 1.17, 2.78), wood)
    _make_visual_box(house, "WindowLeft", Vector3(0.85, 0.85, 0.08), Vector3(-1.75, 1.85, 2.73), glass)
    _make_visual_box(house, "WindowRight", Vector3(0.85, 0.85, 0.08), Vector3(1.75, 1.85, 2.73), glass)

func _spawn_pickup(item_type: String, display_name: String, item_position: Vector3) -> void:
    var pickup := Area3D.new()
    pickup.name = "Pickup_" + item_type
    pickup.position = item_position
    pickup.collision_layer = 2
    pickup.collision_mask = 0
    pickup.set_meta("pickup_type", item_type)
    pickup.set_meta("display_name", display_name)
    add_child(pickup)

    var collision := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 1.25
    collision.shape = shape
    pickup.add_child(collision)

    var item_mesh := MeshInstance3D.new()
    if item_type == "flashlight":
        var flashlight_mesh := CylinderMesh.new()
        flashlight_mesh.top_radius = 0.055
        flashlight_mesh.bottom_radius = 0.055
        flashlight_mesh.height = 0.48
        item_mesh.mesh = flashlight_mesh
        item_mesh.rotation.z = PI / 2.0
        item_mesh.material_override = _material(Color(0.12, 0.13, 0.14), 0.45)
    else:
        var map_mesh := BoxMesh.new()
        map_mesh.size = Vector3(0.52, 0.055, 0.38)
        item_mesh.mesh = map_mesh
        item_mesh.material_override = _material(Color(0.72, 0.66, 0.48))
    item_mesh.position.y = 0.08
    pickup.add_child(item_mesh)
