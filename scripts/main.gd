extends Node3D

# ============ 世界时间 ============
var current_hour: float = 8.0     # 24小时制
var current_day: int = 1
var current_season: String = "春"
var time_speed: float = 1.0       # 时间倍率

# ============ 人口统计 ============
var population: int = 0
var total_births: int = 0
var total_deaths: int = 0

# ============ 节日 ============
var active_festival: String = ""

# 节日表（按天数）
const FESTIVALS = {
    1: "春节",
    5: "情人节",
    10: "万圣节",
    15: "中秋节",
    20: "圣诞节",
}

@onready var villager_container = $VillagerContainer
@onready var house_container = $HouseContainer
@onready var weather_system = $WeatherSystem
@onready var time_label = null
@onready var pop_label = null

const VILLAGER_SCENE = preload("res://scenes/villager.tscn")

func _ready():
    randomize()
    _build_houses_container()
    _build_ui()
    # 初始 20 个小人
    spawn_villagers(20)

func _build_houses_container():
    if not has_node("HouseContainer"):
        var hc = Node3D.new()
        hc.name = "HouseContainer"
        add_child(hc)

func _process(delta):
    # 时间流动：1现实秒 = 10游戏分钟
    current_hour += delta * time_speed * 0.1667
    if current_hour >= 24:
        current_hour -= 24
        current_day += 1
        _check_festival()
        _check_season()
    _update_ui()

func _check_festival():
    if FESTIVALS.has(current_day):
        start_festival(FESTIVALS[current_day])

func _check_season():
    var day_mod = current_day % 40
    if day_mod < 10:
        current_season = "春"
    elif day_mod < 20:
        current_season = "夏"
    elif day_mod < 30:
        current_season = "秋"
    else:
        current_season = "冬"

func start_festival(name: String):
    active_festival = name
    var villagers = villager_container.get_children()
    for v in villagers:
        if v.has_method("celebrate"):
            v.celebrate(name)
    # 5游戏小时后节日结束
    await get_tree().create_timer(5.0 * 6.0 / time_speed).timeout
    active_festival = ""

# ============ 小人生成 ============
func spawn_villagers(count: int):
    for i in range(count):
        var pos = Vector3(randf_range(-60, 60), 1.0, randf_range(-60, 60))
        spawn_villager(pos, randi() % 30 + 18)

func spawn_villager(pos: Vector3, age: int = 0):
    var v = VILLAGER_SCENE.instantiate()
    v.position = pos
    if age > 0:
        v.age = age
    villager_container.add_child(v)
    population += 1

func on_villager_died(villager):
    population -= 1
    total_deaths += 1

func on_villager_born():
    total_births += 1

# ============ 重置世界 ============
func reset_world():
    for v in villager_container.get_children():
        v.queue_free()
    for h in house_container.get_children():
        h.queue_free()
    population = 0
    total_births = 0
    total_deaths = 0
    current_day = 1
    current_hour = 8.0
    active_festival = ""
    spawn_villagers(20)

# ============ UI 显示 ============
func _build_ui():
    var canvas = CanvasLayer.new()
    add_child(canvas)
    
    var info_panel = PanelContainer.new()
    info_panel.position = Vector2(20, 500)
    info_panel.custom_minimum_size = Vector2(220, 0)
    canvas.add_child(info_panel)
    
    var vbox = VBoxContainer.new()
    info_panel.add_child(vbox)
    
    time_label = Label.new()
    time_label.text = "第1天 08:00 春"
    vbox.add_child(time_label)
    
    pop_label = Label.new()
    pop_label.text = "人口: 20 | 生: 0 | 死: 0"
    vbox.add_child(pop_label)

func _update_ui():
    if time_label:
        var hour_int = int(current_hour)
        var min_int = int((current_hour - hour_int) * 60)
        time_label.text = "第%d天 %02d:%02d %s" % [current_day, hour_int, min_int, current_season]
        if active_festival != "":
            time_label.text += " 🎉" + active_festival
    if pop_label:
        pop_label.text = "人口: %d | 生: %d | 死: %d" % [population, total_births, total_deaths]
