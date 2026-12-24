extends RefCounted

signal spoken(id: String, line: String)
const PEOPLE = {
    "wei":{"name":"张伟","role":"室友","trait":"嘴硬心软","task":"errand",
        "schedule":[[0,"bed","还在补觉"],[450,"roommate","窝在桌边改作业"],[720,"roommate","在寝室等外卖"],[1140,"roommate","等你一起开黑"]]},
    "aunt":{"name":"刘姨","role":"食堂阿姨","trait":"热情","task":"meal",
        "schedule":[[0,"meal","值夜班"],[390,"meal","忙着卖早餐"],[640,"meal","刚起锅"],[990,"meal","准备晚饭"]]},
    "teacher":{"name":"陈老师","role":"任课老师","trait":"讲究证据","task":"defense",
        "schedule":[[0,"stage","整理课件"],[480,"stage","在 101 上课"],[820,"stage","听小组答辩"]]},
    "vendor":{"name":"周师傅","role":"取餐员","trait":"爽快","task":"delivery",
        "schedule":[[0,"pickup","整理订单"],[660,"pickup","午高峰出餐"],[1030,"pickup","准备晚餐订单"]]},
    "club":{"name":"林晓","role":"摄影社学姐","trait":"爱拍日落","task":"club",
        "schedule":[[0,"club","招新中"],[1020,"market","去后街采风"]]}
}
var friends := {}
var history := {}

func _init() -> void:
    for id in PEOPLE:
        friends[id] = 0
        history[id] = []

func snapshot() -> Dictionary:
    return {"friends":friends.duplicate(),"history":history.duplicate(true)}

func restore(data: Dictionary) -> void:
    for id in PEOPLE:
        friends[id] = clampi(int(data.get("friends",{}).get(id,0)),0,100)
        var lines = data.get("history",{}).get(id,[])
        if lines is Array:
            history[id] = lines.slice(-8)

func current(id: String, minute: float) -> Array:
    var result: Array = PEOPLE[id].schedule[0]
    for row in PEOPLE[id].schedule:
        if row[0]<=minute:
            result = row
    return result

func remember(id: String, line: String, gain := 0) -> void:
    if id not in PEOPLE:
        return
    friends[id] = clampi(friends[id]+gain,0,100)
    history[id].append(line)
    if history[id].size()>8:
        history[id].pop_front()
    spoken.emit(id,line)

func greeting(id: String, minute: float) -> String:
    match id:
        "wei":
            if friends.wei>=5 and minute<480:
                return "醒醒！上回你帮我带了饭，今天换我叫你。早八在 3 号楼！"
            if friends.wei>=5:
                return "鸡腿饭那回，多谢啦！下次奶茶算我的。"
            if minute>=1140:
                return "回来啦？我还以为你今晚住图书馆呢。"
            return "我的闹钟响了七遍，隔壁寝室先醒了。"
        "aunt":
            if friends.aunt>=3:
                return "老顾客又来啦？今天给你挑块大的。"
            return ["同学，吃点什么？","后面的同学往前站一站。","够不够？不够再加点。","这个菜今天刚炒出来。","同学，阿姨手没有抖啊。"].pick_random()
        "vendor":
            return "打包好了，路上慢点，汤别洒啦。"
        "club":
            return "太阳快落山了，去后街拍张灯亮起来的照片吧。" if minute>=1020 else "别只拍楼，照片里有同学才像大学。"
    return "别紧张，我们就聊聊你们的调查。"
