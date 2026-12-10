uint8 DIRECTION_UNSPECIFIED=0
uint8 DIRECTION_INPUT=1
uint8 DIRECTION_OUTPUT=2

# Stable port identifier unique across the enclosing ScriptGraph.
string id

# Display name. Also used as the interface name for named ROS data streams.
string name

# Direction relative to the script or component that contains this port.
uint8 direction

# Optional display metadata.
string role

# Cap'n Proto interface and optional variant for a capability port.
# Both are empty on numeric ports. Capability ports have an empty layout.
string interface_type
string interface_variant

# Empty (value_count = 0, fields = []) for ports with no numeric layout.
rpp_ros_interfaces/NumericLayout layout

# Script boundary only. Both fields are empty for ports without a ROS topic.
string topic
string topic_type

# Zero means no horizon and requires empty offsets. Otherwise the offsets
# contain layout.value_count * horizon_length nanosecond offsets in scalar-major order.
uint32 horizon_length
uint64[] horizon_offsets_ns
