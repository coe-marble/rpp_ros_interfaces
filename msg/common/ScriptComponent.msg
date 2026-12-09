# Stable component identifier unique within the publishing script.
string id

# Parent component ID. Empty for a direct child of the script.
string parent_id

# Slot this component occupies within its parent or script.
string slot

# Configured component instance name used for display.
string name

# Registered plugin name.
string plugin

# Ports owned by this component.
rpp_ros_interfaces/NumericPort[] ports
