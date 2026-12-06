extends Node3D

var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.seed = 20261206
    _build_lighting()
    _build_ground()
    _build_home()
    _build_road()
    _build_paths()
    _build_forest()
    _build_village()

func _material(color: Color, roughness: float = 1.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    return material

func _build_lighting() -> void:
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.035, 0.055, 0.075, 1)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.38, 0.43, 0.48, 1)
    environment.ambient_light_energy = 0.38
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.12, 0.16, 0.18, 1)
    environment.fog_density = 0.0045
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    add_child(world_environment)
    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-48, -28, 0)
    moon.light_color = Color(0.62, 0.7, 0.82, 1)
    moon.light_energy = 0.32
    moon.shadow_enabled = true
    add_child(moon)

func _build_ground() -> void:
    var ground := StaticBody3D.new()
    ground.name = "Ground"
    add_child(ground)
    var mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(220, 220)
    mesh.mesh = plane
    mesh.material_override = _material(Color(0.10, 0.17, 0.10))
    ground.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(220, 1, 220)
    collision.shape = shape
    collision.position.y = -0.5
    ground.add_child(collision)

func _make_visual_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.position = pos
    instance.material_override = material
    parent.add_child(instance)
    return instance

func _make_solid_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, material: Material) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = pos
    parent.add_child(body)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.material_override = material
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    return body

func _make_interaction(parent: Node3D, node_name: String, pos: Vector3, action: String, prompt: String) -> Area3D:
    var area := Area3D.new()
    area.name = node_name
    area.position = pos
    area.collision_layer = 2
    area.collision_mask = 0
    area.set_meta("action_type", action)
    area.set_meta("prompt", prompt)
    parent.add_child(area)
    var collision := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 2.0
    collision.shape = shape
    area.add_child(collision)
    return area

func _build_home() -> void:
    var home := Node3D.new()
    home.name = "PlayerHome"
    home.position = Vector3(0, 0, 20)
    add_child(home)
    var wall := _material(Color(0.28, 0.25, 0.21))
    var floor_mat := _material(Color(0.19, 0.16, 0.13))
    var wood := _material(Color(0.15, 0.095, 0.055))
    var dark_wood := _material(Color(0.075, 0.052, 0.035))
    var mattress := _material(Color(0.34, 0.32, 0.29))
    _make_solid_box(home, "BedroomFloor", Vector3(12, 0.25, 12), Vector3(0, -0.15, 0), floor_mat)
    _make_solid_box(home, "BackWall", Vector3(12, 3.4, 0.25), Vector3(0, 1.55, -6), wall)
    _make_solid_box(home, "LeftWall", Vector3(0.25, 3.4, 12), Vector3(-6, 1.55, 0), wall)
    _make_solid_box(home, "RightWall", Vector3(0.25, 3.4, 12), Vector3(6, 1.55, 0), wall)
    # Front wall leaves a doorway only slightly wider than the door panel.
    _make_solid_box(home, "FrontWallLeft", Vector3(4.9, 3.4, 0.25), Vector3(-3.55, 1.55, 6), wall)
    _make_solid_box(home, "FrontWallRight", Vector3(4.9, 3.4, 0.25), Vector3(3.55, 1.55, 6), wall)
    _make_solid_box(home, "Ceiling", Vector3(12, 0.25, 12), Vector3(0, 3.3, 0), dark_wood)
    # Bed and bedside furniture.
    _make_visual_box(home, "BedFrame", Vector3(3.0, 0.45, 4.0), Vector3(-3.9, 0.25, -3.8), wood)
    _make_visual_box(home, "Mattress", Vector3(2.9, 0.35, 3.9), Vector3(-3.9, 0.62, -3.8), mattress)
    _make_visual_box(home, "Pillow", Vector3(1.2, 0.22, 0.75), Vector3(-3.9, 0.86, -5.45), _material(Color(0.55, 0.53, 0.48)))
    _make_solid_box(home, "BedsideTable", Vector3(1.0, 1.0, 1.0), Vector3(-1.7, 0.5, -3.8), wood)
    # Closet against the rear-right wall, with a hinged door.
    var closet := Node3D.new()
    closet.name = "Closet"
    closet.position = Vector3(3.7, 0, -4.6)
    home.add_child(closet)
    _make_solid_box(closet, "ClosetBack", Vector3(3.3, 2.8, 0.18), Vector3(0, 1.4, -0.65), dark_wood)
    _make_solid_box(closet, "ClosetLeft", Vector3(0.18, 2.8, 1.3), Vector3(-1.56, 1.4, 0), dark_wood)
    _make_solid_box(closet, "ClosetRight", Vector3(0.18, 2.8, 1.3), Vector3(1.56, 1.4, 0), dark_wood)
    _make_solid_box(closet, "ClosetTop", Vector3(3.3, 0.18, 1.3), Vector3(0, 2.8, 0), dark_wood)
    var door_hinge := Node3D.new()
    door_hinge.name = "ClosetDoorHinge"
    door_hinge.position = Vector3(-1.55, 1.35, 0.62)
    closet.add_child(door_hinge)
    var door := _make_visual_box(door_hinge, "ClosetDoor", Vector3(3.1, 2.65, 0.14), Vector3(1.55, 0, 0), wood)
    _make_visual_box(door, "Knob", Vector3(0.08, 0.08, 0.08), Vector3(1.25, 0, -0.1), _material(Color(0.62, 0.48, 0.22), 0.35))
    var closet_action := _make_interaction(closet, "ClosetInteraction", Vector3(0, 1.2, 1.45), "closet", "OPEN CLOSET")
    closet_action.set_meta("opened", false)
    _spawn_pickup("flashlight", "Flashlight", home.to_global(Vector3(2.8, 1.05, -4.25)))
    _spawn_pickup("map", "Village Map", home.to_global(Vector3(4.6, 1.05, -4.25)))
    # Hinged front door fits the 2.2m opening in the front wall.
    var front_hinge := Node3D.new()
    front_hinge.name = "FrontDoorHinge"
    front_hinge.position = Vector3(-1.05, 1.4, 5.88)
    home.add_child(front_hinge)
    var front_door := _make_visual_box(front_hinge, "FrontDoor", Vector3(2.05, 2.8, 0.12), Vector3(1.025, 0, 0), wood)
    _make_visual_box(front_door, "FrontDoorKnob", Vector3(0.09, 0.09, 0.09), Vector3(0.82, 0, -0.09), _material(Color(0.62, 0.48, 0.22), 0.35))
    var front_action := _make_interaction(home, "FrontDoorInteraction", Vector3(0, 1.25, 5.0), "house_door", "OPEN FRONT DOOR")
    front_action.set_meta("opened", false)
    _make_visual_box(home, "WindowLeft", Vector3(1.4, 1.1, 0.08), Vector3(-4.2, 2.0, 5.85), _material(Color(0.12, 0.19, 0.22)))
    _make_visual_box(home, "WindowRight", Vector3(1.4, 1.1, 0.08), Vector3(4.2, 2.0, 5.85), _material(Color(0.12, 0.19, 0.22)))

