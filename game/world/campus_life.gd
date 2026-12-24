extends RefCounted

const Student = preload("res://game/student.gd")
const Dorm = preload("res://game/world/dorm.gd")
const CREAM = Color("ffefd6")
const TEAL = Color("1a6c5d")
const ORANGE = Color("e76a43")
const GOLD = Color("ffbf4f")
const INK = Color("243c4c")
var teacher
var wei
var audience := []
var aunt
var eyebrows := []
var teacher_tag: Label3D
var debating := false
var reaction := 0
var move_time := 0.0
var laughter := 0.0

func person(w,x: float,z: float,index: int,yaw: float,seat := false):
    var p := Student.new()
    p.build(w,index,true)
    w.add_child(p)
    p.position=Vector3(x,0,z)
    p.model.rotation.y=yaw
    if seat:
        p.model.position.y=-.19
        for pair in p.legs:
            pair[0].rotation.x=1.48
            pair[1].rotation.x=-1.48
        for arm in p.arms:
            arm.rotation.x=1.12
    return p

func nameplate(w,p,caption: String) -> Label3D:
    var tag: Label3D = w.label(p.position.x,2.15,p.position.z,caption,.23,CREAM)
    tag.outline_size=11
    tag.outline_modulate=INK
    tag.alpha_cut=Label3D.ALPHA_CUT_DISABLED
    tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    tag.visibility_range_end=10
    return tag

func populate(w) -> void:
    Dorm.furnish(w)
    wei=person(w,14.25,46.08,2,0,true)
    nameplate(w,wei,"室友  张伟").position.y=1.99
    cafeteria(w)
    classroom(w)
    delivery(w)
    for i in 5:
        var seller=person(w,38+5*i,22.52,1+i,PI)
        seller.arms[1].rotation.x=.9
    for marker in [[-42,3.2,11],[10,3.2,38],[49,3.2,28],[42,3.2,28],[56,3.2,28],[-16,3.2,5],[11,3.2,-10],[-40,3.2,-9],[0,3.2,18]]:
        w.cycle.lantern(w,Vector3(marker[0],marker[1],marker[2]),9.0)

func cafeteria(w) -> void:
    for x in [-46.6,-41.4]:
        var cook=person(w,x,26.93,5,0)
        cook.piece(cook.head,"tube",Vector3(0,.27,.018),Vector3(.56,.24,.58),CREAM)
        cook.piece(cook.head,"ball",Vector3(0,.41,.018),Vector3(.67,.28,.71),Color.WHITE)
        cook.piece(cook.model,"box",Vector3(0,1,-.184),Vector3(.367,.51,.058),CREAM)
        if x< -44: aunt=cook
        for j in 5:
            var cx: float=x-1.35+.67*j
            w.b(cx,1.29,25.89,.47,.08,.42,CREAM)
            for k in 9:
                w.b(cx+sin(k*3.8)*.14,1.365+cos(k)*.024,25.89+cos(k)*.14,.11,.11,.12,[TEAL,ORANGE,GOLD][(j+k%2)%3],false,k*.44)
        var price := "红烧肉  ¥12       番茄炒蛋  ¥5" if x< -44 else "热干面  ¥6       包子  ¥3"
        w.b(x,.72,25.48,3.82,.58,.078,TEAL)
        w.label(x,.72,25.43,price,.195,CREAM,PI)
    for x in [-54.5,-50.8,-36.97,-33.7]:
        for z in [20.9,24.27,27.61]:
            w.desk(x,z,2.39)
            for s in [-.55,.55]:
                w.chair(x+s,z+.62)
            w.b(x-.55,.884,z,.59,.052,.41,Color("95bdbb"))
            w.cylinder(Vector3(x-.53,.976,z),.145,.135,CREAM)
        person(w,x-.55,24.89,roundi(absf(x)),0,true)
    w.indoor_light(Vector3(-43.75,3.56,26))
    w.label(-44,3.68,28.96,"光 盘 行 动    /    按 需 取 餐",.39,CREAM,PI)

