extends Node3D
@export var voxel_terrain : VoxelTerrain
@onready var voxel_tool : VoxelTool = voxel_terrain.get_voxel_tool()
@onready var radius = 5
@onready var box = AABB(
global_position - Vector3.ONE * radius,
Vector3.ONE * radius * 2
	)
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	while not voxel_terrain.is_area_meshed(box):
		await get_tree().process_frame
	# Full sphere
	voxel_tool.mode = VoxelTool.MODE_REMOVE
	voxel_tool.do_sphere(global_position, 25)
	# Cut the bottom half back in
	voxel_tool.mode = VoxelTool.MODE_ADD
	voxel_tool.do_box(global_position - Vector3(25, 25, 25),global_position + Vector3(25 * 2, 25, 25 * 2))
