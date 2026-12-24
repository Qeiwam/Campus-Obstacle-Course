extends RefCounted

# Room time is owned by the host. A fresh morning allows 2 real minutes to reach class.
const WAKE := 450.0
const BELL := 480.0
const WEEK := ["周一","周二","周三","周四","周五","周六","周日"]
const TIMETABLE = [[450,"起床 · 宿舍早餐消息"],[480,"3 号楼 101 · 小组展示"],
    [600,"图书馆 · 自习与复习"],[720,"嘉会园 · 午餐高峰"],[840,"课堂答辩与校内配送"],
    [960,"求索广场 · 摄影社招新"],[1140,"后街夜市 · 晚间采风"],[1320,"回宿舍 · 和室友聊聊"]]
var day := 1
var minute := WAKE

func snapshot() -> Dictionary:
    return {"day":day,"minute":minute}

func restore(data: Dictionary) -> void:
    day = maxi(1,int(data.get("day",1)))
    minute = clampf(float(data.get("minute",WAKE)),0.0,1439.999)

func step(seconds: float) -> void:
    if seconds<=0:
        return
    var slow := minf(seconds,maxf(0.0,BELL-minute)*4.0)
    skip(slow*.25+(seconds-slow)*1.65)

func skip(minutes: float) -> void:
    minute += maxf(0,minutes)
    while minute>=1440:
        minute -= 1440
        day += 1

func sleep() -> void:
    day += 1
    minute = WAKE

func stamp() -> String:
    return "%02d:%02d" % [floori(minute/60.0),int(minute)%60]

func weekday() -> String:
    return WEEK[(day-1)%7]

func period() -> String:
    if minute<360 or minute>=1140: return "夜晚"
    if minute<660: return "上午"
    if minute<810: return "中午"
    if minute<1020: return "下午"
    return "傍晚"

func next_class() -> String:
    for item in TIMETABLE:
        if item[0]>minute:
            return "%02d:%02d   %s" % [floori(item[0]/60.0),item[0]%60,item[1]]
    return "明早 07:30   起床"
