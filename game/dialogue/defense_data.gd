extends RefCounted

# Offline script. Each choice has an id, tone, sentence, approval, stress and the next line.
const MENTORS = [
    ["陈老师","严格","计时表带了吗？我只看有依据的结论。","慢慢来，先把样本和结论分开。"],
    ["周老师","温和","别紧张，从你自己的午饭说起就好。","能发现自己的不足，就有改进的机会。"],
    ["高老师","幽默","我在食堂排了半节课，你们可得救救我。","好，至少下一版不用我饿着肚子看。"]
]
const SLIDES = ["哪一队更快？","人数 × 间隔","一次就够吗？","下一步怎么做"]
const TITLES = ["问题提出","排队记录","调查方法","结论与局限"]
const OPENING = [
    ["agree","赞同","队伍短确实直观，我们的模型还可以精简。",4,-5,"那你想留下什么信息？用这一页的记录解释一下。"],
    ["argue","反驳","我不完全同意。现炒和打包的出餐速度差得很远。",10,5,"举个实例吧。看屏幕上的两个窗口，你会排哪一队？"],
    ["joke","幽默","再简单一点，我们小组的报告可能凑不够字数了。",0,-12,"字数先放一放。要是我现在下楼吃饭，该往哪边走？"]
]
const METHOD = [
    ["sample","实验","分早中晚各测几天，同时记录排队人数和实际等待时间。",16,3,"午高峰要是突然换了菜单，这个预测还可靠吗？"],
    ["opinion","观点","我常去这个窗口，个人体验跟这次观察差不多。",1,-3,"你可能刚好错过了人多的时候。你准备怎么补救？"],
    ["avoid","转移","我们的幻灯片做得挺好看的，要不先看下一页？",-11,12,"先不翻页。只测了一次，你愿意把这点写进结论吗？"]
]
const FINAL = [
    ["limit","承认不足","这次只能说明当时的情况。换菜单要重新估算，再给出等待区间。",15,-9,"把适用条件讲清楚了。这一句记得写进报告。"],
    ["insist","坚持","只要人数没变，换菜单或者换师傅都不影响结果。",-10,9,"菜单会影响出餐间隔，别把一次观察当成规律。"],
    ["silent","沉默","……（低头研究翻页笔）",-15,16,"翻页笔救不了场。下次把不确定的地方也说出来。"]
]

static func evidence(times: Array) -> Array:
    var a: int = times[0]*2
    var b: int = times[1]*3
    var rows := []
    for i in 2:
        var fast := a<b if i==0 else b<a
        var label := "A" if i==0 else "B"
        var answer := "A 约 %d 秒，B 约 %d 秒。我会选 %s 窗口。" % [a,b,label]
        rows.append([label,"数据",answer,19 if fast else -11,-6 if fast else 10,
            "算对了。只凭今天这一次记录，能给全校推荐吗？" if fast else
            "再比较一下总秒数。除了选错队，样本还可能有什么问题？"])
    rows.append(["guess","直觉","就排人少的那一队。毕竟，眼见为实。",-4,5,"人数不等于时长。怎样才能让你的结论更可信？"])
    return rows

static func options(index: int, times: Array, previous: String) -> Array:
    match index:
        0: return OPENING
        1: return evidence(times)
        2: return METHOD
        3:
            var choices := FINAL.duplicate(true)
            if previous=="avoid":
                choices[0][2] = "愿意。这只是一次观察，我会补测不同时间段，再改结论。"
            if previous=="opinion":
                choices[0][2] = "我会找不同年级的同学，分别计时，把个人偏好和等待时间分开。"
            return choices
    return []
