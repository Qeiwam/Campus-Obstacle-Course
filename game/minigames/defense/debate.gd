extends RefCounted

const ScriptData = preload("res://game/dialogue/defense_data.gd")
const RATINGS = [
    [89,"优秀",{"course":10,"score":3,"mood":9,"study":3}],
    [75,"良好",{"course":5,"score":1,"mood":6,"study":2}],
    [60,"合格",{"mood":3,"study":1}],
    [40,"需要修改",{"mood":-1}],
    [0,"答辩失败",{"mood":-3}]
]
signal line_spoken(speaker: String, text: String)
var mentor := -1
var times: Array
var history := []
var question := ""
var previous := ""
var reaction := ""
var audience := ""
var approval := 36
var stress := 42
var choices := []
var lecture_note := false
var on_site := false
var score := 0
var delta := 0

func _init(data: Dictionary) -> void:
    times = data.get("intervals",[35,15])
    lecture_note = data.get("notes",false)
    on_site = data.get("observed",false)
    var skill: int = data.get("social",10)
    stress = clampi(42-int((skill-10)/2.0)-int(data.get("mood",80)/10.0),18,55)
    approval += (3 if on_site else 0)+(3 if lecture_note else 0)

func start(id: int) -> void:
    if mentor!=-1 or id<0 or id>=ScriptData.MENTORS.size():
        return
    mentor = id
    question = "预测排队时间有必要这么复杂吗？挑一条短队不就好了？"
    reaction = ScriptData.MENTORS[mentor][2]
    choices = ScriptData.options(0,times,previous)
    line_spoken.emit(teacher(),question)

func teacher() -> String:
    return ScriptData.MENTORS[mentor][0] if mentor>=0 else ""

func done() -> bool:
    return history.size()==4

func reply(index: int) -> void:
    if mentor<0 or done() or index<0 or index>=choices.size():
        return
    var row: Array = choices[index]
    line_spoken.emit("我",row[2])
    var key: String = row[0]
    history.append(key)
    var points: int = row[3]
    var nerves: int = row[4]
    audience = ""
    reaction = "老师翻了翻你的调查表。"
    if key=="joke":
        audience = "后排没忍住，笑出了声。"
        reaction = ["……说回调查本身。","哈哈，挺坦诚的。","那就多加两张图，记得放数据。"][mentor]
        points += [-6,2,10][mentor]
    elif key=="argue":
        reaction = ["有道理，证据呢？","很好，自己的判断很重要。","我上回就是被现炒窗口耽误的！"][mentor]
    elif key=="agree":
        reaction = "光点头可不算回答。"
    elif key in ["A","B"] and points>0:
        reaction = "这个例子确实能说明问题。" if previous=="argue" else "有了具体时间，同学们就好选了。"
        if mentor==0: points+=4
    elif key=="sample":
        reaction = "你补上了调查里最重要的一步。"
        if previous=="guess": points+=3
    elif key=="avoid" or key=="silent":
        audience = "前排同学悄悄指向计时表。"
        reaction = "老师放下了手中的笔。"
    if mentor==1:
        nerves-=4
        if points<0: points+=3
    elif mentor==0 and points<0:
        nerves+=5
    previous = key
    var before := approval
    approval = clampi(approval+points,0,100)
    delta = approval-before
    stress = clampi(stress+nerves,0,100)
    question = row[5]
    choices = ScriptData.options(history.size(),times,previous)
    line_spoken.emit(teacher(),question)
    if done():
        score = clampi(approval-maxi(0,stress-55)/3,0,100)

func result() -> Dictionary:
    if not done(): return {}
    for row in RATINGS:
        if score>=row[0]:
            return {"grade":row[1],"score":score,"teacher":teacher(),"passed":score>=60,
                "extra":row[2].duplicate(),"line":question,"answers":history.duplicate()}
    return {}
