class_name TrackDef
extends Resource
## Data for one venue. TrackBuilder turns it into road, walls, checkpoints,
## start grid, sky and scenery when the track scene loads.

enum WallStyle { NONE, GUARD_RAIL, STONE_WALL, CONCRETE, HIGH_CONCRETE }
## What lies beyond the wall on one side of the road.
enum Roadside { FLAT, CLIFF_UP, DROP_DOWN, TOWN }
enum Scenery { ALPINE, COAST, TOWN, ARENA }

@export var id := ""
@export var display_name := ""

@export_group("Layout")
## Control points of the closed centreline, in race direction.
@export var points := PackedVector3Array()
## Bezier handles relative to each point. Empty arrays mean straight segments.
@export var handles_in := PackedVector3Array()
@export var handles_out := PackedVector3Array()
## Banking per point in degrees. Positive lowers the right edge (banks into a right turn).
@export var tilt_degrees := PackedFloat32Array()
## Distance along the centreline from the first point to the start/finish line, metres.
@export var start_offset := 0.0
@export var road_width := 11.0
@export var kerb_width := 0.9
@export var shoulder_width := 1.5
@export var kerbs_striped := false
@export var is_arena := false
## Run-off beyond the shoulder per point, metres, on each side. The walls stand at
## its outer edge. Empty arrays mean no run-off (walls at the shoulder edge).
@export var runoff_left := PackedFloat32Array()
@export var runoff_right := PackedFloat32Array()
## Raised kerbs per point: KERB_LEFT and KERB_RIGHT bits. Empty means none.
@export var kerb_flags := PackedByteArray()
## Collider group of the run-off strips, one of the surface groups cars know: "Grass" or "Dirt".
@export var runoff_group := "Grass"

const KERB_LEFT := 1
const KERB_RIGHT := 2

@export_group("Sides")
@export var wall_left: WallStyle = WallStyle.GUARD_RAIL
@export var wall_right: WallStyle = WallStyle.GUARD_RAIL
@export var side_left: Roadside = Roadside.FLAT
@export var side_right: Roadside = Roadside.FLAT
## Lowest ground level of the surrounding land (valley floor, sea bed).
@export var floor_y := -40.0
@export var scenery: Scenery = Scenery.ALPINE

@export_group("Mood")
@export var sky_top := Color(0.2, 0.3, 0.6)
@export var sky_horizon := Color(0.8, 0.6, 0.6)
@export var ground_color := Color(0.2, 0.2, 0.25)
## Sun height above the horizon and compass direction, degrees.
@export var sun_elevation := 10.0
@export var sun_azimuth := 0.0
@export var sun_color := Color(1.0, 0.8, 0.7)
@export var sun_energy := 1.0
## Depth fog, tinted close to the horizon colour: it starts fog_begin metres from
## the camera and reaches fog_density opacity (0..1) at fog_end.
@export var fog_color := Color(0.6, 0.6, 0.7)
@export var fog_density := 0.85
@export var fog_begin := 200.0
@export var fog_end := 900.0
@export var ambient_color := Color(0.4, 0.4, 0.5)
@export var ambient_energy := 0.6
@export var is_night := false
## Colour grade per channel: black maps to grade_lift, white to grade_gain.
@export var grade_lift := Color(0.0, 0.0, 0.0)
@export var grade_gain := Color(1.0, 1.0, 1.0)
## Distant skyline band around the venue (mountain range or hills); height 0 leaves it out.
@export var skyline_color := Color(0.3, 0.3, 0.4)
@export var skyline_height := 0.0

@export_group("Surfaces")
@export var asphalt_color := Color(0.28, 0.28, 0.3)
@export var shoulder_color := Color(0.35, 0.33, 0.28)
@export var land_color := Color(0.3, 0.35, 0.2)
@export var rock_color := Color(0.42, 0.38, 0.36)
## Road shader surface character: 0 mountain, 1 coast, 2 town, 3 arena.
@export var road_variant := 0
