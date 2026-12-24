extends RefCounted

var env: Environment
var sky: ProceduralSkyMaterial
var sun: DirectionalLight3D
var clouds: Node3D
var last_minute := -1
var lanterns := []
var bulbs := {}

func bulb(world: Node3D, p: Vector3,dimensions: Vector3,color: Color) -> void:
    var lamp=world.dynamic(world,"ball",p,dimensions,color)
    if color not in bulbs:
        var materials=world.material(color).duplicate()
        materials.emission_enabled=true
        materials.emission=color
        bulbs[color]=materials
    lamp.material_override=bulbs[color]

func setup(environment,material,light,sky_clouds) -> void:
    env = environment
    sky = material
    sun = light
    clouds = sky_clouds

func lantern(world: Node3D, position: Vector3, radius: float) -> void:
    var lamp := OmniLight3D.new()
    lamp.light_color = Color("ffaf62")
    lamp.position = position
    lamp.omni_range = radius
    lamp.light_energy = 0
    world.add_child(lamp)
    lanterns.append(lamp)

func sync(minute: float) -> void:
    if last_minute==int(minute): return
    last_minute=int(minute)
    var day := smoothstep(315.0,445.0,minute)*(1.0-smoothstep(1040.0,1170.0,minute))
    var glow := sin(day*PI)
    var horizon := Color("3e5179").lerp(Color("d6edf4"),day).lerp(Color("ffb087"),glow*.9)
    sky.sky_horizon_color = horizon
    sky.ground_horizon_color = horizon
    sky.sky_top_color = Color("172449").lerp(Color("579dd5"),day)
    sky.ground_bottom_color = Color("163f42").lerp(Color("a0bdad"),day)
    env.fog_light_color = horizon.darkened(.055)
    env.ambient_light_color = Color("95aed6").lerp(Color("e6f1ff"),day)
    env.ambient_light_energy = .36+.13*day
    sun.light_color = Color("8297d6").lerp(Color("fff0d8"),day).lerp(Color("ffb26e"),glow)
    sun.light_energy = .075+.265*day
    sun.rotation_degrees = Vector3(-29.0-30*day,34+(minute-450)*.135,0)
    clouds.visible = day>.5
    for bulb_material in bulbs.values():
        bulb_material.emission_energy_multiplier=.08+(1.0-day)*1.42
    for lamp in lanterns:
        lamp.light_energy = (1-day)*2.1
        lamp.visible = day<.995
