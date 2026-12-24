extends RefCounted

# Sphere sweep keeps the camera's near plane away from door frames.
var query := PhysicsShapeQueryParameters3D.new()
var shoulder := 0.0

func _init() -> void:
    var ball:=SphereShape3D.new()
    ball.radius=.205
    query.shape=ball
    query.collision_mask=1

func update(app,dt: float) -> void:
    var p=app.player()
    var camera: Camera3D=app.camera
    var base: Vector3=p.position+Vector3.UP*1.46
    var axis:=Basis.from_euler(Vector3(app.pitch,app.yaw,0.0))
    shoulder=lerpf(shoulder,.6 if app.focus_zoom else .28,1.0-exp(-dt*13))
    var desired: float=minf(2.55,app.desired_arm) if app.focus_zoom else app.desired_arm
    var offset:=axis.z*desired+axis.x*shoulder
    query.transform=Transform3D(Basis.IDENTITY,base)
    query.motion=offset
    var hit: PackedFloat32Array=app.get_world_3d().direct_space_state.cast_motion(query)
    var allowed:=maxf(.18,offset.length()*hit[0]-.015)
    app.arm=minf(allowed,lerpf(app.arm,allowed,1.0-exp(-dt*10)))
    p.model.visible=app.arm>.83
    camera.position=base+offset.normalized()*app.arm
    camera.rotation=Vector3(app.pitch,app.yaw,0)
    for id in app.session.people:
        if id!=app.session.my_id:
            var companion=app.session.people[id]
            var dist:=camera.position.distance_to(companion.tag.global_position)
            companion.tag.pixel_size=minf(.01,dist*.00093)
    var fov := 49.0 if app.focus_zoom else (69.0 if p.speed>6 else 65.0)
    camera.fov=lerpf(camera.fov,fov,1.0-exp(-dt*(12.0 if app.focus_zoom else 6.0)))
