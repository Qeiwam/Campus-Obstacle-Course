extends RefCounted

const Stats = preload("res://game/core/player_stats.gd")
const Clock = preload("res://game/core/time_manager.gd")
const Quests = preload("res://game/quests/quest_manager.gd")
const People = preload("res://game/npc/people.gd")
const ORDERS = [
    ["customer","图书馆正门 · 蓝衣同学","一杯冰豆花","林同学","救命，复习到忘了吃饭！"],
    ["dorm_drop","学生公寓 7 栋 · 值班室","香菇鸡腿饭","宿管孙姨","来得正好，趁热吃。"],
    ["sports_drop","体育场南入口 · 球队替补席","两份牛肉面","体育委员","训练结束刚好开饭，谢谢啦！"]
]
signal reward(title: String, details: String)
signal message(line: String)
var stats := Stats.new()
var quests := Quests.new()
var npc := People.new()
var clock
var items := {}
var today := {}
var last_day := 1
var observed_time := 0.0
var ledger := []
var order_number := 0

func _init(campus_clock) -> void:
    clock = campus_clock
    last_day = clock.day
    observed_time = clock.minute
    quests.failed.connect(_failed)

func snapshot() -> Dictionary:
    return {"stats":stats.values.duplicate(),"time":clock.snapshot(),"quests":quests.snapshot(),
        "npc":npc.snapshot(),"items":items.duplicate(true),"today":today.duplicate(true),
        "ledger":ledger.duplicate(true),"order":order_number,"minutes":stats.minutes}

func restore(data: Dictionary) -> void:
    clock.restore(data.time)
    stats.restore(data.stats)
    stats.minutes = clampf(float(data.get("minutes",0)),0.0,30.0)
    quests.restore(data.quests)
    npc.restore(data.npc)
    items = data.items.duplicate(true)
    today = data.get("today",{}).duplicate(true)
    ledger = data.get("ledger",[]).duplicate(true)
    order_number = maxi(0,int(data.get("order",0)))
    observed_time = clock.minute
    last_day = clock.day

func update_clock() -> bool:
    var tomorrow: bool = last_day!=clock.day
    if tomorrow:
        last_day = clock.day
        observed_time = clock.minute
        today.clear()
        quests.new_day()
        # An in-hand order uses real exploration seconds, even across midnight.
        # Only sleeping explicitly winds down today's open food errands.
    else:
        stats.live_for(maxf(0.0,clock.minute-observed_time))
        observed_time = clock.minute
    if clock.minute>=1020 and not today.has("sunset"):
        today.sunset = true
        message.emit("林晓 · 晚上来后街拍亮灯的夜市吧！")
    return tomorrow

func _failed(id: String, line: String) -> void:
    if id=="delivery":
        items.erase("parcel")
    message.emit(line)

func abandon(id: String) -> void:
    if not quests.cancel(id):
        return
    if id=="delivery":
        items.erase("parcel")
    if id=="errand" and items.has("chicken"):
        items.erase("chicken")
        stats.apply({"money":12})
        message.emit("已退回鸡腿饭和 12 元垫付款。")
    else:
        message.emit("已放下任务，想继续时可重新接取。")

# A single gate for milestone rewards. A stale completion, even after retry, has no effect.
func settle(id: String,ticket: int,extra := {},title := "",note := "") -> bool:
    if id not in quests.catalog:
        return false
    var definition: Dictionary = quests.catalog[id]
    var change: Dictionary = definition.rewards.duplicate()
    for key in extra:
        change[key] = change.get(key,0)+int(extra[key])
    if not stats.affordable(change) or not quests.finish(id,ticket):
        return false
    var actual := stats.apply(change)
    var caption: String = definition.name if title=="" else title
    var details := Stats.describe(actual)
    if note!="":
        details += ("\n" if not details.is_empty() else "")+note
    ledger.push_front({"day":clock.day,"time":clock.stamp(),"name":caption,"details":details})
    ledger.resize(mini(ledger.size(),12))
    reward.emit(caption,details)
    return true

func once(id: String,extra := {},title := "",note := "") -> bool:
    if not quests.active(id):
        quests.begin(id,{},false)
    return settle(id,quests.tasks[id].ticket,extra,title,note)

func ask_roommate(tip: int) -> void:
    if not quests.can_start("errand"): return
    if tip<0:
        today.declined = true
        npc.remember("wei","好吧，我再想想办法。")
        message.emit("张伟 · 好吧，我再想想办法。")
    elif quests.begin("errand",{"tip":tip})>0:
        today.erase("declined")
        npc.remember("wei","跑腿费没问题，等你回来！" if tip else "够意思！鸡腿饭的钱我当面给。")
        message.emit("张伟 · "+npc.history.wei.back())

func packing() -> bool:
    return quests.active("errand") and quests.tasks.errand.progress==0

func serve_meal(ticket: int, food: Dictionary, ratio: float, grade: String, reply: String) -> bool:
    ratio=clampf(ratio,0.0,1.0)
    var pack := packing()
    var cost: int = food.price+(12 if pack else 0)
    var delta := {"money":-cost,"hunger":maxi(1,roundi(food.hunger*ratio)),
        "energy":roundi(12*ratio),"mood":roundi(food.mood*ratio)-(3 if ratio<.4 else 0)}
    var extra := "已打包鸡腿饭 · 回宿舍找张伟" if pack else "刘姨 · "+reply
    if not settle("meal",ticket,delta,"%s  ·  %s  %d%%" % [food.name,grade,roundi(ratio*100)],extra):
        return false
    npc.remember("aunt",reply,1)
    today.meal = food.name
    if pack:
        items.chicken = true
        quests.step("errand")
        quests.track("errand")
    return true

func give_meal() -> bool:
    var row: Dictionary = quests.tasks.errand
    if not items.has("chicken") or not quests.active("errand"):
        return false
    var gain := 5 if row.data.tip==2 else 8
    if not settle("errand",row.ticket,{"money":row.data.tip},"鸡腿饭送到了","张伟好感 +%d  ·  明早我来叫你！" % gain):
        return false
    items.erase("chicken")
    npc.remember("wei","饭还热着！明早我来叫你。",gain)
    return true

func order() -> Dictionary:
    var list: Array = ORDERS[order_number%ORDERS.size()]
    return {"destination":list[0],"address":list[1],"food":list[2],"person":list[3],"thanks":list[4],
        "code":"%03d" % (301+order_number%699)}

func accept_order() -> bool:
    var data := order()
    if quests.begin("delivery",data)<=0:
        return false
    order_number+=1
    message.emit("接单成功 · 取餐号 "+data.code+"，取餐后开始计时")
    return true

func pickup() -> bool:
    if not quests.step("delivery"):
        return false
    items.parcel = quests.tasks.delivery.data.food
    quests.track("delivery")
    npc.remember("vendor",npc.greeting("vendor",clock.minute),1)
    message.emit("已取餐 · 65 秒内送到"+quests.tasks.delivery.data.address)
    return true

func deliver(point: String) -> bool:
    var row: Dictionary = quests.tasks.delivery
    if not items.has("parcel") or not quests.active("delivery") or row.data.destination!=point:
        return false
    var bonus := clampi(floori(row.remaining/6.0),0,10)
    if not settle("delivery",row.ticket,{"money":bonus},"订单 "+row.data.code+" · 准时送达",row.data.person+" · "+row.data.thanks):
        return false
    items.erase("parcel")
    return true
