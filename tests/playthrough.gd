extends SceneTree

# Exercise the actual scene through key events and on-screen buttons.
# Never move the character by writing a position or skip lesson commands.
const Places = preload("res://game/places.gd")
var campus
var ui
var room
var render := false
var frame_limit := 20000
var total := 0
var role := "solo"
var failed := false
var started := 0
var artifacts := ""

func _initialize() -> void:
    call_deferred("play")

func _process(_delta: float) -> bool:
    frame_limit -= 1
    if frame_limit<=0 or (started>0 and Time.get_ticks_msec()-started > 200000):
        push_error("Playthrough timeout")
        quit(2)
    return false

func check(ok: bool, what: String) -> bool:
    total += 1
    if not ok:
        failed = true
        push_error("FAIL " + what + " at screen " + ui.screen)
        quit(1)
    else:
        print("PASS ",role," / ",what)
    return ok

func frames(n: int) -> void:
    for i in n:
        await physics_frame
    await process_frame

func snap(label: String) -> void:
    if not render:
        return
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image.save_png(artifacts.path_join(role+"_"+label+".png"))!=OK:
        push_error("Could not save test frame "+label)
        quit(3)

func key(code: Key, pressed: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)

func tap(code: Key) -> void:
    key(code,true)
    await frames(2)
    key(code,false)
    await frames(2)

func click(action: String) -> void:
    var at: Vector2
    var found := false
    for b in ui.panel_controls:
        if b.get_meta("action")==action:
            at = b.get_global_rect().get_center()
            found = true
            break
    if not check(found,"button "+action):
        return
    for pressed in [true,false]:
        var event := InputEventMouseButton.new()
        event.position = at
        event.global_position = at
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = pressed
        root.push_input(event,true)
        await frames(2)

func until(predicate: Callable, label: String, seconds := 18) -> void:
    var deadline := Time.get_ticks_msec()+seconds*1000
    while not predicate.call() and Time.get_ticks_msec()<deadline:
        await physics_frame
    if not predicate.call():
        print("State ",room.lesson.snapshot()," positions ",room.positions())
    check(predicate.call(),label)
    await frames(5)

func pair() -> void:
    room.loopback_only = true
    if role=="host":
        await click("host")
        await click("join_lesson")
    else:
        await click("join_form")
        check(ui.address.text=="127.0.0.1","local join form")
        await click("join")
        await until(func():return room.active and ui.screen=="activity","connected")
        await click("join_lesson")
    var lesson = room.lesson
    await until(func():return lesson.members.size()==2,"both enrolled")
    await snap("pair")
    if role=="host":
        await go("usb")
        await tap(KEY_E)
    await until(func():return lesson.drive==1,"host carrying USB")
    await go("console")
    if role=="guest":
        await tap(KEY_E)
        await click("do:power")
        await until(func():return lesson.powered,"guest powered projector")
        await click("do:hdmi")
        await until(func():return lesson.hdmi,"guest switched HDMI")
        await click("back")
        await until(func():return lesson.drive==room.my_id,"guest received USB")
        await tap(KEY_E)
        await click("do:insert")
        await until(func():return lesson.drive==-1,"guest inserted USB")
        await click("nav:present")
    else:
        await until(func():return lesson.hdmi,"host saw HDMI change")
        await tap(KEY_F)
        await until(func():return lesson.drive!=1,"host passed USB")
    await until(func():return lesson.drive==-1,"both saw inserted USB")
    if role=="host":
        await go("stage")
        await until(func():return lesson.can_present(room.positions()),"both ready")
        await snap("together")
        await tap(KEY_E)
    await until(func():return lesson.completed and ui.screen=="success","2-player finish")
    await snap("success")
    check(campus.life.obtained.has("lesson"),"two personal results")
    if role=="host":
        await frames(120)
        await click("back")
        await tap(KEY_ESCAPE)
        await click("exit_confirm")
        await click("disconnect")
    else:
        await until(func():return not room.active and ui.screen=="menu","host disconnect returns to menu")
    print("DONE ",role," ",total," checks")
    quit(1 if failed else 0)

