# Source and destination NumericPort IDs in the enclosing ScriptGraph.
string from_port
string to_port

# Component whose interior contains this binding. Empty for bindings in the script itself.
string scope_component

# Optional numeric field mappings. Capability bindings use an empty list.
rpp_ros_interfaces/PortFieldMapping[] fields
