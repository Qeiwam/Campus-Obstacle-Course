extends "res://game/minigames/challenge.gd"

const Food = preload("res://game/data/dishes.gd")
const Art = preload("res://game/minigames/cafeteria/food_art.gd")
const Balance = preload("res://game/minigames/cafeteria/balance.gd")
const PANEL = Color("0f554c")
const REQUEST = Rect2(907,548,267,61)
var dishes := []
var selected := 0
var phase := "choose"
var balance
var intro := 0.0
var settling := 0.0
var input_push := 0.0
var money := 0
var packing := false
var greeting := ""
var queue := "A"
var intervals := [35,15]
var crumbs := []
var pieces := 48
var rejection := 0.0

func start_round(data: Dictionary) -> void:
    for i in Food.LIST.size():
        dishes.append(Food.get_item(i))
    balance = Balance.new(data.get("seed",-1))
    money = data.money
    packing = data.get("packing",false)
    greeting = data.greeting
    intervals = data.get("intervals",[35,15])
    queue = data.get("window","A")

func cost() -> int:
    return dishes[selected].price+(12 if packing else 0)

func choose() -> void:
    if cost()>money:
        rejection = 2.0
        sound.emit("miss")
        return
    phase = "balance"
    intro = 1.15
    sound.emit("click")
    lock_mouse(true)

func cell(i: int) -> Rect2:
    return Rect2(98+(i%4)*195,187+floori(i/4.0)*101,184,91)

func pointer(event: InputEvent) -> void:
    if phase=="balance" and event is InputEventMouseMotion:
        if intro<=0:
            input_push = clampf(input_push+event.screen_relative.x/95.0,-1,1)
        return
    if phase!="choose":
        return
    var pressed: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
    if pressed and REQUEST.has_point(event.position):
        choose()
    elif pressed and Rect2(1150,79,42,43).has_point(event.position):
        leave()
    elif pressed and Rect2(96,594,775,52).has_point(event.position):
        toggle_queue()
    elif event is InputEventMouseMotion or pressed:
        for i in dishes.size():
            if cell(i).has_point(event.position):
                if selected!=i:
                    sound.emit("hover")
                selected=i
                break

func toggle_queue() -> void:
    queue = "B" if queue=="A" else "A"
    sound.emit("click")

func command(code: Key) -> void:
    if phase!="choose":
        return
    match code:
        KEY_W,KEY_UP: selected = posmod(selected-4,16)
        KEY_S,KEY_DOWN: selected = posmod(selected+4,16)
        KEY_A,KEY_LEFT: selected = posmod(selected-1,16)
        KEY_D,KEY_RIGHT: selected = posmod(selected+1,16)
        KEY_E,KEY_ENTER,KEY_SPACE: choose()
        KEY_Q: toggle_queue()
        KEY_BACKSPACE: leave()
    rejection=0 if cost()<=money else rejection

func center() -> Vector2:
    return Vector2(640+sin(age*2.3)*18,355+sin(age*9.5)*3+minf(1,settling*2.7)*88)

func advance(dt: float) -> void:
    rejection -= dt
    if phase=="choose":
        return
    if intro>0:
        intro-=dt
        return
    if not balance.done:
        var push := 0.0
        if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): push -= 1
        if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): push += 1
        balance.tick(dt,push+input_push)
        input_push *= exp(-dt*6.2)
        while pieces>ceili(balance.remaining*48):
            pieces-=1
            var side := signf(balance.angle)
            crumbs.append([center()+Vector2(side*148,absf(balance.angle)*73),
                Vector2(side*randf_range(85,198),randf_range(2,86)),randf_range(-.5,.5)])
            if pieces%5==0:
                sound.emit("step")
    else:
        if settling==0:
            sound.emit("finish")
        settling+=dt
        if settling>=1.85:
            var grade: Array = balance.grade()
            var fast := queue==("A" if intervals[0]*2<intervals[1]*3 else "B")
            var dish: Dictionary = dishes[selected].duplicate()
            if fast: dish.mood += 2
            finish({"food":dish,"grade":grade[1],"ratio":balance.remaining,
                "reply":grade[2],"intervals":intervals,"queue":queue,"fast":fast})
            return
    for item in crumbs:
        item[1].y += 960*dt
        item[0] += item[1]*dt
        item[2] += dt*3.6

