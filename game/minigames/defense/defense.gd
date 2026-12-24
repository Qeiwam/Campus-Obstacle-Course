extends "res://game/minigames/challenge.gd"

const Debate = preload("res://game/minigames/defense/debate.gd")
const ScriptData = preload("res://game/dialogue/defense_data.gd")
const DEEP = Color("10352ff7")
const SELECT = Color("ffe2a0")
const FADE = Color("12282b94")
const CONFIRM = Rect2(851,589,337,55)
var game
var selected := 0
var hover := -1
var reveal := 0.0
var cursor_moved := false
var previous_mouse := Vector2.ZERO

func start_round(data: Dictionary) -> void:
    game = Debate.new(data)
    game.line_spoken.connect(_line)
    previous_mouse = get_viewport().get_mouse_position()
    update_stage()

# Local dialogue emits its lines separately so a voice track can subscribe later.
func _line(speaker: String, text: String) -> void:
    if speaker!="我":
        sound.emit("click")
    stage_changed.emit({"speaker":speaker,"line":text})

func update_stage() -> void:
    var i := mini(game.history.size(),3)
    stage_changed.emit({"slide":ScriptData.SLIDES[i],"title":ScriptData.TITLES[i],
        "a":game.times[0],"b":game.times[1],"reaction":game.delta,
        "mentor":game.mentor,"laugh":game.previous=="joke","finished":game.done()})

func advance(dt: float) -> void:
    reveal = minf(1.0,reveal+dt*5.5)

func command(code: Key) -> void:
    if code==KEY_BACKSPACE and game.mentor<0:
        leave()
        return
    if game.done():
        if code in [KEY_ENTER,KEY_E,KEY_SPACE]: finish(game.result())
        return
    match code:
        KEY_UP,KEY_W: selected=posmod(selected-1,3)
        KEY_DOWN,KEY_S: selected=posmod(selected+1,3)
        KEY_1,KEY_2,KEY_3: choose(code-KEY_1)
        KEY_E,KEY_ENTER,KEY_SPACE: choose(selected)

func rect(i: int) -> Rect2:
    if game.mentor<0: return Rect2(668,284+i*101,548,88)
    return Rect2(460,469+i*68,762,60)

func pointer(event: InputEvent) -> void:
    var pressed: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
    if not (pressed or event is InputEventMouseMotion): return
    if game.done():
        if pressed and CONFIRM.has_point(event.position): finish(game.result())
        return
    if event.position!=previous_mouse: cursor_moved = true
    if not cursor_moved and not pressed: return
    hover=-1
    for i in 3:
        if rect(i).has_point(event.position):
            hover=i
            if selected!=i: sound.emit("hover")
            selected=i
            if pressed: choose(i)
            return

func choose(i: int) -> void:
    if game.done(): return
    if game.mentor<0:
        game.start(i)
    else:
        game.reply(i)
        if game.done():
            sound.emit("finish" if game.result().passed else "miss")
    update_stage()
    hover=-1
    selected=0
    reveal=0.0

func paint() -> void:
    if game.mentor<0:
        teachers()
        return
    var total := mini(game.history.size()+1,4)
    box(40,31,420,114,DEEP,20)
    label("课题答辩    /    第 %d 轮，共 4 轮" % total,61,44,369,18,WHITE,true)
    meter("认可",game.approval,76,MINT)
    meter("紧张",game.stress,105,GOLD)
    if game.delta:
        label("%+d" % game.delta,394,76,57,17,MINT if game.delta>0 else GOLD,true,true)
    box(830,31,398,114,DEEP,20)
    label("嘉会园排队记录    ·    "+("实地观察" if game.on_site else "课堂样本"),851,46,358,18,GOLD,true)
    for i in 2:
        label("%s 窗口     前方 %d 人     每份 %d 秒" % ["AB"[i],2+i,game.times[i]],852,78+i*26,355,16,WHITE)
    if game.audience!="":
        box(61,314,352,49,FADE,12)
        label(game.audience,67,326,340,17,WHITE,false,true)
    if game.done():
        summary_page()
        return
    var shift := (1.0-reveal)*12
    box(39,389+shift,1189,295,DEEP,22)
    label(game.teacher(),65,406+shift,116,24,GOLD,true)
    label(game.question,190,404+shift,1000,25,WHITE,true)
    label("「"+ScriptData.TITLES[total-1]+"」",60,481+shift,345,19,MINT,true)
    label(game.reaction,71,527+shift,363,17,WHITE)
    if game.lecture_note:
        label("笔记提示    观察、比较，再做结论",71,568+shift,354,16,GOLD)
    label("1 / 2 / 3 作答    ·    Esc 暂停",71,625+shift,354,16,MINT)
    for i in 3:
        var r := rect(i)
        var p := r.position+Vector2(0,shift)
        box(p.x,p.y,r.size.x,r.size.y,SELECT if selected==i else CREAM,12)
        box(p.x+12,p.y+13,39,34,INK if selected==i else Color("c3e8d7"),9)
        label(str(i+1),p.x+12,p.y+16,39,19,WHITE if selected==i else INK,true,true)
        label(game.choices[i][1],p.x+61,p.y+17,87,18,RED,true,true)
        label(game.choices[i][2],p.x+159,p.y+16,582,18,INK)

func meter(title: String, v: int, y: int, c: Color) -> void:
    label(title,62,y,49,16,WHITE)
    box(120,y+7,215,10,Color("32594f"),5)
    if v>0: box(120,y+7,2.15*v,10,c,5)
    label(str(v),342,y-2,52,18,c,true,true)

func teachers() -> void:
    box(628,63,613,597,DEEP,25)
    label("3 号楼 101     /     课程研究",669,99,512,18,MINT,true)
    label("食堂排队，哪队更快？",666,139,555,36,WHITE,true)
    label("选一位老师，回应四轮追问。",668,198,523,20,WHITE)
    var tips := "用自己的食堂记录开讲" if game.on_site else "没去过食堂？可以使用课堂样本"
    label(tips+("   ·   已带上自习笔记" if game.lecture_note else ""),668,237,540,17,GOLD)
    for i in 3:
        var p := rect(i).position
        var row: Array = ScriptData.MENTORS[i]
        box(p.x,p.y,548,88,SELECT if i==selected else CREAM,15)
        label("%d   %s" % [i+1,row[0]],p.x+15,p.y+12,142,21,INK,true)
        label(row[1],p.x+163,p.y+16,135,16,RED,true)
        label(row[2],p.x+17,p.y+48,519,17,INK)
    label("1 / 2 / 3 选择老师     ·     Esc 暂停并可退出",668,604,532,16,MINT)

func summary_page() -> void:
    var result: Dictionary = game.result()
    box(45,427,1190,255,DEEP,23)
    label("%d 分    ·    %s" % [result.score,result.grade],79,460,524,35,GOLD,true)
    label(result.teacher+"    "+game.question,79,527,1105,22,WHITE,true)
    var hint := "认可度达标，获得课程进度。" if result.passed else "还可以再来一次。对比等待时间，别忘了交代样本的局限。"
    if game.stress>55: hint += "   紧张过高，影响了最终得分。"
    label(hint,79,599,728,18,MINT)
    box(851,589,337,55,GOLD,14)
    label("E     结束答辩",851,602,337,21,INK,true,true)
