extends Resource
class_name SkinDefinition

@export var title: String
@export var armor_color: Color
@export var accent_color: Color
@export var camouflage: bool = false
@export var pattern: String = "stripes"
@export var unit_number: String = "01"
## Feet and upper arms. Black: a shade of the armour.
@export var second_color := Color(0, 0, 0, 0)
@export var camo_color := Color(0, 0, 0, 0)
@export var camo_light_color := Color(0, 0, 0, 0)
@export var camo_size := 0.8
@export var camo_amount := 0.75
## Colour of visor and lamps, alpha 0 leaves them as they are.
@export var light_color := Color(0.36, 0.9, 0.97, 0.0)
## What hangs on the mech: "wraps", "rags", "lamps", "spikes".
@export var extras := PackedStringArray()
