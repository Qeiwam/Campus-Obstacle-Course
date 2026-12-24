extends SceneTree
const Debate = preload("res://game/minigames/defense/debate.gd")
var failed := 0
var branches := 0
var grades := {}
func check(ok: bool) -> void:
    if not ok: failed+=1

func _initialize() -> void:
    for teacher in 3:
        for data in [[35,15],[15,35]]:
            var openings := {}
            for x in 3:
                for y in 3:
                    for z in 3:
                        for w in 3:
                            var d := Debate.new({"intervals":data})
                            d.start(teacher)
                            d.reply(x)
                            openings[d.question] = true
                            d.reply(y)
                            check((d.delta>0)==(y==(0 if data[0]*2<data[1]*3 else 1)))
                            d.reply(z)
                            check(not d.done() and d.result().is_empty())
                            d.reply(w)
                            check(d.done() and d.history.size()==4 and d.approval in range(101))
                            var before := d.result()
                            d.reply(1)
                            check(d.result()==before)
                            grades[before.grade] = true
                            branches+=1
            check(openings.size()==3)
    check(grades.size()==5)
    var scores := []
    for id in 3:
        var d := Debate.new({})
        d.start(id)
        d.reply(2)
        check(d.audience!="")
        scores.append(d.approval)
    check(scores[2]>scores[1] and scores[1]>scores[0])
    print("DEFENSE ",branches," paths / ",grades.keys()," / failed: ",failed)
    quit(1 if failed else 0)