func paint() -> void:
    draw_rect(Rect2(0,0,1280,720),Color("142727a3"))
    if phase=="choose":
        menu()
    else:
        kitchen()

func menu() -> void:
    box(72,60,1136,600,Color("f7e8c8"),23)
    box(72,60,1136,111,PANEL,22)
    draw_rect(Rect2(72,124,1136,46),PANEL)
    Art.aunt(self,Vector2(141,104),.60)
    label("嘉会园    /    阿姨别抖了",197,79,521,29,WHITE,true)
    label("刘姨    "+greeting,198,124,630,17,MINT)
    label("校园卡     ¥ %d" % money,901,98,230,23,GOLD,true)
    box(1150,79,42,43,Color("ffffff20"),12)
    label("×",1150,82,42,27,WHITE,true,true)
    for i in dishes.size():
        var rect := cell(i)
        var x := rect.position.x
        var y := rect.position.y
        var pick := selected==i
        box(x,y,184,91,INK if pick else Color("fffaf0"),13)
        if pick: box(x+4,y+4,176,83,GOLD,10)
        var food: Dictionary = dishes[i]
        Art.plate(self,Vector2(x+42,y+43),.70,food)
        label(food.name,x+83,y+19,95,18,INK,true)
        label("¥ %d" % food.price,x+84,y+50,83,17,RED,true)
    box(889,187,303,437,Color("fffaf0"),15)
    var chosen: Dictionary = dishes[selected]
    label(chosen.rarity+"   /   "+str(chosen.grams)+" 克",900,203,281,15,PANEL,true,true)
    Art.plate(self,Vector2(1041,306),1.88,chosen)
    label(chosen.name,899,383,285,30,INK,true,true)
    label("饱腹 +%d     心情 +%d" % [chosen.hunger,chosen.mood],900,430,281,17,PANEL,true,true)
    label("实际恢复量取决于稳住了多少菜",900,463,281,15,INK,false,true)
    if rejection>0 or cost()>money:
        label("余额不足，可先去接配送订单",900,506,281,16,RED,true,true)
    elif packing:
        label("含张伟的鸡腿饭，代付 12 元",900,506,281,16,RED,true,true)
    else:
        label("挑战结束后扣款",900,506,281,15,INK,false,true)
    box(907,548,267,61,PANEL if money>=cost() else Color("827970"),12)
    label("E   选这份    ¥ %d" % cost(),907,564,267,21,WHITE,true,true)
    var word := "Q 换队    当前 %s 窗口      A  前方 2 人 × %d 秒      B  前方 3 人 × %d 秒" % [queue,intervals[0],intervals[1]]
    label(word,101,595,770,17,PANEL,true)
    label("选更快的队伍有心情加成，排队数据可以带去答辩。",101,624,767,14,INK)

