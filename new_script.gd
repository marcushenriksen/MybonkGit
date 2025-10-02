extends Node3D

func _ready():
	# Loop through all children of TerrainBody
	for child in get_children():
		# Check if the child has a MeshInstance3D (it might be a Node3D with a MeshInstance3D child)
		var mesh_instance = find_mesh_instance(child)
		if mesh_instance:
			# Get the AABB and dimensions
			var aabb = mesh_instance.get_aabb()
			var dimensions = aabb.size
			# Print the model name and its dimensions
			print("Model: ", child.name, " - Dimensions (width, height, depth): ", dimensions)

# Helper function to find a MeshInstance3D in a node or its children
func find_mesh_instance(node: Node) -> MeshInstance3D:
	# Check if the node itself is a MeshInstance3D
	if node is MeshInstance3D:
		return node
	# Otherwise, look through its children
	for child in node.get_children():
		if child is MeshInstance3D:
			return child
		# Recursively check grandchildren
		var found = find_mesh_instance(child)
		if found:
			return found
	return null
