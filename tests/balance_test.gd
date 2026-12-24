extends SceneTree
const Balance = preload("res://game/minigames/cafeteria/balance.gd")
const Dishes = preload("res://game/data/dishes.gd")
func run(seed_value: int, steer: bool, fps: float) -> float:
    var b := Balance.new(seed_value)
    var force := 0.0
    for frame in ceili(fps*8):
        if b.done: break
        if steer and frame%roundi(fps*.2)==0:
            force = -signf(b.angle) if absf(b.angle)>.12 else 0.0
        b.tick(1.0/fps,force)
    return b.remaining if b.done else -1.0

func _initialize() -> void:
    var idle := 0.0
    var player := 0.0
    var better := 0
    var failed := 0
    for i in 100:
        var a := run(i,false,60)
        var b := run(i,true,60)
        idle+=a
        player+=b
        if b>a: better+=1
        if minf(a,b)<0 or maxf(a,b)>1 or absf(a-run(i,false,30))>.0001:
            failed+=1
    var names := {}
    for i in Dishes.LIST.size():
        var f := Dishes.get_item(i)
        names[f.name]=true
        if f.price<1 or f.grams<1 or f.mood<1 or f.hunger<1: failed+=1
    if names.size()<16 or better<70 or player<80 or player-idle<15 or idle>75: failed+=1
    print("SPOON 100 seeds / idle %.1f%% / balanced %.1f%% / failed: %d" % [idle,player,failed])
    quit(1 if failed else 0)