func delivery(w) -> void:
    w.b(-36,.67,15.75,3.61,1.34,1.08,TEAL,true)
    w.b(-36,1.38,15.75,3.72,.09,1.14,CREAM)
    w.label(-36,.89,15.18,"校 园 跑 腿",.37,CREAM,PI)
    w.label(-36,.39,15.18,"取餐柜   01   /   02   /   03",.2,GOLD,PI)
    for k in 3:
        var x := -37.23+k*.589
        w.b(x,1.61,15.64,.451,.36,.45,GOLD)
        w.b(x,1.79,15.64,.47,.07,.47,CREAM)
        w.b(x,1.63,15.40,.29,.17,.012,ORANGE)
    var vendor=person(w,-34.8,16.66,1,0)
    nameplate(w,vendor,"取餐  周师傅")
    var visitor=person(w,5.85,-9.5,3,PI)
    nameplate(w,visitor,"林同学")
    visitor.arms[1].rotation.x=1.13
    visitor.piece(visitor.arms[1],"box",Vector3(0,-.46,.1),Vector3(.28,.41,.086),ORANGE)
    var matron=person(w,3.8,38.82,9,0)
    w.desk(3.8,39.6,2.0)
    nameplate(w,matron,"宿管  孙姨")
    var runner=person(w,42.5,5.51,4,PI)
    nameplate(w,runner,"体育委员")
    w.b(42.5,.398,4.53,3.03,.19,.64,CREAM,true)
    for k in [-1.17,1.17]:
        w.b(42.5+k,.16,4.53,.137,.32,.46,INK)
    w.part("ball",Vector3(43.4,.7,4.53),Vector3(.42,.42,.42),ORANGE)

func classroom(w) -> void:
    teacher=person(w,-39.7,-25.72,3,PI)
    teacher.scale=Vector3.ONE*1.11
    teacher_tag=nameplate(w,teacher,"答辩老师")
    teacher_tag.position.y=2.35
    teacher_tag.hide()
    for s in [-1.0,1.0]:
        var brow=teacher.piece(teacher.head,"box",Vector3(.10*s,.058,-.222),Vector3(.102,.015,.021),INK)
        eyebrows.append(brow)
        for direction in [-1,1]:
            teacher.piece(teacher.head,"box",Vector3(.098*s,-.012+.049*direction,-.245),Vector3(.157,.01,.012),INK)
            teacher.piece(teacher.head,"box",Vector3(.098*s+.075*direction,-.012,-.245),Vector3(.01,.106,.012),INK)
    teacher.piece(teacher.head,"box",Vector3(0,0,-.245),Vector3(.05,.011,.011),INK)
    teacher.piece(teacher.arms[1],"box",Vector3(0,-.47,-.12),Vector3(.37,.53,.041),CREAM)
    teacher.arms[1].rotation.x=1.24
    for seat in [[-43.6,-19.56],[-46.95,-19.56],[-36.4,-19.56],[-33.05,-19.56],[-42.5,-17.44],[-37.5,-17.44]]:
        audience.append(person(w,seat[0],seat[1],audience.size()+1,0,true))
    w.b(-40,4.12,-20.45,.091,.87,.09,INK)
    w.b(-40,3.64,-20.45,.81,.26,.56,CREAM)
    w.b(-39.81,3.64,-20.758,.22,.19,.111,INK)

func slide(w,data: Dictionary) -> void:
    if "slide" not in data: return
    debating=true
    teacher_tag.hide()
    w.display.material_override=w.material(TEAL)
    w.caption.position=Vector3(-39.76,2.64,-27.255)
    w.caption.pixel_size=.274/64.0
    w.caption.text=data.slide if data.mentor>=0 else "排队调查"
    if data.mentor<0: w.caption.position.x=-39.45
    reaction=data.reaction
    move_time=1.25
    if data.laugh: laughter=1.8
    var color: Color=[INK,Color("ac5842"),TEAL][maxi(0,data.mentor)]
    teacher.model.get_child(0).material_override=w.material(color)

func reset() -> void:
    debating=false
    teacher_tag.hide()
    move_time=0
    reaction=0
    laughter=0

func animate(t: float,delta: float) -> void:
    if not aunt: return
    aunt.arms[0].rotation.x=1.05+sin(t*2.4)*.45
    wei.head.rotation.y=sin(t*.63)*.32-.25
    wei.arms[1].rotation.x=1.08+sin(t*7)*.04
    move_time=maxf(0,move_time-delta)
    laughter=maxf(0,laughter-delta)
    var active := minf(1.0,move_time*3)
    teacher.head.rotation.x=sin(t*1.4)*.045+sin(t*10)*.088*active
    teacher.head.rotation.y=sin(t*.84)*.16+sin(t*8)*active*(.21 if reaction<0 else .01)
    teacher.arms[0].rotation.x=.06+active*(1.38+sin(t*5)*.41)
    teacher.mouth.scale.y=.015+active*(.015+.013*sin(24*t))
    for i in 2:
        eyebrows[i].rotation.z=signf(reaction)*(.25 if i==0 else -.25)
    for i in audience.size():
        audience[i].head.rotation.x=sin(t*1.8+i)*.08+sin(t*13+i)*laughter*.11
