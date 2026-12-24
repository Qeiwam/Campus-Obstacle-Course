extends Node3D

const Places = preload("res://game/places.gd")
const World = preload("res://game/campus_world.gd")
const Session = preload("res://game/session.gd")
const Interface = preload("res://game/interface.gd")
const Route = preload("res://game/route.gd")
const Activities = preload("res://game/activities.gd")
const Sound = preload("res://game/sound.gd")

const SHORT = {"usb":"公共桌","console":"多媒体台","stage":"讲台","meal":"嘉会园","books":"图书馆",
    "record":"综测","club":"摄影社","track":"操场","market":"后街","exam":"5 号楼","gate":"跑圈"}
const INTERACTIONS = {"usb":"拿 U 盘","console":"操作多媒体台","stage":"走上讲台",
    "meal":"买早餐，观察排队","books":"整理调查笔记","exam":"参加三题小测","club":"摄影社招新",
    "track":"开始校园跑","market":"在夜市拍照","record":"整理个人综测"}

var world := World.new()
var session := Session.new()
var ui := Interface.new()
var route := Route.new()
var camera := Camera3D.new()
var audio := Sound.new()
var life
var yaw := 0.0
var pitch := -.296
var arm := 4.45
var desired_arm := 4.45
var time := 0.0
var step_timer := 0.0
var hud_timer := 0.0
var nav := ""
var nav_key := ""
var nav_pos := Vector2.ZERO
var last_round := 1
var showed_result := false
var last_state := ""
var focus := true
var capture_requested := false
var captured_at := -1000
var look_age := 10.0
var focus_zoom := false
var mouse_sensitivity := 5
var pref := ConfigFile.new()
var showing_photo := false
var photo_path := ""
var local_ips: Array = []
var sensitivity := .0022
var guiding := false

func _ready() -> void:
    if pref.load("user://controls.cfg")==OK:
        mouse_sensitivity = clampi(pref.get_value("mouse","speed",5),1,10)
    sensitivity = .0022 * pow(1.17, mouse_sensitivity-5)
    add_child(world)
    world.build()
    route.setup(world)
    add_child(camera)
    camera.near = .09
    camera.far = 340
    camera.fov = 65
    camera.current = true
    session.name = "Room"
    session.world = world
    add_child(session)
    add_child(audio)
    add_child(ui)
    ui.clicked.connect(dispatch)
    ui.hover_sound.connect(func(): audio.play("hover"))
    session.entered.connect(on_entered)
    session.left.connect(home)
    session.message.connect(on_message)
    session.lesson_changed.connect(on_changed)
    session.roster_changed.connect(refresh)
    get_window().focus_entered.connect(_focus.bind(true))
    get_window().focus_exited.connect(_focus.bind(false))
    home("")

func refresh_ips() -> void:
    local_ips.clear()
    var virtual := []
    for adapter in IP.get_local_interfaces():
        var label: String = (adapter.name+" "+adapter.friendly).to_lower()
        var candidate := local_ips
        for token in ["virtual","vethernet","vmware","hyper-v","wsl","docker","loopback","tailscale","zerotier","tap-"]:
            if label.contains(token):
                candidate = virtual
                break
        for ip in adapter.addresses:
            if ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)):
                candidate.append(ip)
    local_ips.append_array(virtual)
    if local_ips.is_empty():
        local_ips.append("127.0.0.1")

func _focus(gained: bool) -> void:
    if DisplayServer.get_name()=="headless":
        return
    focus = gained
    if not gained:
        session.wish = Vector2.ZERO
        session.jump = false
        focus_zoom = false
    if session.active and session.mode=="solo" and capture_requested:
        session.paused = not gained
    sync_mouse()

func sync_mouse() -> void:
    if DisplayServer.get_name()=="headless":
        return
    var lock := capture_requested and session.active and focus and get_window().has_focus()
    var mode := Input.MOUSE_MODE_CAPTURED if lock else Input.MOUSE_MODE_VISIBLE
    if Input.mouse_mode!=mode:
        Input.mouse_mode = mode
        if lock:
            captured_at = Time.get_ticks_msec()

