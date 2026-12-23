extends VBoxContainer

# 活动名、路线、单人玩法、组队玩法、目标
const ACTIVITIES = [
    ["早八","宿舍7栋 → 3号教学楼","宿舍拿好 U 盘，核对新教室的门牌。插好盘，开启多媒体台并切到正确的投影信号源。","你带上 U 盘，室友先去新教室调投影。碰面可以交接 U 盘，没接任务的朋友随时能自由逛。","U 盘接入，投影就绪，参与者到齐后按 E 展示。迟到仍可完成，准时有额外评价。"],
    ["体测","2号体育场","在弯道守住节奏，观察体力条和每圈用时，决定何时开始最后冲刺。","约好目标配速，轮流领跑。在最后一圈给落后的同伴报时，所有人独立完成各自的圈数。","跑完挑战，比较每圈的速度波动。还可以重跑，挑战自己的最好成绩。"],
    ["期末考试","图书馆 → 5号教学楼","在图书馆分配有限的复习时间，补薄弱章节或做模拟题。第二天按自己的顺序答卷。","在图书馆轮流给对方出练习题，互讲难点。进考场后各自答题、独立交卷，考完再碰头。","完成个人试卷，看看昨晚的复习计划帮到了哪些题。"],
    ["综测","宿舍7栋","翻找相册、活动签到与作品，给经历配上相应的佐证，剔除重复记录。","一起回忆做过的活动，共享合影或海报，互相核对遗漏。各自决定要提交哪些经历。","按游戏里的虚构规则整理个人档案，缺少记录时可使用示例材料。"],
    ["答辩","图书馆 → 3号教学楼","从课程资料中挑出三页最重要的内容，在图书馆排练。上台后针对老师的疑问选择对应证据。","一人讲发现，一人展示图表。先轮流扮演老师提问，到教室后再分段讲解、相互补充。","在时间内说明问题、证据和建议。没做过考察也能使用老师提供的案例。"],
    ["课程考察","嘉会园","挑两个窗口，分别记录排队人数和出餐间隔，判断短队是否真的更快。","分头观察两个窗口，一人计时，另一人数队伍，再换岗验证。比较结论，选出午餐窗口。","完成一份等待时间对比，图表可以带到后续答辩。"],
    ["社团招新","求索广场","选一个摊位，摆放指引和体验道具。观察路人的反应，换个角度摆放试试。","有人负责布置摊位，有人到路口观察人流并指路。互换角色，看看哪里更吸引人。","让路过的同学完成一次体验，留下活动合影，供综测整理时使用。"],
    ["自由逛逛","后街夜市","沿校园路去后街，随时绕道食堂或操场。试着找一个喜欢的拍照角度。","各自挑条喜欢的路去后街，也可以临时去找队友。大家碰面后，挑个摊位拍一张合照。","没有必做目标，随时可以改道或结束散步。"],
]

var details := Label.new()
var team := CheckButton.new()
var selected := 0


func _ready() -> void:
    team.text = "预览组队分工"
    team.toggled.connect(_refresh)
    add_child(team)
    for index in range(ACTIVITIES.size()):
        var button := Button.new()
        button.text = ACTIVITIES[index][0]
        button.pressed.connect(_select.bind(index))
        add_child(button)
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(details)
    _select(0)


func _select(index: int) -> void:
    selected = index
    _refresh(team.button_pressed)


func _refresh(group: bool) -> void:
    var activity: Array = ACTIVITIES[selected]
    details.text = "%s\n\n%s\n\n%s" % [activity[1], activity[3 if group else 2], activity[4]]
