extends Control

signal finished(result: Dictionary)
signal abandoned
signal capture_changed(locked: bool)
signal sound(cue: String)
signal stage_changed(data: Dictionary)
var ui
var paused := false
var ended := false
var locked := false
var age := 0.0
const CREAM = Color("fff6de")
const INK = Color("173934")
const MINT = Color("aeeacb")
const GOLD = Color("ffca55")
const ORANGE = Color("dc6338")
const RED = Color("b43527")
const WHITE = Color("fffff6")

func begin(view, data: Dictionary) -> void:
    size = Vector2(1280,720)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui = view
    start_round(data)
    lock_mouse(locked)
    queue_redraw()

func lock_mouse(value: bool) -> void:
    locked = value
    capture_changed.emit(value and not paused)

func set_suspended(value: bool) -> void:
    paused = value
    lock_mouse(locked)
    queue_redraw()

func finish(result: Dictionary) -> void:
    if not ended:
        ended = true
        finished.emit(result)

func leave() -> void:
    if not ended:
        ended = true
        abandoned.emit()

func _process(dt: float) -> void:
    if ended or paused or not ui:
        return
    age+=minf(.06,dt)
    advance(minf(.06,dt))
    queue_redraw()

func handle(event: InputEvent) -> void:
    if ended:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        var k: Key = event.physical_keycode if event.physical_keycode else event.keycode
        if k==KEY_ESCAPE:
            set_suspended(not paused)
            return
        if paused:
            if k in [KEY_ENTER,KEY_E,KEY_SPACE]:
                set_suspended(false)
            elif k==KEY_Q:
                leave()
            return
        command(k)
    elif not paused:
        pointer(event)
    elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        if Rect2(462,378,166,48).has_point(event.position): set_suspended(false)
        elif Rect2(644,378,166,48).has_point(event.position): leave()

func _draw() -> void:
    if not ui:
        return
    paint()
    if paused:
        draw_rect(Rect2(0,0,1280,720),Color("071b29bf"))
        box(420,260,440,200,CREAM,21)
        label("歇一会儿",440,288,400,30,INK,true,true)
        label("退出这次挑战不会扣款或发放奖励。",440,339,400,16,INK,false,true)
        box(462,378,166,48,INK,10)
        box(644,378,166,48,Color("ebdfcd"),10)
        label("E   继续",462,392,166,18,WHITE,true,true)
        label("Q   退出",644,392,166,18,INK,true,true)

func start_round(_data: Dictionary) -> void: pass
func advance(_dt: float) -> void: pass
func command(_key: Key) -> void: pass
func pointer(_event: InputEvent) -> void: pass
func paint() -> void: pass

func box(x,y,w,h,c: Color,r := 8) -> void:
    var style = StyleBoxFlat.new()
    style.set_corner_radius_all(r)
    style.bg_color = c
    style.anti_aliasing = true
    draw_style_box(style,Rect2(x,y,w,h))

func label(s: String,x,y,w,px: int,c: Color,strong := false,center := false) -> void:
    var f: Font = ui.bold if strong else ui.typeface
    while px>11 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
        px -= 1
    draw_string(f,Vector2(x,y+f.get_ascent(px)),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,px,c)

func oval(p: Vector2,sz: Vector2,c: Color,angle := 0.0) -> void:
    draw_set_transform(p,angle)
    draw_ellipse(Vector2.ZERO,sz.x,sz.y,c,true,-1.0,true)
    draw_set_transform(Vector2.ZERO)