func _exit_tree() -> void:
    if DisplayServer.get_name()!="headless":
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func mouse(free: bool) -> void:
    capture_requested = not free
    focus_zoom = false
    sync_mouse()
    if free:
        session.wish = Vector2.ZERO
        session.jump = false

func home(reason: String) -> void:
    mouse(true)
    guiding = false
    nav = ""
    nav_key = ""
    route.clear()
    life = null
    world.update_props(session.lesson,-1)
    ui.notice_back.visible = false
    ui.home(reason)
    camera.fov = 56
    menu_camera()

func menu_camera() -> void:
    camera.position = Vector3(15+sin(time*.12)*5,12.8+sin(time*.11)*1.1,22.6+cos(time*.12)*4.2)
    camera.look_at(Vector3(-25,3.8,-11.4))

func on_entered() -> void:
    if session.mode=="host":
        refresh_ips()
    life = Activities.new(ui)
    yaw = 0
    pitch = -.296
    arm = 4.45
    desired_arm = arm
    camera.fov = 65
    nav = ""
    last_round = session.lesson.round_id
    showed_result = session.lesson.completed
    world.update_props(session.lesson,-1)
    activity_card()
    audio.play("notice")
    refresh()

func on_message(text: String) -> void:
    ui.toast(text)
    audio.play("notice")

func on_changed() -> void:
    var l = session.lesson
    if last_round != l.round_id:
        last_round = l.round_id
        showed_result = false
        if session.actors_reset:
            life.active_gate = -1
            life.clear_lesson_badge()
            nav = ""
            yaw = 0
            pitch = -.296
            activity_card()
    if l.completed and not showed_result:
        showed_result = true
        if session.my_id in l.members:
            life.award("lesson")
            audio.play("finish")
            mouse(true)
            nav = ""
            var line := "准时到达，准备充分。" if l.on_time() else "虽然晚了点，还是顺利讲完了。"
            ui.card("success","3 号楼 101   /   %s" % l.clock_text(),"小组展示完成！",
                "%s\n%d 人到齐 · 用时 %.1f 秒 · 已收录进综测。\n下课了，去吃饭、看书，还是跑一圈？" % [line,l.members.size(),l.elapsed],
                [["map","打开校园地图",1],["back","继续自由探索"]])
        else:
            ui.toast("同学完成了课堂展示")
    world.update_props(l,life.active_gate)
    refresh()

func resume() -> void:
    if not session.active:
        home("")
        return
    ui.clear_screen()
    session.paused = false
    mouse(false)
    refresh()

func activity_card() -> void:
    mouse(true)
    var l = session.lesson
    if l.completed:
        ui.card("activity","班群   /   早八已结束","展示已经完成",
            "可以参加其他校园活动，或从菜单重开一次展示。", [["map","浏览校园活动",1],["back","返回校园"]])
    elif session.my_id in l.members:
        var state := "课件在宿舍" if l.drive==0 else ("已插入 U 盘" if l.drive==-1 else ("你拿着课件" if l.drive==session.my_id else "队友拿着课件"))
        var display := "投影已就绪" if l.hdmi else ("请调整信号源" if l.powered else "投影待机")
        ui.card("activity","班群   /   早八进度","换到 3 号楼 101",
            "%s · %s\n参加 %d 人 · 已到讲台 %d 人\n未报名的人可以继续自由活动。" % [state,display,l.members.size(),l.participants_here(session.positions())],
            [["cancel_nav","跟随早八路线",1],["map","去别处看看"],["leave","退出本次展示"]])
    else:
        var title := "今天的课换到 3 号楼 101"
        var desc := "从宿舍公共桌取 U 盘，去教室调好投影。\n参加的同学到齐后，一起上台展示。迟到也可以完成。"
        var bottom := "WASD 移动  ·  按住 R 沿路线走  ·  E 互动  ·  J 补报名"
        if session.mode=="host":
            bottom = "房主地址  " + "  /  ".join(local_ips.slice(0,2)) + "   ·   Esc 查看房间"
        elif session.mode=="guest":
            bottom = "你是同学 B · 可先去 101 教室准备投影"
        ui.card("activity","班群新消息   /   早八 · 小组随堂展示",title,desc,
            [["join_lesson","参加展示   ·   开始导航",1],["back","先自己逛逛"]],bottom)
        ui.shortcut = "join_lesson"

