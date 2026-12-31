extends CharacterBody3D

# ============ 基础属性 ============
var age: int = 18
var gender: String = "male"
var hp: float = 100.0
var hunger: float = 0.0
var energy: float = 100.0
var is_alive: bool = true
var is_pregnant: bool = false
var pregnancy_days: int = 0
var spouse: Node = null
var home: Node = null

# ============ 状态机 ============
enum State { IDLE, WANDER, BUILD_HOUSE, GO_HOME, SLEEP, MATE, FLEE, FESTIVAL }
var state: State = State.IDLE
var state_timer: float = 0.0
var target_pos: Vector3 = Vector3.ZERO

# ============ 移动 ============
const SPEED_WALK = 3.0
const SPEED_RUN = 6.0
var gravity: float = 9.8

# ============ 外观 ============
var body_color: Color = Color.BLUE
var wind_push: Vector3 = Vector3.ZERO

func _ready():
    gender = ["male", "female"][randi() % 2]
    body_color = Color(randf() * 0.6, randf() * 0.6, randf() * 0.8 + 0.2)
    _build_body()
    state = State.WANDER
    state_timer = randf() * 3.0

func _build_body():
    # 头
    var head = MeshInstance3D.new()
    var head_res = SphereMesh.new()
    head_res.radius = 0.28
    head_res.height = 0.56
    head.mesh = head_res
    head.position = Vector3(0, 1.5, 0)
    var head_mat = StandardMaterial3D.new()
    head_mat.albedo_color = Color(0.95, 0.85, 0.75)
    head.mesh.surface_set_material(0, head_mat)
    add_child(head)
    
    # 身体
    var body = MeshInstance3D.new()
    var body_res = CapsuleMesh.new()
    body_res.radius = 0.22
    body_res.height = 0.9
    body.mesh = body_res
    body.position = Vector3(0, 0.8, 0)
    var body_mat = StandardMaterial3D.new()
    body_mat.albedo_color = body_color
    body.mesh.surface_set_material(0, body_mat)
    add_child(body)
    
    # 腿
    for side in [-1, 1]:
        var leg = MeshInstance3D.new()
        var leg_res = CapsuleMesh.new()
        leg_res.radius = 0.09
        leg_res.height = 0.5
        leg.mesh = leg_res
        leg.position = Vector3(side * 0.14, 0.25, 0)
        var leg_mat = StandardMaterial3D.new()
        leg_mat.albedo_color = Color(0.3, 0.3, 0.4)
        leg.mesh.surface_set_material(0, leg_mat)
        add_child(leg)
    
    # 碰撞体
    var col = CollisionShape3D.new()
    var capsule = CapsuleShape3D.new()
    capsule.radius = 0.3
    capsule.height = 1.8
    col.shape = capsule
    col.position = Vector3(0, 0.9, 0)
    add_child(col)

func _physics_process(delta):
    if not is_alive:
        return
    _update_needs(delta)
    _state_machine(delta)
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0
    # 风力影响
    velocity += wind_push * delta
    wind_push = wind_push.lerp(Vector3.ZERO, delta * 2.0)
    move_and_slide()

func apply_wind(force: Vector3):
    wind_push = force

func _update_needs(delta):
    hunger += delta * 0.5
    energy -= delta * 0.3
    if hunger >= 100:
        hp -= delta * 8
    if hunger > 60 and state != State.MATE:
        hunger = max(0, hunger - delta * 15)
    if hp <= 0:
        die()
    if age > 80:
        hp -= delta * 3  # 老死

func _state_machine(delta):
    state_timer -= delta
    match state:
        State.IDLE:
            if state_timer <= 0:
                _pick_next_action()
        State.WANDER:
            _move_to(target_pos, SPEED_WALK)
            if position.distance_to(target_pos) < 1.5:
                state = State.IDLE
                state_timer = randf() * 2.0
        State.BUILD_HOUSE:
            if position.distance_to(target_pos) < 1.5:
                _create_house()
                state = State.IDLE
                state_timer = 2.0
            else:
                _move_to(target_pos, SPEED_WALK)
        State.GO_HOME:
            if home and is_instance_valid(home):
                _move_to(home.position, SPEED_WALK)
                if position.distance_to(home.position) < 2.5:
                    state = State.SLEEP
                    state_timer = 5.0
            else:
                home = null
                state = State.WANDER
        State.SLEEP:
            energy += delta * 15
            if energy >= 100 or state_timer <= 0:
                state = State.WANDER
                target_pos = position + Vector3(randf_range(-10,10), 0, randf_range(-10,10))
        State.MATE:
            _try_mate()
        State.FLEE:
            _move_to(target_pos, SPEED_RUN)
            if position.distance_to(target_pos) < 2.0:
                state = State.WANDER
        State.FESTIVAL:
            rotation.y += delta * 5.0
            body_color.h = fmod(body_color.h + delta * 0.2, 1.0)
            if state_timer <= 0:
                state = State.WANDER

