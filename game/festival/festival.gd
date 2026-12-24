extends RefCounted
## Room order matches the six existing door indices. Keep it stable in saves.
const ROOMS := ["Ferry Post","Button Loft","Mill Bakery","Lotus Garden","Book Nook","Tiger Den"]
const SETS := ["post","sewing","bakery","garden","library","dance"]
const CAST := ["Ollie","Mittens","Rusty","Fern","Luna","Tavi"]
const GAMES := ["Parcel Post","Button Pairs","Muffin Mix","Grow a Garden","Missing Letters","Copy the Dance"]
const TINT := ["#5be0ff","#ff8bb8","#ffb04b","#79e798","#bfa1ff","#ff886a"]
const ICON := ["star","heart","triangle","flower","diamond","circle"]
const STORY := [
	["Ollie mixed up the parcels!", "Count the dots and tap the matching number."],
	["Mittens lost her buttons!", "Turn over two at a time to find matching pairs."],
	["Rusty needs more muffins!", "Pick the tray that fills every empty spot."],
	["Fern wants flowers for the parade.", "Tap the seed, the sprout, then the flower."],
	["Luna’s picture book is missing letters!", "Listen, then tap the missing letter."],
	["Tavi has a dance for the parade!", "Watch the lights, then tap in the same order."]
]
const ENDINGS := [
	["All aboard!", "Ollie’s lantern is ready to sail!"],
	["Every button has a buddy!", "Look at that pink glow!"],
	["The muffins are ready!", "The mill is glowing!"],
	["Look what grew!", "A lantern for the garden!"],
	["Every word is back!", "Luna can read by lantern light!"],
	["What a dance!", "Tavi’s lantern is shining!"]
]
const TASK := [
	"Count the dots. Tap the number.",
	"Find two matching buttons.",
	"How many muffins are missing?",
	"Seed, sprout, then flower.",
	"Tap the missing letter.",
	"Tap the lights in order."
]
const WORDS := ["cat","box","jam"]
const CUES := ["What letter starts cat?", "What letter ends box?", "What goes in the middle of jam?"]
const GAP := [0,2,1]
const DOOR := Vector2(111,67)
const LIST := Vector2(1155,67)
const NEXT := Vector2(1010,618)
const LIST_PLAY := Vector2(640,658)
const RETELL := Vector2(137,612)
const LANTERN := Vector2(340,74)
const MENU_LAMPS := Vector2(640,682)
const Toy = preload("res://world/toys.gd")


static func portrait(i:int) -> Vector2:
	return Vector2(640+(i%3-1)*365,204 if i<3 else 445)


static func lantern(parent:Node3D,id:int,lit:bool) -> Node3D:
	var holder := Node3D.new()
	parent.add_child(holder)
	var tint: String = TINT[id] if lit else "#91798a"
	var bulb := Toy.ball(holder,Vector3.ZERO,Vector3(.436,.516,.436),tint)
	if lit:
		var glass := Toy.paint(tint).duplicate() as StandardMaterial3D
		glass.emission_enabled=true
		glass.emission=Color(tint)
		glass.emission_energy_multiplier=.42
		bulb.material_override=glass
	for side in [-1,1]:
		Toy.ball(holder,Vector3(0,side*.416,0),Vector3(.33,.117,.33),"#753548")
		Toy.ball(holder,Vector3(0,side*.39,0),Vector3(.346,.067,.346),Toy.GOLD)
	Toy.piece(holder,ICON[id],Vector3(0,0,.428),.201,"#fff7c2" if lit else "#ccbac1")
	Toy.ball(holder,Vector3(0,-.594,0),Vector3(.077,.137,.077),Toy.GOLD)
	return holder


static func ring(parent:Node3D,radius:float,tint:String) -> Node3D:
	var torus := TorusMesh.new()
	torus.inner_radius=radius-.042
	torus.outer_radius=radius+.042
	torus.rings=32
	torus.ring_segments=6
	return Toy.add(parent,torus,Vector3.ZERO,tint)
