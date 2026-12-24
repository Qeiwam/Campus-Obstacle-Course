extends RefCounted

# 世界 x 和 z 坐标也供平面地图、导航与房主判定使用。地面一单位为一米。
const SPAWN = Vector3(8, 0, 35.6)
const STAGE = Vector2(-40, -23.8)
const STAGE_RADIUS = 4.4
const CAMPUS_LIMIT = Vector2(74, 56)
const POINTS = {
    "usb": [Vector2(8, 32.7), "宿舍公共桌", 2.55],
    "console": [Vector2(-41.8, -24.4), "多媒体台", 2.65],
    "stage": [Vector2(-38.1, -24.0), "课堂展示", 2.7],
    "meal": [Vector2(-42, 14.5), "嘉会园", 4.2],
    "books": [Vector2(12, -21.7), "图书馆自习区", 3.8],
    "exam": [Vector2(-40, -34), "5 号楼 · 随堂测验", 3.3],
    "club": [Vector2(-15.5, 5.8), "求索广场 · 招新", 3.5],
    "track": [Vector2(49, 2), "2 号体育场", 3.2],
    "market": [Vector2(48, 28), "后街夜市", 4.2],
    "record": [Vector2(14, 38), "宿舍 7 栋 · 综测", 3.0]
}
const ROUTE = [
    Vector2(49, 2), Vector2(62.44, -3.56), Vector2(68, -17),
    Vector2(68, -24), Vector2(62.44, -37.44), Vector2(49, -43),
    Vector2(35.56, -37.44), Vector2(30, -24), Vector2(30, -17),
    Vector2(35.56, -3.56), Vector2(49, 2)
]

# 校园地图的八个入口。内容说明只显示已开放的玩法。
const MAP = [
    ["usb", "早八展示", "宿舍取盘，去 3 号教学楼 101 调投影、上台。"],
    ["meal", "食堂考察", "看排队人数与出餐间隔，选出等待时间短的窗口。"],
    ["books", "图书馆学习", "阅读书摘，整理一条调查思路，带到课堂。"],
    ["stage", "课堂答辩", "到讲台右侧答题，找出能支持结论的证据。"],
    ["exam", "期末测验", "在 5 号教学楼前独立完成三道复习题。"],
    ["track", "体测跑圈", "按顺序穿过光圈，合理分配冲刺体力。"],
    ["club", "社团招新", "帮摄影社选机位，去后街完成采风。"],
    ["record", "综测整理", "回宿舍选取这次游玩的成果，整理一份记录。"],
    ["market", "后街散步", "走到摊位前拍一张校园照片。"]
]

static func plane(v: Vector3) -> Vector2:
    return Vector2(v.x, v.z)

static func xyz(p: Vector2, h := 0.0) -> Vector3:
    return Vector3(p.x, h, p.y)

static func near(pos: Vector3, key: String, margin := 0.0) -> bool:
    if not POINTS.has(key):
        return false
    var spot: Array = POINTS[key]
    return plane(pos).distance_to(spot[0]) <= spot[2] + margin and absf(pos.y) < 2.4

static func nearest(pos: Vector3) -> String:
    var best := INF
    var chosen := ""
    for key in POINTS:
        var d := plane(pos).distance_to(POINTS[key][0])
        if d < best and near(pos, key):
            best = d
            chosen = key
    return chosen

static func in_stage(pos: Vector3) -> bool:
    return plane(pos).distance_to(STAGE) < STAGE_RADIUS and absf(pos.y) < 2.4

static func spawn(slot: int) -> Vector3:
    return SPAWN + Vector3(slot * 1.6, 0, 0)

static func area(pos: Vector2) -> String:
    if pos.x > 26:
        return "2 号体育场" if pos.y < 7 else "后街夜市"
    if pos.x < -28:
        if pos.y < -30:
            return "5 号教学楼"
        return "3 号教学楼" if pos.y < 2 else "嘉会园"
    if pos.y > 25:
        return "宿舍 7 栋"
    if pos.x > -4 and pos.y < -9:
        return "图书馆"
    return "求索广场" if pos.y < 9 else "校园步道"
