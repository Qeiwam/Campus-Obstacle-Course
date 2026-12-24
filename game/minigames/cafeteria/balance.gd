extends RefCounted

const DURATION := 7.0
const STEP := 1.0/120.0
const GRADES = [
    [.95,"食堂战神","好小子，你以前练过吧？"],
    [.80,"满满一大勺","这手真稳，记得趁热吃！"],
    [.60,"正常发挥","行行行，再给你加一点。"],
    [.40,"阿姨手有点抖","同学，你这是来打饭还是来比赛的？"],
    [0.0,"你获得了一份菜汤","别急啊，还有下一勺呢。"]
]
var rng := RandomNumberGenerator.new()
var angle := 0.0
var velocity := 0.0
var time := 0.0
var remaining := 1.0
var force := 0.0
var next_shake := 0.0
var accumulator := 0.0
var phase := 0.0
var done := false

func _init(custom_seed := -1) -> void:
    if custom_seed<0:
        rng.randomize()
    else:
        rng.seed = custom_seed
    phase = rng.randf_range(0,TAU)

func tick(dt: float,control: float) -> void:
    accumulator += dt
    while accumulator+1e-8>=STEP and not done:
        accumulator -= STEP
        time+=STEP
        if time>=next_shake:
            var signum := -signf(force) if absf(force)>.1 and rng.randf()<.78 else (1.0 if rng.randf()<.5 else -1.0)
            force = rng.randf_range(2.5,5.1)*signum
            next_shake = time+rng.randf_range(.44,.91)
        var shake := force+sin(time*9.6+phase)*2.4+sin(time*16.3)*1.4
        velocity += (shake+clampf(control,-1,1)*8.0-2.0*angle-5.8*velocity)*STEP
        angle += velocity*STEP
        if absf(angle)>=1:
            angle = signf(angle)
            velocity *= -.15
        remaining = maxf(.06,remaining-maxf(0.0,absf(angle)-.17)*.61*STEP)
        done = time>=DURATION-.00001

func grade() -> Array:
    for row in GRADES:
        if remaining>=row[0]:
            return row
    return GRADES.back()