func kitchen() -> void:
    box(91,45,1098,624,Color("c0ded0"),25)
    for i in 13:
        draw_line(Vector2(124+i*86,116),Vector2(124+i*86,498),Color("e7f2de"),3)
    for i in 5:
        draw_line(Vector2(92,143+i*70),Vector2(1188,143+i*70),Color("e7f2de"),3)
    box(92,45,1096,78,PANEL,23)
    draw_rect(Rect2(92,95,1096,28),PANEL)
    label("嘉会园   /   "+dishes[selected].name,126,68,440,24,CREAM,true)
    label("余量   %d%%" % roundi(balance.remaining*100),708,68,245,25,GOLD,true,true)
    label("%.1f s" % maxf(0,7-balance.time),962,65,187,29,WHITE,true,true)
    var hand := center()
    Art.aunt(self,Vector2(1023+balance.angle*14,230+3*sin(age*6)),1.22)
    for i in 5:
        box(117+i*82,276,69,130,Color("fff4d5"),9)
        box(117+i*82,269,69,22,ORANGE if i%2 else PANEL,7)
        box(120+i*82,309,63,80,Color("e6a051") if i%2 else Color("8eb080"),5)
        label(["盐","糖","醋","酱","油"][i],120+i*82,328,63,22,INK,true,true)
    draw_rect(Rect2(92,378,1096,257),Color("bd7341"))
    for j in 4:
        draw_rect(Rect2(92,385+j*53,1096,48),Color("dd9960"))
        for k in 6:
            var begin:=Vector2(121+k*179,398+j*53+(k%2)*12)
            draw_line(begin,begin+Vector2(90+j*9,0),Color("c98652"),2)
    draw_rect(Rect2(92,368,1096,16),Color("8e5036"))
    var dish: Dictionary = dishes[selected]
    box(402,433,476,135,Color("577a79"),39)
    box(402,424,476,135,Color("dde9e6"),37)
    box(420,442,440,98,Color("94b3b0"),30)
    Art.plate(self,Vector2(640,484),1.46,dish,clampf(settling*2.35-.2,0,1)*balance.remaining)
    var angle: float = balance.angle*.57+minf(1.0,settling*2.8)*.8
    var handle := hand+Vector2(266,-82).rotated(angle*.6)
    draw_line(Vector2(990,317),handle,Color("fff4dc"),46,true)
    draw_line(hand,handle,Color("4e6369"),27,true)
    draw_line(hand,handle,Color("e2f1ef"),15,true)
    draw_line(hand.lerp(handle,.62),handle,Color("874429"),32,true)
    oval(handle,Vector2(24,29),Color("ffbf86"),-.5)
    oval(hand,Vector2(173,41),Color("496969"),angle)
    oval(hand-Vector2(0,8),Vector2(173,39),Color("d4dfda"),angle)
    oval(hand-Vector2(0,10),Vector2(153,30),Color("8ba4ac"),angle)
    var drop := clampf(settling*2.8,0,1)
    for i in pieces:
        var step := float(i%12)
        var offset := Vector2(-122+step*21+balance.angle*18+sin(i*3.3)*10,-5-floori(i/12.0)*14+cos(i*.86)*9)
        var start := hand+offset.rotated(angle)
        var end := Vector2(640+cos(i*3.7)*48,479+sin(i*.63)*23)
        var p := start.lerp(end,drop*drop)
        if drop<.98:
            crumb(p,dish,i,angle)
    for i in crumbs.size():
        if crumbs[i][0].y<547:
            crumb(crumbs[i][0],dish,i,crumbs[i][2])
    box(92,572,1096,97,PANEL,21)
    draw_rect(Rect2(92,572,1096,28),PANEL)
    box(300,594,680,16,Color("ef8a58"),8)
    box(436,594,408,16,GOLD,7)
    box(583,593,114,18,Color("91eeb5"),7)
    var knob: float = 640+balance.angle*332
    draw_circle(Vector2(knob,602),15,INK)
    draw_circle(Vector2(knob,602),11,WHITE)
    label("A    向左",133,589,156,18,WHITE,true)
    label("向右    D",1014,589,152,18,WHITE,true)
    label("白点偏左就按 D，偏右就按 A    ·    也可以左右移鼠标，让白点留在绿色区域",138,629,1004,17,WHITE,false,true)
    if intro>0:
        box(464,162,352,66,INK,18)
        label("稳住锅铲，别洒了！",468,179,344,24,GOLD,true,true)
    elif settling>0:
        box(330,153,620,109,INK,18)
        label("%s   ·   %d%%" % [balance.grade()[1],roundi(balance.remaining*100)],340,168,600,28,GOLD,true,true)
        label("刘姨   "+balance.grade()[2],340,216,600,18,WHITE,false,true)

func crumb(p: Vector2,dish: Dictionary,i: int,rot: float) -> void:
    var c: Color = dish.color if i%3 else dish.garnish
    var dim := Vector2(16,11)
    if dish.shape in ["strips","noodles"]: dim=Vector2(21,6)
    if dish.shape=="rice": dim=Vector2(12,7)
    oval(p+Vector2.DOWN*4,dim,c.darkened(.23),rot)
    oval(p,dim,c,rot)
    oval(p+Vector2(-2,-4),dim*.37,c.lightened(.43),rot)
