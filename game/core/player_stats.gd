extends RefCounted

# Stamina belongs to the moving Student. These values survive sleep and saving.
const INITIAL = {"credits":0,"mood":80,"energy":100,"hunger":80,"money":500,
    "study":10,"social":10,"fitness":10,"score":0,"course":0}
const LABELS = {"credits":"学分","mood":"心情","energy":"精力","hunger":"饱腹",
    "money":"余额","study":"学习","social":"社交","fitness":"体质","score":"综测","course":"课程进度"}
const LIMITS = {"mood":100,"energy":100,"hunger":100,"study":100,"social":100,"fitness":100}
var values := INITIAL.duplicate()
var minutes := 0.0

func restore(source: Dictionary) -> void:
    for key in INITIAL:
        values[key] = clampi(int(source.get(key,INITIAL[key])),0,LIMITS.get(key,999999))

func affordable(change: Dictionary) -> bool:
    return values.money + int(change.get("money",0)) >= 0

func apply(change: Dictionary) -> Dictionary:
    if not affordable(change):
        return {}
    var actual := {}
    for key in change:
        if key not in INITIAL:
            continue
        var previous := int(values[key])
        values[key] = clampi(previous+int(change[key]),0,LIMITS.get(key,999999))
        if values[key]!=previous:
            actual[key] = values[key]-previous
    # Every complete module counts; repeating a single answer never grants a credit.
    while values.course>=100:
        values.course -= 100
        values.credits += 2
        actual.credits = actual.get("credits",0)+2
    return actual

func live_for(dt_minutes: float) -> void:
    minutes += dt_minutes
    while minutes>=30.0:
        minutes -= 30.0
        apply({"energy":-3 if values.hunger<20 else -1,"hunger":-3,
            "mood":-1 if values.hunger<15 or values.energy<12 else 0})

func recovery_scale() -> float:
    return clampf(1.0+(values.fitness-10)*.009-(.32 if values.energy<20 else 0.0)-(.21 if values.hunger<18 else 0.0),.5,1.42)

static func describe(actual: Dictionary) -> String:
    var parts := PackedStringArray()
    for key in actual:
        var amount := int(actual[key])
        if amount:
            parts.append(("%s %+d" % [LABELS.get(key,key),amount]) if key!="money" else ("%+d 元" % amount))
    return "   ".join(parts)
