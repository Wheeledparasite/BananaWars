## Headgear. Purely cosmetic, one draw call each, worn by players and bots.
extends RefCounted
const Art := preload("res://src/Art.gd")
const NAMES := ["NONE","TOP HAT","CROWN","CHEF","COWBOY","PROPELLER","TRAFFIC CONE","HALO","VIKING","PARTY","RUBBER DUCK","WIZARD"]

## Builds a hat on `parent`. The origin sits on the crown of the head.
static func make(parent: Node, index: int, accent: Color) -> Node3D:
	if index<=0 or index>=NAMES.size(): return null
	var hat := Art.group(parent)
	var spinner: Node3D
	match index:
		1:
			Art.turned(hat,[Vector2(0,0),Vector2(.42,0),Vector2(.44,.025),Vector2(.42,.05),Vector2(.27,.055),Vector2(.27,.16),Vector2(.285,.5),Vector2(.27,.53),Vector2(0,.53)],Color("28222e"),Art.CREAMY)
			Art.turned(hat,[Vector2(.275,.06),Vector2(.285,.07),Vector2(.287,.17),Vector2(.275,.18)],accent,Art.GLOSS)
		2:
			Art.turned(hat,[Vector2(.24,0),Vector2(.29,.0),Vector2(.3,.06),Vector2(.29,.13),Vector2(.24,.13)],Color("ffc62b"),Art.GILT)
			for i in 7:
				var a := TAU*i/7.0
				var way := Vector3(cos(a),0,sin(a))
				Art.finish(Art.beam(hat,way*.275+Vector3.UP*.1,way*.33+Vector3.UP*.3,.085,Color("ffc62b")),Art.GILT)
				Art.finish(Art.oval(hat,way*.335+Vector3.UP*.33,Vector3.ONE*.095,accent if i%2 else Color("4ad7ff")),Art.GLOSS)
			Art.finish(Art.oval(hat,Vector3.UP*.08,Vector3(.5,.3,.5),Color("b01f4b")),Art.CREAMY)
		3:
			Art.turned(hat,[Vector2(.25,0),Vector2(.27,.02),Vector2(.27,.2),Vector2(.25,.22)],Color("fffaf0"),Art.CREAMY)
			for i in 6:
				var a := TAU*i/6.0
				Art.finish(Art.oval(hat,Vector3(cos(a)*.18,.34,sin(a)*.18),Vector3(.34,.34,.34),Color("fffaf0")),Art.CREAMY)
			Art.finish(Art.oval(hat,Vector3.UP*.42,Vector3(.42,.34,.42),Color("fffaf0")),Art.CREAMY)
		4:
			var rows := []
			for i in 3:
				var r: float = [.2,.4,.56][i]
				var row := []
				for j in 25:
					var a := TAU*j/24.0
					row.append(Vector3(cos(a)*r,.03+.2*pow(absf(cos(a)),2.0)*(r-.2)*1.6-.05*pow(absf(sin(a)),2.0)*(r-.2),sin(a)*r*.92))
				rows.append(row)
			var brim := Art.surface(rows)
			Art.part(hat,brim,Vector3.ZERO,Vector3.ONE,Color("a5622f"))
			Art.part(hat,brim,Vector3.UP*.02,Vector3(1,-1,1),Color("7c4520"))
			Art.turned(hat,[Vector2(.28,.0),Vector2(.27,.1),Vector2(.24,.3),Vector2(.17,.35),Vector2(.0,.29)],Color("a5622f"))
			Art.turned(hat,[Vector2(.28,.03),Vector2(.29,.05),Vector2(.28,.11),Vector2(.27,.12)],accent,Art.GLOSS)
		5:
			for i in 6:
				var a := TAU*i/6.0+PI/6
				Art.finish(Art.oval(hat,Vector3(cos(a)*.1,.02,sin(a)*.1),Vector3(.38,.42,.38),[Color("ff4d4d"),Color("ffd23e"),Color("35a7ff")][i%3]),Art.CREAMY)
			Art.finish(Art.oval(hat,Vector3(0,.02,-.25),Vector3(.36,.05,.34),Color("35a7ff")),Art.GLOSS)
			Art.disc(hat,Vector3.UP*.3,.05,.16,Color("ffd23e"))
			spinner = Art.group(hat,Vector3.UP*.38)
			spinner.name = "Spinner"
			for s in [-1,1]:
				Art.finish(Art.oval(spinner,Vector3(s*.2,0,0),Vector3(.38,.03,.12),Color("ff4d4d")),Art.GLOSS).rotation.x = s*.35
			Art.oval(spinner,Vector3.ZERO,Vector3.ONE*.08,Color("ffd23e"))
		6:
			Art.finish(Art.bevel(hat,Vector3.UP*.02,Vector3(.74,.06,.74),Color("ff6a1c")),Art.GLOSS)
			Art.turned(hat,[Vector2(.29,.04),Vector2(.22,.24)],Color("ff6a1c"),Art.GLOSS)
			Art.turned(hat,[Vector2(.22,.24),Vector2(.16,.44)],Color("fff8ea"),Art.GLOSS)
			Art.turned(hat,[Vector2(.16,.44),Vector2(.1,.62),Vector2(.05,.8),Vector2(.0,.8)],Color("ff6a1c"),Art.GLOSS)
		7:
			var hoop := Art.ring(hat,Vector3.UP*.36,.34,.09,Color("fff0a0"),true)
			hoop.scale.y = .6
			Art.finish(hoop,Art.GLOW)
		8:
			Art.turned(hat,[Vector2(.3,0),Vector2(.31,.06),Vector2(.28,.2),Vector2(.17,.33),Vector2(0,.38)],Color("9aa3ad"),Art.METAL)
			Art.turned(hat,[Vector2(.31,0),Vector2(.325,.02),Vector2(.325,.08),Vector2(.31,.1)],Color("c98f2c"),Art.GILT)
			for s in [-1,1]:
				var p := Vector3(s*.28,.1,0)
				for i in 6:
					var q := p+Vector3(s*(.1-.018*i),.03+.022*i,0)
					Art.finish(Art.beam(hat,p,q,.13-.018*i,Color("fff1d2")),Art.GLOSS)
					p = q
		9:
			Art.turned(hat,[Vector2(.25,0),Vector2(.0,.66)],accent,Art.STRIPE)
			for i in 7: Art.oval(hat,Vector3(cos(i*.9),0,sin(i*.9)).normalized()*.03+Vector3.UP*.67,Vector3(.05,.17,.05),Color.from_hsv(i/7.0,.7,1.0)).rotation=Vector3(i*.7,i,i*1.3)
		10:
			Art.finish(Art.oval(hat,Vector3(0,.13,.02),Vector3(.5,.34,.58),Color("ffd21f")),Art.GLOSS)
			Art.finish(Art.oval(hat,Vector3(0,.4,-.12),Vector3.ONE*.34,Color("ffd21f")),Art.GLOSS)
			Art.finish(Art.oval(hat,Vector3(0,.37,-.31),Vector3(.18,.07,.16),Color("ff7a1c")),Art.GLOSS)
			for s in [-1,1]: Art.finish(Art.oval(hat,Vector3(s*.1,.45,-.25),Vector3(.06,.08,.05),Art.INK),Art.GLOSS)
		11:
			Art.turned(hat,[Vector2(0,.0),Vector2(.47,.02),Vector2(.48,.04),Vector2(.28,.07),Vector2(.24,.16),Vector2(.13,.5)],Color("5b34c9"),Art.CREAMY)
			var tip := Art.turned(hat,[Vector2(.13,0),Vector2(.07,.24),Vector2(.0,.36)],Color("5b34c9"),Art.CREAMY)
			tip.position = Vector3(0,.5,0)
			tip.rotation = Vector3(.55,0,.25)
			Art.turned(hat,[Vector2(.28,.06),Vector2(.29,.08),Vector2(.265,.15),Vector2(.25,.15)],Color("ffd23e"),Art.GILT)
			for i in 6:
				var a := TAU*i/6.0
				Art.finish(Art.box(hat,Vector3(cos(a)*.2,.26+.05*(i%2),sin(a)*.2),Vector3.ONE*.06,Color("ffe98a")),Art.GLOW).rotation=Vector3(.7,a,.7)
	var key := "hat%d_%s"%[index,accent.to_html(false) if index in [1,2,4,9] else ""]
	if spinner: Art.bake(spinner,[],key+"s")
	Art.bake(hat,[spinner] if spinner else [],key)
	return hat
