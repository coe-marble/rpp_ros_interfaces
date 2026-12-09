# Source and destination NumericPort IDs in the enclosing ScriptGraph.
string from_port
string to_port

# Component whose interior contains this binding. Empty for bindings in the script itself.
string scope_component

# Optional field mappings. An empty list describes a port-level binding only.
rpp_ros_interfaces/PortFieldMapping[] fields