func pause_menu() -> void:
    mouse(true)
    session.paused = session.mode=="solo"
    var room := "单人校园"
    var body := "已暂停计时。回到主菜单会结束本次游玩。\n照片保存在本机，其他活动记录只在本局保留。"
    if session.mode=="host":
        room = "双人房 · 你是房主"
        body = "本机 IPv4    " + "  /  ".join(local_ips.slice(0,3))+"\n同机可用 127.0.0.1  ·  UDP %d\n离开将关闭房间，打开菜单仍计时。" % Session.PORT
    elif session.mode=="guest":
        room = "双人房 · 你是同学 B"
        body = "打开菜单仍计时。退出后房主可以继续玩。"
    var opts := [["back","返回校园",1],["help","操作说明"],["settings","鼠标和声音"]]
    if session.mode!="guest":
        opts.append(["restart_confirm","重开早八"])
    opts.append(["exit_confirm","回主菜单"])
    ui.card("pause","下课去哪儿？   /   菜单",room,body,opts)

func settings_panel() -> void:
    ui.card("settings","操作设置   /   自动保存在本机","鼠标灵敏度    %d / 10" % mouse_sensitivity,
        "左右移动鼠标可以连续转身。\n在校园内锁定鼠标，按 Esc 或 M 释放。",[
            ["slower","调慢   −"],["faster","调快   +"],
            ["sound","声音  ·  "+("关" if ui.muted else "开")],["menu_back","返回",1]])

func help_panel() -> void:
    mouse(true)
    ui.card("help","按键指南   /   电脑键鼠","逛校园，做点感兴趣的事",
        "WASD 移动 · 鼠标或方向键转视角 · 滚轮调远近\nShift 跑步 · 空格跳跃 · E 互动 · F 交接 U 盘\nJ 查看早八 · M 选目的地 · Esc 返回或打开菜单",
        [["help_back","知道了",1],["about","关于游戏与开源许可"]],"按住 R 跟随路线，松开停下。跑圈需要自己控制。F11 切换全屏。")

func open_map() -> void:
    mouse(true)
    var l = session.lesson
    var enrolled: bool = session.my_id in l.members
    ui.active_nav = "usb" if nav=="" and enrolled and not l.completed and life.active_gate<1 else nav_key
    ui.map_screen(life.obtained,enrolled,l.completed)
    refresh()

func terminal() -> void:
    mouse(true)
    var l = session.lesson
    var info := "电脑接口  HDMI    /    "
    info += "已插盘" if l.drive==-1 else ("请插盘" if l.drive==session.my_id else ("U 盘还在宿舍" if l.drive==0 else "等待队友插盘"))
    info += "\n投影状态  " + ("已接通 HDMI" if l.hdmi else ("VGA 无信号" if l.powered else "电源关闭"))
    var options := []
    if l.drive==session.my_id:
        options.append(["do:insert","插入小组 U 盘",1])
    if not l.powered:
        options.append(["do:power","打开投影电源",1])
    elif not l.hdmi:
        options.append(["do:vga","切换到 VGA"])
        options.append(["do:hdmi","切换到 HDMI"])
    if l.drive==-1 and l.hdmi:
        options.append(["nav:present","去讲台右侧开始展示",1])
    options.append(["back","离开多媒体台"])
    last_state = "%s-%s-%s" % [l.drive,l.powered,l.hdmi]
    ui.card("console","3 号楼 101   /   讲台左侧","多媒体台",info,options)