func _pick_next_action():
    var main = get_node("/root/Main")
    var hour = main.current_hour
    
    # 节日优先
    if main.active_festival != "":
        state = State.FESTIVAL
        state_timer = 10.0
        return
    
    # 晚上回家
    if hour >= 21 or hour < 6:
        if home and is_instance_valid(home):
            state = State.GO_HOME
        else:
            target_pos = _find_build_spot()
            state = State.BUILD_HOUSE
        return
    
    # 怀孕检查
    if is_pregnant:
        pregnancy_days += 1
        if pregnancy_days >= 9:
            _give_birth()
        state = State.WANDER
        target_pos = position + Vector3(randf_range(-15,15), 0, randf_range(-15,15))
        return
    
    # 找对象
    if age >= 18 and spouse == null:
        var mate = _find_mate()
        if mate:
            spouse = mate
            mate.spouse = self
            state = State.MATE
            return
    
    # 有配偶且女性未怀孕→尝试怀孕
    if gender == "female" and spouse and is_instance_valid(spouse) and not is_pregnant and age >= 18 and age <= 45:
        if randf() < 0.1:
            is_pregnant = true
            pregnancy_days = 0
    
    # 没房→建房
    if home == null and age >= 18:
        target_pos = _find_build_spot()
        state = State.BUILD_HOUSE
        return
    
    # 闲逛
    target_pos = Vector3(randf_range(-80, 80), 0, randf_range(-80, 80))
    state = State.WANDER

func _move_to(pos: Vector3, speed: float):
    var dir = (pos - position)
    dir.y = 0
    if dir.length() > 0.1:
        dir = dir.normalized()
        velocity.x = dir.x * speed
        velocity.z = dir.z * speed
        var target_rot = atan2(dir.x, dir.z)
        rotation.y = lerp_angle(rotation.y, target_rot, 0.1)

func _find_build_spot():
    return Vector3(randf_range(-60, 60), 0, randf_range(-60, 60))

func _create_house():
    var main = get_node("/root/Main")
    var house_container = main.get_node("HouseContainer")
    var house = Node3D.new()
    
    # 房身
    var body = MeshInstance3D.new()
    var box = BoxMesh.new()
    box.size = Vector3(4, 3, 4)
    body.mesh = box
    body.position = Vector3(0, 1.5, 0)
    var body_mat = StandardMaterial3D.new()
    body_mat.albedo_color = Color(0.85, 0.65, 0.45)
    body.mesh.surface_set_material(0, body_mat)
    house.add_child(body)
    
    # 屋顶
    var roof = MeshInstance3D.new()
    var roof_mesh = PrismMesh.new()
    roof_mesh.size = Vector3(4.5, 2, 4.5)
    roof.mesh = roof_mesh
    roof.position = Vector3(0, 4, 0)
    var roof_mat = StandardMaterial3D.new()
    roof_mat.albedo_color = Color(0.7, 0.3, 0.2)
    roof.mesh.surface_set_material(0, roof_mat)
    house.add_child(roof)
    
    # 碰撞
    var col_body = StaticBody3D.new()
    var col = CollisionShape3D.new()
    var col_box = BoxShape3D.new()
    col_box.size = Vector3(4, 3, 4)
    col.shape = col_box
    col.position = Vector3(0, 1.5, 0)
    col_body.add_child(col)
    house.add_child(col_body)
    
    house.position = target_pos
    house_container.add_child(house)
    home = house

func _find_mate():
    var main = get_node("/root/Main")
    var villagers = main.get_node("VillagerContainer").get_children()
    for v in villagers:
        if v != self and v.is_alive and v.age >= 18 and v.gender == "female" and v.spouse == null and age >= 18 and age <= 50:
            if position.distance_to(v.position) < 40:
                return v
    return null

func _try_mate():
    if spouse and is_instance_valid(spouse):
        if position.distance_to(spouse.position) < 3.0:
            if gender == "female" and not is_pregnant:
                is_pregnant = true
                pregnancy_days = 0
            state = State.WANDER
            target_pos = position + Vector3(randf_range(-10,10), 0, randf_range(-10,10))
        else:
            _move_to(spouse.position, SPEED_WALK)
    else:
        spouse = null
        state = State.WANDER

func _give_birth():
    is_pregnant = false
    var main = get_node("/root/Main")
    var baby_pos = position + Vector3(randf_range(-1,1), 0.5, randf_range(-1,1))
    main.spawn_villager(baby_pos, 0)
    main.on_villager_born()

func flee_from(danger_pos: Vector3):
    var dir = (position - danger_pos)
    dir.y = 0
    if dir.length() < 0.1:
        dir = Vector3(randf_range(-1,1), 0, randf_range(-1,1))
    dir = dir.normalized() * 25
    target_pos = position + dir
    state = State.FLEE

func celebrate(festival_name: String):
    state = State.FESTIVAL
    state_timer = 15.0

func die():
    if not is_alive:
        return
    is_alive = false
    velocity = Vector3.ZERO
    rotation_degrees.x = 90
    var main = get_node("/root/Main")
    main.on_villager_died(self)
    var tween = create_tween()
    tween.tween_interval(2.0)
    tween.tween_callback(queue_free)
