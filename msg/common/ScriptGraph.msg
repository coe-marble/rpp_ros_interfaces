# Inspection snapshot for one RPP script on the namespace's rpp_layout topic.
# The source is the script runtime name, prefixed with its namespace when present.
string source

# Revision of this source's graph.
uint64 revision

# Ports owned by the script. Ports owned by a component are in that component's ports array.
rpp_ros_interfaces/NumericPort[] ports

# Component IDs and parent IDs are scoped to this source. Array order is unspecified.
rpp_ros_interfaces/ScriptComponent[] components

# Edges describing existing data routes within this script.
rpp_ros_interfaces/PortBinding[] bindings