func interact() -> void:
    var key := Places.nearest(player().position)
    var l = session.lesson
    if key=="":
        ui.toast("靠近公共桌或活动点再按 E")
        return
    if key in ["usb","console","stage"]:
        if key=="stage" and (nav=="stage" or l.completed or session.my_id not in l.members):
            mouse(true)
            life.open("stage")
            return
        if l.completed or session.my_id not in l.members:
            activity_card()
            return
        if key=="usb":
            if l.drive!=0:
                activity_card()
                return
            if nav=="usb":
                nav = ""
            session.perform("take")
        elif key=="console":
            terminal()
        else:
            session.perform("present")
    elif key=="market":
        mouse(true)
        ui.card("snap","后街夜市   /   纪念照","来一张校园照片？",
            "选择相机角度，照片会保存在本机游戏相册。\n拍照不会上传或发送。摄影社成员可以完成采风。",
            [["photo:self","拍一张人物合影",1],["photo:view","拍当前视角"],["back","先不拍"]])
    elif key=="track" and life.active_gate>0:
        ui.toast("沿着跑道经过所有标记 · 按 M 可退出跑圈")
    else:
        mouse(true)
        life.open(key)

func player():
    return session.people[session.my_id]

func dispatch(code: String) -> void:
    audio.play("click")
    match code:
        "solo","host":
            session.start(code)
        "join_form":
            ui.connect_panel(false)
        "join":
            if ui.address==null:
                return
            ui.ip_text = ui.address.text.strip_edges()
            ui.connect_panel(true)
            session.start("guest",ui.ip_text)
        "disconnect":
            session.stop()
        "quit":
            get_tree().quit()
        "help":
            help_panel()
        "settings":
            settings_panel()
        "slower","faster":
            mouse_sensitivity = clampi(mouse_sensitivity+(-1 if code=="slower" else 1),1,10)
            sensitivity = .0022 * pow(1.17, mouse_sensitivity-5)
            pref.set_value("mouse","speed",mouse_sensitivity)
            pref.save("user://controls.cfg")
            settings_panel()
        "menu_back":
            pause_menu()
        "about":
            ui.credits()
        "help_back":
            if session.active:
                pause_menu()
            else:
                home("")
        "sound":
            ui.muted = not ui.muted
            audio.muted = ui.muted
            if ui.screen=="settings":
                settings_panel()
            elif session.active:
                pause_menu()
            else:
                home("")
        "back":
            if session.joining:
                session.stop()
            else:
                resume()
        "map":
            open_map()
        "join_lesson","leave":
            nav = ""
            if code=="join_lesson":
                life.active_gate = -1
            session.perform("join" if code=="join_lesson" else "leave")
            resume()
        "cancel_nav":
            nav = ""
            life.active_gate = -1
            resume()
        "restart_confirm":
            ui.card("confirm","早八   /   重来一次","让大家回到宿舍？",
                "会重置报名、U 盘和投影，所有人回到出生点。\n其他活动的记录会保留。", [["restart","确认重开",1],["back","取消"]])
        "restart":
            session.paused = false
            session.perform("restart")
        "album":
            var err := OS.shell_open(photo_path.get_base_dir())
            if err!=OK:
                ui.toast("相册没有打开，可在游戏数据目录查看")
        "exit_confirm":
            ui.card("confirm","本次校园   /   离开","确定回到主菜单？",
                "活动记录将清空。房主离开会同时关闭房间。", [["disconnect","回主菜单",1],["back","留下来"]])
        _:
            var bits := code.split(":")
            if bits[0]=="do":
                session.perform(bits[1])
            elif bits[0]=="nav":
                if bits[1]=="usb":
                    if session.my_id not in session.lesson.members or session.lesson.completed:
                        activity_card()
                    else:
                        dispatch("cancel_nav")
                    return
                nav = "" if bits[1]=="present" else bits[1]
                if life.active_gate>=1 and nav!="track":
                    life.active_gate = -1
                    ui.toast("已结束本次跑圈")
                resume()
            elif bits[0]=="act":
                var result: String = life.respond(bits[1],bits[2])
                match result:
                    "fed":
                        session.fed = true
                        player().fatigue = 1.0
                        audio.play("collect")
                    "run":
                        nav = "track"
                        resume()
                    "retry":
                        audio.play("miss")
                    _:
                        if ui.screen=="result":
                            audio.play("collect")
                if ui.screen=="result" and nav==bits[1]:
                    nav = ""
            elif bits[0]=="photo":
                capture_photo(bits[1]=="self")

