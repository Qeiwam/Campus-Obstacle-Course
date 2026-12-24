extends RefCounted

const Stats = preload("res://game/core/player_stats.gd")
const Places = preload("res://game/places.gd")
const Clock = preload("res://game/core/time_manager.gd")
const INK = Color("183b39")
const PALE = Color("fffaf0")
const TEAL = Color("0a7563")
const MINT = Color("c4efda")
const GRAY = Color("476661")
const ORANGE = Color("b4462d")
const PAGES = {"home":"校 园 通","chat":"室友群","jobs":"兼职中心","tasks":"我的任务",
    "profile":"个人档案","schedule":"今日课表","history":"校园足迹"}
var app
var ui
var sim
var q
var panel
var page := "home"

func open(game,tab := "home") -> void:
    app=game
    ui=app.ui
    sim=app.sim
    q=sim.quests
    page=tab
    app.mouse(true)
    ui.clear_screen("phone")
    var border=ui.panel(ui.overlay,817,22,425,676,Color("122931"),41,12)
    panel=ui.panel(border,9,9,407,658,PALE,34)
    ui.panel(panel,0,0,407,110,INK,32)
    ui.panel(panel,0,63,407,47,INK,0)
    ui.panel(panel,156,11,95,12,Color("0c2324"),9)
    line(sim.clock.stamp(),26,7,120,16,MINT,true)
    line(sim.clock.weekday(),333,7,61,15,MINT,true)
    if tab!="home": btn("phone:home","‹",17,50,44,42,3,24)
    line(PAGES[tab],28 if tab=="home" else 75,54,248,23,PALE,true)
    btn("back","×",344,50,42,42,3,23)
    match tab:
        "home": home()
        "chat": chat()
        "tasks": tasks()
        "profile": profile()
        "jobs": jobs()
        "schedule": schedule()
        "history": journal()
    line("Tab  收起手机     ·     Esc  返回",84,606,300,14,GRAY)
    ui.panel(panel,139,641,126,5,INK,3)

func line(s: String,x: int,y: int,w: int,sz := 17,c := INK,strong := false) -> void:
    ui.txt(panel,s,x,y,w,33,sz,c,strong)

func body(s: String,y: int,h: int) -> void:
    var p=ui.paragraph(panel,s,26,y,355,h,17,INK)
    p.vertical_alignment=VERTICAL_ALIGNMENT_TOP

func btn(code: String,s: String,x: int,y: int,w: int,h := 48,kind := 0,px := 17) -> void:
    ui.button(panel,code,s,x,y,w,h,kind,px)

func home() -> void:
    line("第 %d 天   ·   %s" % [sim.clock.day,sim.clock.period()],24,126,206,17,TEAL,true)
    line("¥ %d" % sim.stats.values.money,287,126,105,19,TEAL,true)
    var msg := "帮我带份鸡腿饭呗！"
    if q.active("errand"): msg="回来记得喊我。"
    elif sim.npc.friends.wei>=5: msg="今天换我叫你起床！"
    elif sim.today.has("declined"): msg="好吧，我再想想办法。"
    btn("phone:chat","张伟    "+msg,22,175,364,68,1,17)
    btn("activity","班级群    早八展示 · 3 号楼 101",22,251,364,58,0)
    var rows := [["tasks","我的任务"],["jobs","兼职中心"],["map","校园地图"],
        ["profile","个人属性"],["schedule","课程表"],["history","校园足迹"]]
    for i in rows.size():
        var action: String=rows[i][0]
        btn(action if action=="map" else "phone:"+action,rows[i][1],22+(i%2)*186,333+floori(i/2.0)*68,178,57,2 if i==1 else 0)
    line("接下来    "+sim.clock.next_class(),24,548,361,15,GRAY)

func chat() -> void:
    line("张伟    /    室友    好感 %d" % sim.npc.friends.wei,24,131,350,17,TEAL,true)
    var greeting: String=sim.npc.greeting("wei",sim.clock.minute)
    var quote := "兄弟，你去嘉会园吗？帮我带份鸡腿饭，12 元，回来我转你。"
    if q.active("errand") or sim.today.has("declined") or q.status("errand")==q.COMPLETED:
        quote=sim.npc.history.wei.back() if sim.npc.history.wei.size() else greeting
    ui.panel(panel,21,183,365,175,Color("e0f2e6"),17)
    var bubble=ui.paragraph(panel,greeting+"\n\n"+quote,38,194,329,156,17,INK)
    bubble.vertical_alignment=VERTICAL_ALIGNMENT_TOP
    if q.active("errand"):
        var row: Dictionary=q.tasks.errand
        body(("打饭时会多扣 12 元，送回时返还。" if row.progress==0 else "已经打包好了，把饭交到张伟手里。")+"\n跑腿费  %d 元" % row.data.tip,383,99)
        btn("follow:errand","跟随带饭路线",24,486,359,49,1)
        btn("drop:errand","取消带饭",24,546,359,49)
    elif q.can_start("errand"):
        btn("wei:0","没问题，包在我身上。",24,389,359,54,1)
        btn("wei:2","加两块跑腿费。",24,456,359,54)
        btn("wei:-1","自己去，我也没起床。",24,523,359,54)
    else:
        body("饭已送到。张伟还想跟你聊聊明早的事。",393,83)
        btn("nav:roommate","回宿舍找张伟",24,500,359,53,1)

