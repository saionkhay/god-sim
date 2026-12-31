extends Node3D

# 节日系统：不同节日小人有不同行为
const FESTIVAL_COLORS = {
    "春节": Color(1.0, 0.3, 0.2),   # 红色
    "万圣节": Color(1.0, 0.5, 0.0),  # 橙色
    "情人节": Color(1.0, 0.4, 0.7),  # 粉色
    "中秋节": Color(1.0, 0.9, 0.4),  # 黄色
    "圣诞节": Color(0.5, 0.9, 0.5),  # 绿色
}

func get_festival_color(festival_name: String) -> Color:
    return FESTIVAL_COLORS.get(festival_name, Color.WHITE)