func capture_photo(selfie: bool) -> void:
    if showing_photo:
        return
    showing_photo = true
    ui.base.hide()
    route.clear()
    for p in session.people.values():
        p.tag.hide()
    if selfie:
        var center := Vector3.ZERO
        var students := 0
        for p in session.people.values():
            if Places.near(p.position,"market"):
                center += p.position
                students += 1
                p.model.show()
                p.target_yaw = PI
                p.model.rotation = Vector3(0,PI,0)
        center /= maxf(1,students)
        var eye_distance := 4.0 if students==1 else 6.6
        camera.fov = 58
        camera.position = center+Vector3(0,1.61,eye_distance)
        camera.look_at(center+Vector3(0,1.30,0))
    await RenderingServer.frame_post_draw
    var image := get_viewport().get_texture().get_image()
    var dir := ProjectSettings.globalize_path("user://相册")
    DirAccess.make_dir_recursive_absolute(dir)
    photo_path = dir.path_join("后街_" + Time.get_datetime_string_from_system().replace(":","-") + "_%d.png" % Time.get_ticks_msec())
    var ok := image!=null and image.save_png(photo_path)==OK
    ui.base.show()
    showing_photo = false
    if not session.active:
        return
    for id in session.people:
        session.people[id].tag.visible = id!=session.my_id
    if ok:
        life.photo_taken = true
        if life.club_joined:
            life.award("club")
        audio.play("collect")
        nav = ""
        ui.card("result","校园相册   /   后街夜市","照片已经保存",
            ("摄影社采风完成！" if life.club_joined else "下次去求索广场看看摄影社吧。")+"\n照片保存在本机，退出校园仍可查看。",
            [["album","打开相册目录",1],["back","继续逛校园"]])
    else:
        ui.card("result","校园相册","暂时无法保存","检查磁盘空间或相册目录的写入权限。",[["back","返回"]])

func _input(event: InputEvent) -> void:
    if showing_photo:
        return
    if event is InputEventMouseButton and capture_requested and event.pressed:
        sync_mouse()
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_F11:
            var window := get_window()
            window.mode = Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
            get_viewport().set_input_as_handled()
            return
        if event.keycode==KEY_ESCAPE:
            if ui.screen in ["menu"]:
                return
            if session.active and ui.screen=="":
                pause_menu()
            elif ui.screen=="help":
                dispatch("help_back")
            elif ui.screen=="about":
                help_panel()
            elif ui.screen in ["confirm","settings"]:
                pause_menu()
            else:
                dispatch("back")
            get_viewport().set_input_as_handled()
            return
        if ui.screen!="":
            if event.keycode==KEY_M and ui.screen=="map":
                resume()
            elif event.keycode==KEY_J and ui.screen=="activity":
                resume()
            elif (event.keycode==KEY_ENTER or event.keycode==KEY_KP_ENTER) and ui.shortcut!="" and get_viewport().gui_get_focus_owner()==null:
                dispatch(ui.shortcut)
                get_viewport().set_input_as_handled()
            return
        if not session.active:
            return
        match event.physical_keycode:
            KEY_M: open_map()
            KEY_J: activity_card()
            KEY_E: interact()
            KEY_F: session.perform("pass")
            KEY_SPACE:
                session.jump = true
                if player().position.y<.18:
                    audio.play("jump")
    if not session.active or ui.screen!="" or not focus or not capture_requested:
        return
    if event is InputEventMouseMotion:
        var motion: Vector2 = event.screen_relative
        # Ignore the one-off Windows cursor warp on recapture, never absolute X/Y.
        if Time.get_ticks_msec()-captured_at<50 and motion.length()>180:
            return
        if motion.length_squared()>0:
            look_age = 0
            var scale := sensitivity*(.68 if focus_zoom else 1.0)
            yaw = wrapf(yaw-motion.x*scale,-PI,PI)
            pitch = clampf(pitch-motion.y*scale,-1.12,.54)
    elif event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_RIGHT:
            focus_zoom = event.pressed
        elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
            desired_arm = maxf(1.85,desired_arm-.4)
        elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
            desired_arm = minf(6.5,desired_arm+.4)

