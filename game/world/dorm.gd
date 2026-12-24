extends RefCounted

const IVORY = Color("fff3d8")
const TEAL = Color("28766b")
const WOOD = Color("bc8053")
const DENIM = Color("45648a")
const IRON = Color("334854")
const GOLD = Color("ffbf58")
const ORANGE = Color("df694c")

static func furnish(w) -> void:
    # A central aisle connects the two sleeping bays to the front door.
    w.b(10,2.96,41.6,3,.71,.12,TEAL)
    w.label(10,2.95,41.68,"7 栋   /   出 口",.31)
    w.b(10,.058,42.57,4.62,.02,1.75,TEAL)
    for n in [-1,1]:
        w.b(10+n*.31,.078,42.38,.87,.02,.105,IVORY,false,n*-.65)
    for k in 4:
        var x: float = [0.1,5.55,17.45,21.25][k]
        var z := 47.72 if k in [1,2] else 44.6
        var shade: Color = [ORANGE,TEAL,DENIM,GOLD][k]
        bed(w,x,z,shade)
        w.desk(x,51.92,2.53)
        for i in 4:
            w.b(x+.83,.89+i*.079,51.94,.54,.066,.33,IVORY if i%2 else shade,false,.12*i)
        w.b(x,1.13,52.08,.081,.56,.093,IRON)
        w.b(x,1.35,52.08,1.08,.69,.08,IRON)
        w.b(x,1.35,52.028,.99,.59,.038,shade)
        w.b(x,.87,51.8,.68,.03,.18,IRON)
        w.b(x-.85,1.11,51.92,.056,.51,.054,IRON)
        w.b(x-.85,1.39,51.92,.29,.14,.26,IVORY)
    for x in [2.22,14.6,19.53]:
        w.b(x,1.31,42.25,2.13,2.62,.97,WOOD,true)
        for i in [-1,1]:
            w.b(x+i*.51,1.33,42.758,.98,2.49,.06,Color("e1b778"))
            w.b(x+i*.15,1.38,42.81,.048,.35,.04,IRON)
            for j in 3:
                w.b(x+i*.54,2.24-j*.1,42.8,.55,.04,.02,WOOD)
    # Shared noticeboard, washing basket, houseplant, water bottles and study corner.
    w.b(10,2.39,53.08,5.73,2.24,.12,IRON)
    w.b(10,2.39,52.99,5.52,2.04,.09,TEAL)
    w.label(10,2.89,52.93,"本周值日    /    张 伟",.38,IVORY,PI)
    for i in 6:
        w.b(7.99+i*.78,2.03,52.905,.60,.81,.03,[GOLD,IVORY,ORANGE][i%3])
        w.b(7.99+i*.78,2.43,52.86,.22,.11,.04,IVORY)
    w.desk(14.35,45.38,2.67)
    w.chair(14.25,46.08)
    w.b(14.35,1.16,45.37,.86,.54,.07,IRON)
    w.b(14.35,1.16,45.414,.79,.46,.024,DENIM)
    w.b(14.35,.883,45.59,.83,.059,.32,IRON)
    for i in 3:
        w.b(15.25,.9+i*.08,45.55,.51,.078,.33,[TEAL,GOLD,IVORY][i],false,-i*.09)
    w.cylinder(Vector3(13.43,1.03,45.51),.103,.32,ORANGE)
    w.b(6.04,.063,47.83,3.48,.017,4.13,Color("cdab81"))
    w.b(14.48,.061,46.5,3.64,.015,3.93,Color("8299a1"))
    for x in [3.8,16.34]:
        w.cylinder(Vector3(x,.32,45.08),.34,.64,ORANGE)
        for j in 7:
            w.part("leaf",Vector3(x+sin(j)*.17,.79,45.08+cos(j)*.18),Vector3(.27,.64,.29),TEAL,Vector3(cos(j),0,sin(j)))
    w.indoor_light(Vector3(3.7,3.18,47.6))

static func bed(w,x: float,z: float,shade: Color) -> void:
    w.solid(Vector3(x,.52,z),Vector3(1.72,1.04,3.18))
    w.b(x,.54,z,1.72,.21,3.18,WOOD)
    w.b(x,.73,z,1.64,.18,3.11,IVORY)
    w.b(x,.88,z-.34,1.65,.19,2.26,shade)
    w.b(x,.9,z+1.1,1.21,.21,.56,IVORY)
    w.b(x,.99,z+.68,1.67,.11,.29,shade.lightened(.46))
    for s in [-1,1]:
        for e in [-1,1]:
            w.b(x+.82*s,.62,z+1.54*e,.09,1.24,.09,IRON)
        w.b(x,1.13,z+1.54*s,1.63,.11,.09,IRON)
        w.b(x,.3,z+.69*s,1.03,.39,.96,shade.darkened(.21))
