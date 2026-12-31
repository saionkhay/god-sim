extends Node3D

# ============ 天气状态 ============
var current_weather: String = "clear"
var wind_force: Vector3 = Vector3.ZERO

# ============ 节点引用 ============
@onready var rain_particles: GPUParticles3D = $RainParticles
@onready var sun: DirectionalLight3D = $"../Sun"
@onready var world_env: WorldEnvironment = $"../WorldEnvironment"
@onready var camera: Camera3D = $"../Camera3D"

# ============ 天气开关 ============
func rain_on():
    current_weather = "rain"
    rain_particles.emitting = true
    sun.light_energy = 0.3
    _darken_sky(Color(0.25, 0.25, 0.35))
    _notify_villagers_go_home()

func rain_off():
    current_weather = "clear"
    rain_particles.emitting = false
    sun.light_energy = 1.2
    _darken_sky(Color(0.6, 0.7, 0.85))

func snow_on():
    current_weather = "snow"
    rain_particles.emitting = true
    rain_particles.process_material.color = Color.WHITE
    sun.light_energy = 0.8
    _darken_sky(Color(0.7, 0.75, 0.85))

func wind_blow(direction: Vector3, force: float):
    wind_force = direction.normalized() * force
    var villagers = get_node("/root/Main/VillagerContainer").get_children()
    for v in villagers:
        if v.has_method("apply_wind"):
            v.apply_wind(wind_force)
    _camera_shake(force * 0.02)

func lightning_strike(pos: Vector3):
    var light = DirectionalLight3D.new()
    light.light_energy = 15.0
    light.light_color = Color(1, 1, 1)
    $"..".add_child(light)
    await get_tree().create_timer(0.3).timeout
    light.queue_free()
    var villagers = get_node("/root/Main/VillagerContainer").get_children()
    for v in villagers:
        if v.is_alive and v.position.distance_to(pos) < 6.0:
            v.die()

func earthquake(power: float):
    var villagers = get_node("/root/Main/VillagerContainer").get_children()
    for v in villagers:
        if v.is_alive:
            var push = Vector3(randf_range(-1,1), randf_range(3,8), randf_range(-1,1)) * power
            if v.has_method("apply_wind"):
                v.apply_wind(push)
            if randf() < power * 0.08:
                v.die()
    var houses = get_node("/root/Main/HouseContainer").get_children()
    for h in houses:
        if randf() < power * 0.3:
            h.queue_free()
    _camera_shake(power * 0.08)

func meteor_strike(pos: Vector3):
    # 从天而降的火球
    var meteor = RigidBody3D.new()
    var mesh_inst = MeshInstance3D.new()
    var sphere = SphereMesh.new()
    sphere.radius = 2.5
    sphere.height = 5.0
    mesh_inst.mesh = sphere
    var mat = StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.4, 0.1)
    mat.emission_enabled = true
    mat.emission = Color(1.0, 0.5, 0.0)
    mat.emission_energy_multiplier = 3.0
    mesh_inst.mesh.surface_set_material(0, mat)
    meteor.add_child(mesh_inst)
    var col = CollisionShape3D.new()
    var col_sphere = SphereShape3D.new()
    col_sphere.radius = 2.5
    col.shape = col_sphere
    meteor.add_child(col)
    meteor.position = pos + Vector3(0, 60, 0)
    meteor.mass = 100.0
    $"..".add_child(meteor)
    # 落地爆炸
    await get_tree().create_timer(2.0).timeout
    _explode_at(meteor.position)
    meteor.queue_free()

func _explode_at(pos: Vector3):
    # 爆炸：烧死附近小人 + 震倒房子
    var villagers = get_node("/root/Main/VillagerContainer").get_children()
    for v in villagers:
        if v.is_alive and v.position.distance_to(pos) < 15.0:
            v.die()
    var houses = get_node("/root/Main/HouseContainer").get_children()
    for h in houses:
        if h.position.distance_to(pos) < 12.0:
            h.queue_free()
    _camera_shake(0.5)

# ============ 毁灭世界 ============
func apocalypse():
    # 全屏红 + 陨石雨
    _darken_sky(Color(0.4, 0.05, 0.05))
    sun.light_energy = 0.1
    for i in range(20):
        var pos = Vector3(randf_range(-80, 80), 0, randf_range(-80, 80))
        meteor_strike(pos)
        await get_tree().create_timer(0.3).timeout
    # 清空所有小人
    await get_tree().create_timer(8.0).timeout
    var villagers = get_node("/root/Main/VillagerContainer").get_children()
    for v in villagers:
        if v.is_alive:
            v.die()

# ============ 辅助 ============
func _darken_sky(color: Color):
    var env = world_env.environment
    if env:
        env.background_color = color
        env.ambient_light_color = color

func _camera_shake(strength: float):
    var tween = create_tween()
    var orig = camera.position
    for i in range(6):
        var offset = Vector3(randf_range(-1,1), randf_range(-1,1), 0) * strength * 10
        tween.tween_property(camera, "position", orig + offset, 0.05)
    tween.tween_property(camera, "position", orig, 0.1)

func _notify_villagers_go_home():
    var villagers = get_node("/root/Main/VillagerContainer").get_children()
    for v in villagers:
        if v.has_method("flee_from"):
            v.flee_from(v.position)
