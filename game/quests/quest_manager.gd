extends RefCounted

const Data = preload("res://game/data/quest_data.gd")
const LOCKED = "LOCKED"
const AVAILABLE = "AVAILABLE"
const ACTIVE = "ACTIVE"
const COMPLETED = "COMPLETED"
const FAILED = "FAILED"
const ABANDONED = "ABANDONED"
const LABELS = {LOCKED:"未解锁",AVAILABLE:"可接取",ACTIVE:"进行中",COMPLETED:"完成",FAILED:"未完成",ABANDONED:"已放下"}
var catalog := Data.all()
var tasks := {}
var tracked := ""
var serial := 0
signal changed
signal failed(id: String, message: String)

func _init() -> void:
    for key in catalog:
        tasks[key] = fresh(key)

func fresh(key: String) -> Dictionary:
    return {"state":AVAILABLE if catalog[key].start_conditions.is_empty() else LOCKED,
        "progress":0, "ticket":0, "claimed":false, "remaining":0.0,"data":{}}

func snapshot() -> Dictionary:
    return {"tasks":tasks.duplicate(true),"tracked":tracked,"serial":serial}

func restore(state: Dictionary) -> void:
    serial = maxi(0,int(state.get("serial",0)))
    var old: Dictionary = state.get("tasks",{})
    for key in catalog:
        var row := fresh(key)
        var saved = old.get(key)
        if saved is Dictionary and saved.get("state","") in LABELS:
            row.merge(saved,true)
            row.progress = clampi(int(row.progress),0,catalog[key].objectives.size()-1)
        tasks[key] = row
    tracked = state.get("tracked","")
    if not active(tracked):
        tracked = ""

func status(key: String) -> String:
    return tasks[key].state if key in tasks else LOCKED

func active(key: String) -> bool:
    return status(key)==ACTIVE

func can_start(key: String) -> bool:
    return status(key) in [AVAILABLE,ABANDONED,FAILED] or (status(key)==COMPLETED and catalog[key].repeatable)

func begin(key: String, data := {}, select := true) -> int:
    if not can_start(key):
        return 0
    serial += 1
    var row := fresh(key)
    row.state = ACTIVE
    row.ticket = serial
    row.data = data.duplicate(true)
    tasks[key] = row
    if select:
        tracked = key
    changed.emit()
    return serial

func track(key: String) -> void:
    if key=="" or active(key):
        tracked = key
        changed.emit()

func step(key: String) -> bool:
    if not active(key) or tasks[key].progress+1>=catalog[key].objectives.size():
        return false
    tasks[key].progress += 1
    if catalog[key].time_limit>0:
        tasks[key].remaining = float(catalog[key].time_limit)
    changed.emit()
    return true

func objective(key: String) -> Array:
    if not active(key):
        return ["",""]
    var row: Dictionary = tasks[key]
    if row.progress>0 and row.data.has("destination"):
        return [row.data.destination, "送到"+row.data.address]
    return catalog[key].objectives[row.progress]

func finish(key: String, ticket: int) -> bool:
    if not active(key):
        return false
    var row: Dictionary = tasks[key]
    if row.ticket!=ticket or row.claimed or row.progress!=catalog[key].objectives.size()-1:
        return false
    row.claimed = true
    row.state = COMPLETED
    row.remaining = 0.0
    if tracked==key:
        tracked = ""
    for other in catalog:
        if status(other)==LOCKED and catalog[other].start_conditions.all(func(id):return status(id)==COMPLETED):
            tasks[other].state = AVAILABLE
    changed.emit()
    return true

func cancel(key: String, reason := "") -> bool:
    if not active(key):
        return false
    tasks[key].state = FAILED if reason!="" else ABANDONED
    tasks[key].remaining = 0.0
    if tracked==key:
        tracked = ""
    if reason!="":
        failed.emit(key,reason)
    changed.emit()
    return true

func tick(dt: float) -> void:
    for key in tasks:
        var row: Dictionary = tasks[key]
        if row.state==ACTIVE and row.remaining>0.0:
            row.remaining = maxf(0.0,row.remaining-dt)
            if row.remaining<=0:
                cancel(key,"超时了，餐品退回。可在手机里重新接单。")

func new_day() -> void:
    for key in catalog:
        if not active(key) or key in ["lesson","postcard"]:
            tasks[key] = fresh(key)
    if not active(tracked):
        tracked = ""
    changed.emit()