func held(code: Key) -> float:
    return 1.0 if Input.is_physical_key_pressed(code) else 0.0

func _physics_process(dt: float) -> void:
    if not session.active:
        return
    if session.paused:
        return
    guiding = false
    if ui.screen=="" and focus and not showing_photo:
        yaw = wrapf(yaw+(held(KEY_LEFT)-held(KEY_RIGHT))*dt*2,-PI,PI)
        pitch = clampf(pitch+(held(KEY_UP)-held(KEY_DOWN))*dt*1.2,-1.12,.54)
        var axes := Vector2(held(KEY_D)-held(KEY_A),held(KEY_S)-held(KEY_W))
        session.wish = axes.rotated(-yaw).limit_length()
        session.run = held(KEY_SHIFT)>0.0
        if held(KEY_R)>0 and axes.is_zero_approx() and nav_key!="" and life.active_gate<1:
            follow_route(dt)
    if life.active_gate>0:
        var result: String = life.tick(dt,Places.plane(player().position))
        if result=="gate":
            audio.play("collect")
        elif result=="finish":
            nav = ""
            audio.play("finish")
            mouse(true)
            life.lap_result()

func follow_route(dt: float) -> void:
    var actor = player()
    var loc := Places.plane(actor.position)
    if Places.nearest(actor.position)==nav_key and Places.near(actor.position,nav_key,-.46):
        return
    route.find(loc,nav_pos)
    var dest := route.next_turn(loc)
    var dir := loc.direction_to(dest)
    guiding = true
    # Keep the controls responsive while easing the camera around corners.
    if look_age>1.0:
        yaw = wrapf(lerp_angle(yaw,atan2(-dir.x,-dir.y),1.0-exp(-dt*4.6)),-PI,PI)
        pitch = lerpf(pitch,-.235,1.0-exp(-dt*2.8))
    var remaining := loc.distance_to(nav_pos)
    session.run = session.run and remaining>5.0
    session.wish = dir

func follow(dt: float) -> void:
    var p = player()
    var base: Vector3 = p.position + Vector3.UP*1.43
    var axis := Basis.from_euler(Vector3(pitch,yaw,0.0))
    var eye: Vector3 = axis.z
    var cast := PhysicsRayQueryParameters3D.create(base,base+eye*desired_arm,1)
    var hit := get_world_3d().direct_space_state.intersect_ray(cast)
    var allowed := desired_arm
    if not hit.is_empty():
        allowed = maxf(.26,base.distance_to(hit.position)-.23)
    arm = minf(allowed,lerpf(arm,allowed,minf(1.0,dt*10)))
    p.model.visible = arm > .83
    camera.position = base + eye * arm
    camera.rotation = Vector3(pitch,yaw,0)
    for id in session.people:
        if id!=session.my_id:
            var companion = session.people[id]
            var dist := camera.position.distance_to(companion.tag.global_position)
            companion.tag.pixel_size = minf(.01,dist*.00093)
    var running: bool = p.speed>6.0
    camera.fov = lerpf(camera.fov,69 if running else 65,dt*5 if dt<.2 else 1)
    if p.speed>1.0 and p.position.y < .11:
        step_timer -= dt
        if step_timer<=0:
            audio.play("step")
            step_timer = .259 if running else .375

