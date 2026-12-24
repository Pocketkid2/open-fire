class_name Surface
## What the world is made of, as far as a bullet is concerned, and what it takes
## to get through it. EVERY NUMBER THERE IS TO ADJUST ABOUT SHOOTING THROUGH
## THINGS IS IN THIS FILE, apart from the muzzle velocities, which are in
## content/weapons/.
##
##   momentum = mass of the bullet x its speed           (kg x m/s = N s)
##   cost     = toughness of the material x its thickness x area of the bullet
##
## A bullet that meets something gets through if it has more momentum than that
## costs, and flies on with the rest. Its mass stays the same, so its speed drops
## by the same share, and so does its damage. One that has too little is stuck.
## The area is 1 but for what is much wider than a bullet (WeaponDef.area): slugs.
##
## tools/wallbang.sh works out docs/WALLBANG.md from this: what every gun gets
## through, and what is left of it on the other side.

## GROUND is grass, sand, earth and tiles, which are as tough as concrete.
## PLANT is leaves and hay, which are thin twigs of wood. BODY is a player.
## CARPET is as tough as wood.
enum { CONCRETE, METAL, WOOD, GLASS, GROUND, PLANT, BODY, CARPET }
const NAMES: Array[String] = ["concrete", "metal", "wood", "glass", "ground", "plant", "body", "carpet"]

## Momentum one centimetre takes, in N s. GROUND goes by CONCRETE, PLANT and CARPET
## by WOOD. A server can be started with others: --toughness=wood:0.2,metal:1
const TOUGHNESS := {
	CONCRETE: 0.5,
	METAL: 0.8,
	WOOD: 0.12,
	GLASS: 0.05,
	BODY: 0.25,
}

## What one bullet weighs, in grams, by WeaponDef.ammo_type. For a shell it is
## all of the shot in it, which its pellets share.
const MASS := {
	"4.6 mm": 2.6,
	"9 mm": 5.8,
	"5.56 mm": 5.0,
	".357": 8.1,
	"7.62 mm": 9.5,
	".50": 9.0,
	"12.7 mm": 45.0,
	"12 gauge": 32.0,
}

## Even the thinnest sheet costs a bullet this much, in N s.
const LEAST := 0.01

## The toughness in force: TOUGHNESS, unless the server says otherwise.
static var toughness := _standard()


static func _standard() -> PackedFloat32Array:
	return PackedFloat32Array([TOUGHNESS[CONCRETE], TOUGHNESS[METAL], TOUGHNESS[WOOD], TOUGHNESS[GLASS], TOUGHNESS[CONCRETE], TOUGHNESS[WOOD], TOUGHNESS[BODY], TOUGHNESS[WOOD]])


## The momentum it takes to go through `metres` of `material`, in N s.
static func cost(material: int, metres: float) -> float:
	return toughness[material] * metres * 100.0


## How many metres of `material` take all of `momentum`.
static func depth(material: int, momentum: float) -> float:
	return momentum / (toughness[material] * 100.0)


## Change the toughness by a list such as "wood:0.2,metal:1", or back to the
## standard one for whatever is not in it. Returns what could not be understood.
static func use(list: String) -> PackedStringArray:
	toughness = _standard()
	var odd := PackedStringArray()
	for entry in list.split(",", false):
		var material := NAMES.find(entry.get_slice(":", 0).strip_edges().to_lower())
		var number := entry.get_slice(":", 1).strip_edges()
		if material < 0 or not entry.contains(":") or not number.is_valid_float() or number.to_float() <= 0.0:
			odd.append(entry)
			continue
		toughness[material] = number.to_float()
		if material == CONCRETE and not list.contains("ground"):
			toughness[GROUND] = toughness[CONCRETE]
		if material == WOOD:
			for other: int in [PLANT, CARPET]:
				if not list.contains(NAMES[other]):
					toughness[other] = toughness[WOOD]
	return odd


# ------------------------------------------------------------------ what a body is made of

## The faces of a body, each plane once.
static func distinct(cuts: Array[Plane]) -> Array[Plane]:
	var out: Array[Plane] = []
	for cut in cuts:
		if not out.any(func(p: Plane) -> bool: return p.normal.dot(cut.normal) > 0.9999 and absf(p.d - cut.d) < 0.001):
			out.append(cut)
	return out


## A solid is either that all the way through, or a hollow thing with a skin so
## many metres thick: a crate, a car, a container, a partition. A bullet pays for
## the skin where it goes in and where it comes out, and nothing in between.
const META := &"made_of"
## The faces of the shapes of a body that are not boxes, one list for each shape.
const META_PLANES := &"planes"


## Say what `body` is made of: [material, skin] for every one of its shapes, or
## one pair for all. A skin of 0 is solid all through.
static func dress(body: CollisionObject3D, made_of: PackedFloat32Array) -> void:
	body.set_meta(META, made_of)


static func _at(body: Object, shape: int) -> int:
	var made_of: PackedFloat32Array = body.get_meta(META)
	return shape * 2 if made_of.size() > shape * 2 else 0


## The material of a shape of `body`. What nobody has said anything about is concrete.
static func of(body: Object, shape := 0) -> int:
	if body is GlassPane:
		return GLASS
	return int((body.get_meta(META) as PackedFloat32Array)[_at(body, shape)]) if body.has_meta(META) else CONCRETE


## How thick the skin of a shape of `body` is, in metres. 0 when it is solid.
static func skin_of(body: Object, shape := 0) -> float:
	return (body.get_meta(META) as PackedFloat32Array)[_at(body, shape) + 1] if body.has_meta(META) else 0.0


## What flies off it when a bullet goes in.
const DUST: Array[Color] = [
	Color(0.7, 0.69, 0.67), Color(1.0, 0.82, 0.45), Color(0.62, 0.44, 0.26), Color(0.8, 0.9, 1.0),
	Color(0.55, 0.47, 0.35), Color(0.35, 0.5, 0.22), Color(1.0, 0.95, 0.8), Color(0.5, 0.34, 0.3),
]
