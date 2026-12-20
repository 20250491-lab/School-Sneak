class_name LevelData
extends RefCounted
## Level data that is still kept in code for map.jpeg (1247 x 800): the teacher's
## waypoints, patrol route and path-finding graph.
## Walls, pages, students, player, teacher and the escape zone are now real nodes
## in scenes/main.tscn - move them in the editor. Press F1 in the game to see the
## walls (red) and waypoints (cyan).

const MAP_SIZE := Vector2(1247, 800)

# The teacher starts at this waypoint (his position in main.tscn must match it).
const VILLAIN_START_NODE := "libc"

# Waypoints the teacher walks between (and uses to path-find while chasing).
const NODES := {
	"out": Vector2(555, 725),
	"door": Vector2(555, 650),
	"h1": Vector2(555, 588),
	"l1": Vector2(400, 590),
	"l6": Vector2(330, 560),
	"l5": Vector2(330, 518),
	"cl2door": Vector2(280, 518),
	"cl2in": Vector2(170, 518),
	"l2": Vector2(468, 450),
	"l3": Vector2(447, 390),
	"dlib": Vector2(447, 345),
	"liba": Vector2(447, 245),
	"libb": Vector2(350, 235),
	"libc": Vector2(565, 240),
	"l4": Vector2(330, 380),
	"cl1door": Vector2(280, 380),
	"cl1in": Vector2(170, 380),
	"h2": Vector2(603, 568),
	"cl3door": Vector2(603, 520),
	"cl3in": Vector2(603, 430),
	"h3": Vector2(700, 568),
	"h4": Vector2(806, 568),
	"gymdoor": Vector2(806, 521),
	"gym1": Vector2(806, 440),
	"gym2": Vector2(743, 320),
	"gymcorr": Vector2(743, 268),
	"caf1": Vector2(743, 215),
	"caf2": Vector2(870, 215),
}

const EDGES := [
	["out", "door"], ["door", "h1"], ["h1", "l1"], ["h1", "h2"],
	["l1", "l6"], ["l6", "l5"], ["l5", "cl2door"], ["cl2door", "cl2in"],
	["l1", "l2"], ["l2", "l3"], ["l3", "dlib"], ["dlib", "liba"],
	["liba", "libb"], ["liba", "libc"], ["l3", "l4"], ["l4", "cl1door"],
	["cl1door", "cl1in"], ["h2", "cl3door"], ["cl3door", "cl3in"],
	["h2", "h3"], ["h3", "h4"], ["h4", "gymdoor"], ["gymdoor", "gym1"],
	["gym1", "gym2"], ["gym2", "gymcorr"], ["gymcorr", "caf1"], ["caf1", "caf2"],
]

# The teacher's patrol loop (waypoint names) and where he stops to look around.
const PATROL := [
	"h1", "l1", "l2", "l3", "dlib", "liba", "libb", "liba", "libc", "liba", "dlib",
	"l3", "l4", "cl1door", "cl1in", "cl1door", "l4", "l3", "l2", "l1", "l6", "l5",
	"cl2door", "cl2in", "cl2door", "l5", "l6", "l1", "h1", "h2", "cl3door", "cl3in",
	"cl3door", "h2", "h3", "h4", "gymdoor", "gym1", "gym2", "gymcorr", "caf1", "caf2",
	"caf1", "gymcorr", "gym2", "gym1", "gymdoor", "h4", "h3", "h2",
]
const PATROL_PAUSE_AT := ["cl1in", "cl2in", "cl3in", "libb", "libc", "caf2", "gym1"]
const PATROL_PAUSE_TIME := 1.7
