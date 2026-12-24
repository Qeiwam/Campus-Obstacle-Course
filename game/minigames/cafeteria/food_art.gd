extends RefCounted

# Original vector artwork. All dimensions scale together for menu icons & serving tray.
const PALE = Color("fff5d7")
const INK = Color("2a3734")
const CORAL = Color("e87550")
const SKIN = Color("f3ad79")
const GREEN = Color("287754")

static func plate(v, center: Vector2, s: float, dish: Dictionary, fill := 1.0) -> void:
    v.oval(center+Vector2(0,8*s),Vector2(50,33)*s,Color("63391243"))
    v.oval(center+Vector2(0,4*s),Vector2(50,33)*s,Color("94b9b1"))
    v.oval(center,Vector2(50,33)*s,Color("fffdf3"))
    v.oval(center,Vector2(44,28)*s,Color("67ada2"))
    v.oval(center,Vector2(42,26.5)*s,Color("e5ebe1"))
    if fill<=0:
        return
    var factor := s*sqrt(fill)
    v.oval(center,Vector2(37,23)*factor,dish.color.darkened(.18))
    match dish.shape:
        "noodles":
            for i in 11:
                v.oval(center+Vector2(sin(i*4.3)*15,cos(i*2.3)*7)*factor,Vector2(19,4)*factor,dish.garnish if i%2 else Color("e4a951"),sin(i*4.8)*.54)
            for i in 5:
                v.oval(center+Vector2(cos(i*1.2)*22,sin(i*1.2)*13)*factor,Vector2(8,5)*factor,Color("995023") if dish.name=="牛肉面" else GREEN,i*.5)
        "bun":
            for i in 3:
                var p: Vector2 = center+Vector2(-17+i*17,7 if i!=1 else -10)*factor
                v.oval(p,Vector2(17,14)*factor,dish.color)
                v.oval(p-Vector2(0,3)*factor,Vector2(16,13)*factor,dish.garnish)
                for j in 6:
                    var d := Vector2.from_angle(j*TAU/6)
                    v.draw_line(p+d*2*factor,p+d*8*factor,dish.color,1.45*factor,true)
            return
        "drum":
            v.draw_line(center,center+Vector2(30,-11)*factor,PALE,8*factor,true)
            for k in [-1,1]:
                v.oval(center+Vector2(29,-11+k*4)*factor,Vector2(5,5)*factor,PALE)
            v.oval(center+Vector2(-8,2)*factor,Vector2(25,14)*factor,dish.color,-.35)
            v.oval(center+Vector2(-9,-4)*factor,Vector2(20,9)*factor,dish.garnish,-.35)
        _:
            var n := 43 if dish.shape=="rice" else 19
            for i in n:
                var frac := sqrt((i+.5)/float(n))
                var p := center+Vector2(cos(i*2.399)*31,sin(i*2.399)*16)*frac*factor
                var c: Color = dish.color if i%3 else dish.garnish
                var rot := sin(i*.8)*.68
                if dish.shape in ["strips","leaves","rice"]:
                    var dims: Vector2 = {"strips":Vector2(12,3.7),"leaves":Vector2(12,6),"rice":Vector2(5,3)}[dish.shape]
                    v.oval(p,dims*factor,c,rot)
                else:
                    v.box(p.x-7*factor,p.y-5*factor,14*factor,13*factor,c.darkened(.20),maxi(1,roundi(3*factor)))
                    v.box(p.x-7*factor,p.y-7*factor,14*factor,11*factor,c,maxi(1,roundi(3*factor)))
                    v.oval(p-Vector2(2,4)*factor,Vector2(4,1.5)*factor,c.lightened(.33),rot)
    if dish.name!="米饭":
        for i in 9:
            v.oval(center+Vector2(cos(i*2.4)*25,sin(i*.972)*11)*factor,Vector2(3,1.8)*factor,GREEN if i%3 else CORAL,i*1.13)

static func aunt(v,center: Vector2,s: float,smile := 1.0) -> void:
    v.oval(center+Vector2(0,67)*s,Vector2(64,39)*s,Color("f9f1df"))
    v.oval(center+Vector2(0,78)*s,Vector2(46,44)*s,Color("187362"))
    for k in [-1,1]:
        v.draw_line(center+Vector2(k*32,29)*s,center+Vector2(k*25,64)*s,Color("187362"),9*s,true)
    v.oval(center,Vector2(46,44)*s,INK)
    for k in [-1,1]:
        v.oval(center+Vector2(k*39,9)*s,Vector2(9,12)*s,SKIN)
    v.oval(center+Vector2(0,8)*s,Vector2(39,37)*s,Color("ffca92"))
    v.oval(center+Vector2(-18,-20)*s,Vector2(26,12)*s,INK,-.47)
    v.oval(center+Vector2(20,-21)*s,Vector2(23,13)*s,INK,.41)
    for k in [-1,1]:
        var p := center+Vector2(k*16,7)*s
        v.oval(p,Vector2(3.3,4.8)*s,INK)
        v.oval(p+Vector2(8*k,10)*s,Vector2(7.6,3.8)*s,CORAL)
        v.oval(p-Vector2(0,9)*s,Vector2(6,1.8)*s,INK,k*.14*smile)
    v.draw_arc(center+Vector2(0,16)*s,12*s,.53,2.61,14,INK,2.8*s,true)
    for k in [-1,1,0]:
        v.oval(center+Vector2(k*25,-42+abs(k)*8)*s,Vector2(27,22)*s,Color("fffcf3"))
    v.box(center.x-43*s,center.y-31*s,86*s,15*s,Color("ffeec7"),roundi(5*s))
    v.oval(center+Vector2(0,-23)*s,Vector2(5.5,5.5)*s,CORAL)