func jobs() -> void:
    var active: bool=q.active("delivery")
    var row: Dictionary=q.tasks.delivery
    var order: Dictionary=row.data if active else sim.order()
    line("校内订单   #"+order.code,24,135,344,18,TEAL,true)
    line(order.food,24,189,355,25,INK,true)
    ui.panel(panel,23,245,360,110,Color("e0f2e6"),16)
    line("取    嘉会园外侧取餐柜",40,261,323,17,TEAL,true)
    line("送    "+order.address,40,301,332,17,INK,true)
    var info := "取餐后 65 秒内送达，基础报酬 16 元。\n每提前 6 秒多得 1 元，最多加 10 元。"
    if active and row.progress==1: info="已取餐   ·   剩余 %.1f 秒\n手机、地图和对话期间暂停个人计时。" % row.remaining
    if not active and row.state==q.FAILED: info="上一单超时了，重新接一单吧。\n取餐后 65 秒内送达，可得 16 至 26 元。"
    body(info,379,93)
    if active:
        btn("follow:delivery","继续配送导航",24,480,359,48,1)
        btn("drop:delivery","取消订单",24,539,359,48)
    else:
        btn("order","接单    ·    去取餐",24,487,359,56,2,19)

func tasks() -> void:
    var y := 127
    for id in q.tasks:
        if not q.active(id): continue
        var row: Dictionary=q.tasks[id]
        var title: String=q.catalog[id].name
        var target: String=q.objective(id)[1]
        if id=="lesson": target=app.session.lesson.goal(app.session.my_id)[1]
        line(("◆ " if id==q.tracked else "")+title,24,y,213,17,TEAL,true)
        btn("follow:"+id,"导航",234,y,68,34,1,15)
        btn("drop:"+id,"放下",310,y,68,34,0,15)
        line(target,25,y+35,360,15,GRAY)
        y+=77
    if y==127:
        line("现在没有接取任务。",25,139,352,19,INK,true)
        body("你可以接下张伟的委托、打开班群报名，也能在校园里直接走到活动地点。",196,117)
        y=332
    if y<475:
        btn("map","去地图挑活动",24,y+8,359,47,0)
        btn("phone:jobs","查看校园跑腿",24,y+65,359,47,2)
    line("完成记录见「校园足迹」",25,566,356,15,GRAY)

func profile() -> void:
    var stats: Dictionary=sim.stats.values
    line("课程进度    %d / 100" % stats.course,24,129,350,20,TEAL,true)
    ui.panel(panel,24,177,356,10,Color("c8ded6"),5)
    if stats.course: ui.panel(panel,24,177,3.56*stats.course,10,TEAL,5)
    line("每满 100 自动获得 2 学分",24,193,350,15,GRAY)
    var i := 0
    for k in Stats.LABELS:
        if k=="course": continue
        var x := 24+(i%2)*185
        var y := 246+floori(i/2.0)*48
        line(Stats.LABELS[k],x,y,95,17,GRAY)
        line(str(stats[k]),x+80,y,92,19,INK,true)
        i+=1
    line("张伟好感   %d    刘姨好感   %d" % [sim.npc.friends.wei,sim.npc.friends.aunt],24,503,359,16,TEAL,true)
    var pack := PackedStringArray()
    if sim.items.has("chicken"): pack.append("鸡腿饭")
    if sim.items.has("parcel"): pack.append(sim.items.parcel)
    if app.session.lesson.drive==app.session.my_id: pack.append("U 盘")
    line("背包     "+("、".join(pack) if pack.size() else "空"),24,552,355,16,INK)

func schedule() -> void:
    for i in Clock.TIMETABLE.size():
        var event: Array=Clock.TIMETABLE[i]
        var t: int=event[0]
        var y := 137+i*49
        line("%02d:%02d" % [t/60,t%60],29,y,76,17,TEAL,true)
        line(event[1],105,y,275,17,INK)
    line("课表仅供参考，活动先后由你决定。",25,551,360,15,GRAY)

func journal() -> void:
    if sim.ledger.is_empty():
        body("吃过的饭、完成的活动和获得的奖励，都会记在这里。",147,112)
    else:
        for i in mini(5,sim.ledger.size()):
            var row: Dictionary=sim.ledger[i]
            var y := 129+i*94
            line("第 %d 天  %s   %s" % [row.day,row.time,row.name],24,y,365,15,TEAL,true)
            var p=ui.paragraph(panel,row.details,24,y+31,357,56,14,GRAY)
            p.vertical_alignment=VERTICAL_ALIGNMENT_TOP
            p.max_lines_visible=2
