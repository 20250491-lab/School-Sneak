class_name LevelGraph
extends RefCounted
## Waypoint graph (from LevelData) used by the teacher for path-finding.

var astar := AStar2D.new()
var ids := {}  # node name -> astar id


func _init() -> void:
	var i := 0
	for node_name in LevelData.NODES.keys():
		ids[node_name] = i
		astar.add_point(i, LevelData.NODES[node_name])
		i += 1
	for e in LevelData.EDGES:
		astar.connect_points(ids[e[0]], ids[e[1]])