func go(dest: String) -> void:
    if not check(campus.nav_key==dest,"navigate to "+dest):
        return
    var actor = campus.player()
    key(KEY_R,true)
    key(KEY_SHIFT,true)
    var prev: Vector3 = actor.position
    for n in 2300:
        await physics_frame
        if Places.nearest(actor.position)==dest and Places.near(actor.position,dest,-.46):
            break
        if n % 90 == 89:
            if prev.distance_to(actor.position)<.3:
                print("STUCK ",actor.position, " path ",campus.route.points.slice(0,6))
                break
            prev = actor.position
        if n==232 and dest=="console":
            await snap("campus")
    key(KEY_SHIFT,false)
    key(KEY_R,false)
    await frames(17)
    print("Arrival ",dest," ",actor.position)
    check(Places.nearest(actor.position)==dest and ui.prompt_back.visible,"reachable "+dest)
    await snap("at_"+dest)

func visit(dest: String) -> void:
    if ui.screen!="map":
        await tap(KEY_M)
    await click("nav:"+dest)
    await go(dest)
    await tap(KEY_E)
    check(ui.screen==dest or (dest=="market" and ui.screen=="snap"),dest+" interaction")
    await snap(dest)

func lap() -> void:
    await click("act:track:start")
    var actor = campus.player()
    var life = campus.life
    key(KEY_W,true)
    key(KEY_SHIFT,true)
    var prev_gate := -1
    for t in 2600:
        var i: int = life.active_gate
        if i<1:
            break
        var dir: Vector2 = Places.ROUTE[i]-Places.plane(actor.position)
        var angle := wrapf(atan2(-dir.x,-dir.y)-campus.yaw,-PI,PI)
        var turn := InputEventMouseMotion.new()
        turn.screen_relative = Vector2(-angle/campus.sensitivity,0)
        if prev_gate!=i or t % 300==0:
            print("Tracking gate ",i," ", actor.position," ",campus.yaw," ",angle)
            prev_gate=i
        root.push_input(turn,true)
        await physics_frame
        if t==140:
            await snap("running")
    key(KEY_SHIFT,false)
    key(KEY_W,false)
    await frames(15)
    check(life.active_gate==-1 and life.best_time<45 and life.obtained.has("track"),"run all ten checkpoints")
    await snap("lap")
    await click("back")

func activities() -> void:
    var life = campus.life
    await visit("meal")
    var quick: String = "A" if life.offer_a*2 < life.offer_b*3 else "B"
    await click("act:meal:"+quick)
    check(room.fed and life.obtained.has("meal"),"canteen survey")
    await click("back")
    var sample := [life.interval_a,life.interval_b]
    await tap(KEY_E)
    await tap(KEY_ESCAPE)
    check(sample==[life.interval_a,life.interval_b],"cancelling another order preserves the class sample")
    await visit("books")
    await click("act:books:2")
    check(life.library_step==0,"can retry notes")
    for n in 3:
        await click("act:books:"+str(n))
    check(life.obtained.has("books"),"reorder notes")
    await click("nav:stage")
    await go("stage")
    await tap(KEY_E)
    await snap("defense")
    await click("act:stage:"+quick)
    check(life.obtained.has("stage"),"use survey in classroom")
    await click("back")
    await visit("exam")
    for n in 3:
        await click("act:exam:"+str(n))
    check(life.exam_best==3,"answer exam")
    await click("back")
    await visit("club")
    await click("act:club:road")
    check(life.club_joined,"join photography club")
    await click("nav:market")
    await go("market")
    await tap(KEY_E)
    if render:
        await click("photo:self")
        await frames(12)
        check(life.obtained.has("club") and FileAccess.file_exists(campus.photo_path),"save photo")
        var saved := Image.load_from_file(campus.photo_path)
        check(saved!=null and saved.get_size()==Vector2i(root.size),"load original PNG from disk")
        if saved!=null:
            var dest := artifacts.path_join("solo_photo.png")
            if DirAccess.copy_absolute(campus.photo_path,dest)==OK:
                DirAccess.remove_absolute(campus.photo_path)
    await click("back")
    await visit("track")
    await lap()
    await visit("record")
    check(life.entries.size()==life.obtained.size() and "校园跑圈" in life.entries,"all earned entries selectable")
    await click("act:record:0")
    await click("act:record:save")
    check(ui.screen=="record","prevent incomplete selection")
    await click("act:record:"+str(life.entries.find("校园跑圈")))
    await click("act:record:save")
    check(ui.screen=="result" and life.obtained.size()==(8 if render else 7),"personal portfolio")
    await click("back")
    await tap(KEY_E)
    check(life.record_pick.size()==2 and "校园跑圈" in life.saved_entries,"remember portfolio")
    await tap(KEY_ESCAPE)
    await tap(KEY_M)
    await snap("all")
    await tap(KEY_M)
    await tap(KEY_ESCAPE)
    await click("restart_confirm")
    await click("restart")
    check(ui.screen=="activity" and not room.lesson.completed,"restart at invitation")
    await click("back")
    await tap(KEY_J)
    await click("join_lesson")
    await tap(KEY_J)
    await click("leave")
    check(ui.screen=="" and room.lesson.members.is_empty(),"withdraw and keep exploring")
    await tap(KEY_ESCAPE)
    await click("exit_confirm")
    await click("disconnect")
    check(not room.active and ui.screen=="menu","finish back at menu")