func _build_road() -> void:
    var road_mat := _material(Color(0.12, 0.12, 0.105))
    var road := MeshInstance3D.new()
    var road_mesh := BoxMesh.new()
    road_mesh.size = Vector3(7.0, 0.09, 90.0)
    road.mesh = road_mesh
    road.position = Vector3(0, 0.03, -10)
    road.material_override = road_mat
    add_child(road)
    var stripe_mat := _material(Color(0.55, 0.48, 0.30))
    for z in range(-55, 16, 8):
        _make_visual_box(self, "RoadMarking", Vector3(0.12, 0.02, 3.0), Vector3(0, 0.09, z), stripe_mat)
    _build_car(Vector3(0, 0.25, 32))

func _build_car(car_position: Vector3) -> void:
    var car := Node3D.new()
    car.name = "PlayerCar"
    car.position = car_position
    add_child(car)
    var body_mat := _material(Color(0.12, 0.16, 0.19), 0.45)
    var glass := _material(Color(0.12, 0.20, 0.23), 0.25)
    var rubber := _material(Color(0.025, 0.025, 0.025))
    _make_visual_box(car, "CarBody", Vector3(2.2, 0.65, 4.2), Vector3(0, 0.65, 0), body_mat)
    # Keep the first-person windshield completely open so the road is clearly visible.
    _make_visual_box(car, "Roof", Vector3(1.85, 0.14, 2.05), Vector3(0, 2.02, -0.25), body_mat)
    for x in [-0.86, 0.86]:
        _make_visual_box(car, "WindowPillar", Vector3(0.12, 0.82, 0.14), Vector3(x, 1.48, -0.25), body_mat)
    _make_visual_box(car, "Dashboard", Vector3(1.9, 0.22, 0.55), Vector3(0, 1.02, -0.72), body_mat)
    _make_visual_box(car, "Hood", Vector3(2.0, 0.25, 1.2), Vector3(0, 1.0, -1.45), body_mat)
    for x in [-1.12, 1.12]:
        for z in [-1.35, 1.35]:
            var wheel := _make_visual_box(car, "Wheel", Vector3(0.35, 0.75, 0.75), Vector3(x, 0.38, z), rubber)
            wheel.rotation.z = PI / 2.0
    # Driver-side door pivots from its front edge and opens outward.
    var door_hinge := Node3D.new()
    door_hinge.name = "DriverDoorHinge"
    door_hinge.position = Vector3(-1.05, 1.0, -0.72)
    car.add_child(door_hinge)
    _make_visual_box(door_hinge, "DriverDoor", Vector3(0.12, 1.2, 1.45), Vector3(0, 0, 0.72), body_mat)
    _make_visual_box(door_hinge, "DoorHandle", Vector3(0.08, 0.08, 0.22), Vector3(-0.08, 0.1, 0.2), glass)
    var door_interact := _make_interaction(car, "CarDoorInteraction", Vector3(-1.5, 1.0, -0.1), "car_door", "OPEN DRIVER DOOR")
    door_interact.set_meta("opened", false)
    var entry_interact := _make_interaction(car, "CarEntryInteraction", Vector3(-0.48, 1.0, 0.15), "car_entry", "OPEN DRIVER DOOR")
    entry_interact.set_meta("opened", false)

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
        if absf(x) < 25.0 and z > -66.0 and z < 40.0:
            continue
        if absf(x) < 5.0 and z > -38.0 and z < 25.0:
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
    var homes: Array[Vector2] = [Vector2(-13, -37), Vector2(0, -38), Vector2(13, -37), Vector2(-12, -55), Vector2(12, -55)]
    for i in range(homes.size()):
        _build_house(Vector3(homes[i].x, 0, homes[i].y), i)
    var post := _make_solid_box(self, "VillageSignPost", Vector3(0.16, 2, 0.16), Vector3(0, 1, -29), _material(Color(0.20, 0.12, 0.07)))
    _make_visual_box(post, "VillageSign", Vector3(2.2, 0.8, 0.12), Vector3(0, 0.55, 0.12), _material(Color(0.24, 0.16, 0.09)))

