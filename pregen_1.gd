extends Node3D
@export var voxel_terrain : VoxelTerrain
@onready var voxel_tool : VoxelTool = voxel_terrain.get_voxel_tool()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	voxel_tool.mode = VoxelTool.MODE_REMOVE
	voxel_tool.do_sphere(position, 5)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