func play() -> void:
    started = Time.get_ticks_msec()
    render = DisplayServer.get_name()!="headless"
    artifacts = OS.get_environment("CAMPUS_CHECK_DIR")
    if artifacts.is_empty():
        artifacts=ProjectSettings.globalize_path("res://build")
    DirAccess.make_dir_recursive_absolute(artifacts)
    campus=load("res://campus.tscn").instantiate()
    root.add_child(campus)
    ui = campus.ui
    room = campus.session
    await frames(6)
    check(ui.screen=="menu","main menu")
    for kind in ["host","guest"]:
        if "--"+kind in OS.get_cmdline_user_args():
            role = kind
            await pair()
            return
    await snap("menu")
    await click("help")
    await click("about")
    check(ui.screen=="about","credits loaded")
    await snap("about")
    await tap(KEY_ESCAPE)
    await tap(KEY_ESCAPE)
    check(ui.screen=="menu","help returns to menu")
    await click("join_form")
    ui.address.text="wrong address"
    await click("join")
    check(ui.screen=="menu" and not room.active and not room.joining,"invalid address returns to menu")
    await click("solo")
    check(ui.screen=="activity","notification")
    await snap("activity")
    await tap(KEY_ENTER)
    check(room.lesson.members==[1] and ui.screen=="","enroll")
    await snap("spawn")
    await tap(KEY_SPACE)
    await frames(12)
    check(campus.player().position.y>.5,"space jumps")
    await frames(35)
    check(campus.player().position.y<.1,"feet back on ground")
    var origin: Vector3 = campus.player().position
    key(KEY_W,true)
    await frames(12)
    key(KEY_W,false)
    await frames(12)
    check(origin.z-campus.player().position.z>.48,"W moves student")
    check(Places.nearest(campus.player().position)=="usb","reach desk")
    await tap(KEY_E)
    check(room.lesson.drive==1 and not campus.world.device.visible,"E collects USB")
    await tap(KEY_ESCAPE)
    var paused_at: float = room.lesson.elapsed
    await frames(30)
    check(room.paused and is_equal_approx(paused_at,room.lesson.elapsed),"solo pause freezes clock")
    await click("back")
    await tap(KEY_M)
    check(ui.screen=="map","M opens campus map")
    await snap("map")
    await tap(KEY_M)
    await go("console")
    await tap(KEY_E)
    check(ui.screen=="console","terminal")
    await click("do:insert")
    await click("do:power")
    await click("do:vga")
    check(room.lesson.powered and not room.lesson.hdmi,"no signal with VGA")
    await snap("terminal")
    await click("do:hdmi")
    check(room.lesson.hdmi and room.lesson.drive==-1,"projector and USB")
    await click("nav:present")
    await go("stage")
    await tap(KEY_E)
    check(room.lesson.completed and campus.life.obtained.has("lesson") and ui.screen=="success","class presentation")
    await snap("success")
    print("Completed in ",room.lesson.elapsed," game seconds")
    await click("back")
    if "--full" in OS.get_cmdline_user_args():
        await activities()
    await frames(10)
    print("DONE ",role," ",total," checks")
    quit(1 if failed else 0)
