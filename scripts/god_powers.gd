extends CanvasLayer

# ============ 神明控制面板 ============
var main_node: Node

func _ready():
    main_node = get_node("/root/Main")
    _build_ui()

func _build_ui():
    var panel = PanelContainer.new()
    panel.name = "GodPanel"
    panel.position = Vector2(20, 20)
    panel.custom_minimum_size = Vector2(200, 0)
    add_child(panel)
    
    var vbox = VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 5)
    panel.add_child(vbox)
    
    var title = Label.new()
    title.text = "⚡ 神明面板"
    title.add_theme_font_size_override("font_size", 20)
    vbox.add_child(title)
    
    _add_button(vbox, "🌧️ 下雨", func(): main_node.get_node("WeatherSystem").rain_on())
    _add_button(vbox, "☀️ 放晴", func(): main_node.get_node("WeatherSystem").rain_off())
    _add_button(vbox, "❄️ 下雪", func(): main_node.get_node("WeatherSystem").snow_on())
    _add_button(vbox, "💨 刮风", func(): main_node.get_node("WeatherSystem").wind_blow(Vector3(randf_range(-1,1), 0, randf_range(-1,1)), 5.0))
    _add_button(vbox, "⚡ 雷劈（点击地面）", _lightning_at_mouse)
    _add_button(vbox, "🌍 地震", func(): main_node.get_node("WeatherSystem").earthquake(2.0))
    _add_button(vbox, "☄️ 陨石（点击地面）", _meteor_at_mouse)
    _add_button(vbox, "🔥 毁灭世界", func(): main_node.get_node("WeatherSystem").apocalypse())
    _add_button(vbox, "👶 加10个小人", func(): main_node.spawn_villagers(10))
    _add_button(vbox, "🎄 过春节", func(): main_node.start_festival("春节"))
    _add_button(vbox, "🎃 过万圣节", func(): main_node.start_festival("万圣节"))
    _add_button(vbox, "❤️ 过情人节", func(): main_node.start_festival("情人节"))
    _add_button(vbox, "📈 时间快进", func(): main_node.time_speed *= 5)
    _add_button(vbox, "📉 时间正常", func(): main_node.time_speed = 1.0)
    _add_button(vbox, "🔄 重置世界", func(): main_node.reset_world())

func _add_button(parent, text, callback):
    var btn = Button.new()
    btn.text = text
    btn.pressed.connect(callback)
    parent.add_child(btn)

var _awaiting_click: String = ""

func _lightning_at_mouse():
    _awaiting_click = "lightning"

func _meteor_at_mouse():
    _awaiting_click = "meteor"

func _input(event):
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if _awaiting_click != "":
            var camera = main_node.get_node("Camera3D")
            var origin = camera.project_ray_origin(event.position)
            var dir = camera.project_ray_normal(event.position)
            var target = origin + dir * 100.0
            target.y = 0
            if _awaiting_click == "lightning":
                main_node.get_node("WeatherSystem").lightning_strike(target)
            elif _awaiting_click == "meteor":
                main_node.get_node("WeatherSystem").meteor_strike(target)
            _awaiting_click = ""