func _build_house(center: Vector3, index: int) -> void:
    var house := Node3D.new()
    house.name = "VillageHouse_%d" % index
    house.position = center
    add_child(house)
    var wall := _material(Color(0.28, 0.25, 0.20) if index % 2 == 0 else Color(0.25, 0.27, 0.25))
    var roof := _material(Color(0.075, 0.085, 0.09))
    var wood := _material(Color(0.17, 0.11, 0.07))
    _make_solid_box(house, "LeftWall", Vector3(0.25, 3, 6), Vector3(-2.9, 1.5, 0), wall)
    _make_solid_box(house, "RightWall", Vector3(0.25, 3, 6), Vector3(2.9, 1.5, 0), wall)
    _make_solid_box(house, "BackWall", Vector3(6, 3, 0.25), Vector3(0, 1.5, -2.9), wall)
    _make_solid_box(house, "FrontLeftWall", Vector3(2, 3, 0.25), Vector3(-1.95, 1.5, 2.9), wall)
    _make_solid_box(house, "FrontRightWall", Vector3(2, 3, 0.25), Vector3(1.95, 1.5, 2.9), wall)
    var left_roof := _make_visual_box(house, "LeftRoof", Vector3(3.7, 0.28, 6.7), Vector3(-1.55, 3.05, 0), roof)
    left_roof.rotation.z = 0.48
    var right_roof := _make_visual_box(house, "RightRoof", Vector3(3.7, 0.28, 6.7), Vector3(1.55, 3.05, 0), roof)
    right_roof.rotation.z = -0.48
    _make_visual_box(house, "Door", Vector3(1.25, 2.35, 0.12), Vector3(0, 1.17, 2.78), wood)
    _make_visual_box(house, "WindowLeft", Vector3(0.85, 0.85, 0.08), Vector3(-1.75, 1.85, 2.73), _material(Color(0.34, 0.42, 0.44)))
    _make_visual_box(house, "WindowRight", Vector3(0.85, 0.85, 0.08), Vector3(1.75, 1.85, 2.73), _material(Color(0.34, 0.42, 0.44)))

func _spawn_pickup(item_type: String, display_name: String, pos: Vector3) -> void:
    var pickup := Area3D.new()
    pickup.name = "Pickup_" + item_type
    pickup.position = pos
    pickup.collision_layer = 2
    pickup.collision_mask = 0
    pickup.set_meta("pickup_type", item_type)
    pickup.set_meta("display_name", display_name)
    add_child(pickup)
    var collision := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 1.0
    collision.shape = shape
    pickup.add_child(collision)
    var item := MeshInstance3D.new()
    if item_type == "flashlight":
        var cylinder := CylinderMesh.new()
        cylinder.top_radius = 0.055
        cylinder.bottom_radius = 0.055
        cylinder.height = 0.48
        item.mesh = cylinder
        item.rotation.z = PI / 2.0
        item.material_override = _material(Color(0.12, 0.13, 0.14), 0.45)
    else:
        var map_mesh := BoxMesh.new()
        map_mesh.size = Vector3(0.52, 0.055, 0.38)
        item.mesh = map_mesh
        item.material_override = _material(Color(0.72, 0.66, 0.48))
    pickup.add_child(item)