func refresh() -> void:
    if not session.active or life==null:
        return
    var mine = player()
    var loc := Places.plane(mine.position)
    var other := Vector2.INF
    for id in session.people:
        if id!=session.my_id:
            other = Places.plane(session.people[id].position)
    var l = session.lesson
    ui.clock.text = l.clock_text()
    ui.area.text = Places.area(loc)
    ui.stamina.size.x = maxf(.1,202*mine.fatigue)
    ui.record_count.text = "早餐加成" if life.fed else "Shift 冲刺"
    ui.status.text = "单人   ·   活动记录 %d / 8" % life.obtained.size()
    if session.mode=="host":
        ui.status.text = "房主 A   ·   2/2   ·   同学 B 已加入" if session.people.size()==2 else "房主 A   ·   1/2   ·   Esc 查看房间地址"
    elif session.mode=="guest":
        ui.status.text = "同学 B   ·   已连接房主"
    var task: Array = l.goal(session.my_id)
    nav_key = nav if nav!="" else task[0]
    if life.active_gate>0:
        nav_key = "gate"
        nav_pos = Places.ROUTE[life.active_gate]
        ui.origin.text = "体测   /   第 %d 个标记" % life.active_gate
        ui.objective.text = "已经跑了 %.1f 秒" % life.lap_time
        ui.secondary.text = "共 10 个标记 · M 换目标可退出"
    elif nav!="":
        nav_pos = Places.POINTS[nav][0]
        ui.origin.text = "自选活动   /   导航中"
        ui.objective.text = "前往 " + Places.POINTS[nav][1]
        ui.secondary.text = "靠近后按 E   ·   M 可换目的地"
    elif task[0]!="":
        nav_pos = Places.POINTS[task[0]][0]
        ui.origin.text = "早八   /   3 号教学楼 101"
        ui.objective.text = task[1]
        ui.secondary.text = "课件 %s   ·   投影 %s   ·   讲台 %d/%d" % [
            "已插" if l.drive==-1 else ("待取" if l.drive==0 else ("在手" if l.drive==session.my_id else "队友")),
            "就绪" if l.hdmi else ("待连" if l.powered else "待开"),
            l.participants_here(session.positions()),l.members.size()]
    else:
        ui.origin.text = "自由探索   /   本次校园"
        ui.objective.text = "下课去哪儿？" if l.completed else "班群有一条早八通知"
        ui.secondary.text = "M 选活动   ·   已完成 %d 项" % life.obtained.size() if l.completed else "J 查看报名   ·   M 选其他活动"
    if nav_key!="":
        route.find(loc,nav_pos)
        route.pin.visible = true
        route.pin.position = Places.xyz(nav_pos,2.19+.09*sin(time*3.6))
        ui.waypoint(nav_key,SHORT.get(nav_key,"目的地"),nav_pos,loc,yaw)
    else:
        route.clear()
        ui.marker.visible = false
    ui.mini.update_from(loc,yaw,other,nav_key,nav_pos,route.points)
    if ui.large_map:
        ui.large_map.update_from(loc,yaw,other,nav_key,nav_pos,route.points)
    var key := Places.nearest(mine.position)
    if key==nav_key and key!="":
        ui.marker.visible = false
    ui.nav_back.visible = nav_key!="" and life.active_gate<1 and key!=nav_key
    ui.nav_hint.text = "沿路线行走中   ·   松开 R 停下" if guiding else "按住 R 沿路线走"
    var hint_text: String = INTERACTIONS.get(key,"")
    if key=="usb" and l.drive!=0:
        hint_text = "查看早八进度"
    if key in ["usb","console"] and (session.my_id not in l.members or l.completed):
        hint_text = "查看班群通知"
    if key=="stage" and (nav=="stage" or l.completed or session.my_id not in l.members):
        hint_text = "参加课堂答辩"
    if key=="track" and life.active_gate>0:
        hint_text = ""
    if hint_text!="":
        hint_text = "E    "+hint_text
    if l.drive==session.my_id and l.members.size()==2 and other.distance_to(loc)<2.75:
        hint_text += "    F    交给队友"
    ui.hint_at(hint_text)
    world.update_props(l,life.active_gate)

func _process(dt: float) -> void:
    time += dt
    look_age += dt
    sync_mouse()
    if not session.active:
        menu_camera()
        return
    if showing_photo:
        return
    follow(dt)
    if ui.screen=="console":
        var l = session.lesson
        if last_state!=("%s-%s-%s" % [l.drive,l.powered,l.hdmi]):
            terminal()
    hud_timer -= dt
    if hud_timer <=0:
        hud_timer = .049
        refresh()
