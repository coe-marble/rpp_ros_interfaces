# RPP ROS interfaces

ROS messages, services and actions shared by RPP control and estimation adapters.
This package contains definitions only; native plugin contracts remain in
`rpp_interfaces`. Coordinate kinds, quantities, units and status codes follow
version 1 of that shared contract.

Definitions are grouped by responsibility:

| Folder | Contents |
| --- | --- |
| `msg/common` | Script graphs, components, ports, bindings, numeric layouts, samples and goals |
| `msg/control` | Control status, mission monitors and navigation references |
| `msg/estimation` | Estimator inputs, estimates and status |
| `srv/control` | Reference interface ownership services |
| `srv/estimation` | Estimator reset and pose services |
| `action/control` | Wrench step experiments |

The source folders do not add ROS namespaces. Generated types follow standard
ROS naming, such as `rpp_ros_interfaces/msg/NumericSample` and
`rpp_ros_interfaces/srv/ResetEstimate`. CMake stages canonical `msg`, `srv` and
`action` paths during configuration; consumers use the exported package targets.

`ScriptGraph` describes one RPP script on `/<namespace>/rpp_layout` or `/rpp_layout`
without a namespace. Its source is the script runtime name, for example
`/jetski/control_script` or `control_script`. Publishers use transient-local QoS
and send complete snapshots. Consumers keep the latest graph for each source
on the topic.

Each `NumericPort` has an ID within the source and describes its direction,
role, and ordered fields. `ScriptGraph.ports` contains script boundary ports
and `ScriptComponent.ports` contains component ports. ROS boundary ports
advertise the fully qualified topic and message type. For `NumericSample`
streams, the topic and port name identify the values. A controller reference
with a prediction horizon additionally reports its sample offsets.
Capability ports declare an `interface_type` and may include an
`interface_variant`, such as `2D` for `rpp_interfaces::CostmapReader`.
They omit the numeric fields and use port-level bindings. The graph exports
the binding metadata while the capability transports its own values.

`ScriptGraph.components` describes the component hierarchy. Each entry has a
source-local `id`, a `parent_id` that is empty for a direct child of the script,
its parent-local `slot`, a configured instance `name`, and the registered
`plugin` name. `ScriptGraph.bindings` connects port IDs and can map fields
between them.

`NumericLayout` describes stored coordinate offsets and widths. Covariances
are row-major matrices in tangent order: a quaternion stores four xyzw values
and has three covariance coordinates. Field quantities fix SI units and frames
are explicit. Estimator ingress carries the advertised `layout_revision` so a
queued message cannot be interpreted using a replacement layout.
`input_dt_ns` is the input slew interval.

`EstimatorEstimate` provides one coherent state/covariance/reference-time
snapshot. `NumericSample` can additionally publish its state grouped by resource
for direct consumption by the control adapter. Each published resource has its
own entry in `ScriptGraph.ports`. Its name, meaning and published order remain
stable when an estimator's internal coordinate order changes.

Control definitions were copied from `marble_control_msgs`, with package-local
references updated to `rpp_ros_interfaces`. The ROS type names therefore change;
consumers must rebuild and use the new package.

From a ROS workspace:

```bash
colcon build --packages-select rpp_ros_interfaces
source install/setup.bash
```

Builds and tests have not been run during creation of this package.

## Vizanti ScriptGraph integration guide

The control and localization publishers each send a complete
`rpp_ros_interfaces/msg/ScriptGraph` snapshot on `/<namespace>/rpp_layout`
(for example, `/jetski/rpp_layout`) or `/rpp_layout` for the root namespace.

### Subscribe and index the snapshot

1. Update type discovery in `layout_graph_model.js` and the Layout Inspector
   template. Accept the canonical ROS type and the existing rosbridge spelling
   `rpp_ros_interfaces/ScriptGraph`. Keep the shared subscription and retained
   snapshot replay in `rpp_layout_stream.js`. The publishers use transient-local
   durability with depth one, so a client can open the inspector after startup.
2. Keep the latest complete snapshot per `source`. Replace that source's
   components, ports and bindings together. A publisher may restart with a
   lower `revision`. Use the source and object ID as the UI key across refreshes.
3. Index `components[]` by `id`. Resolve the hierarchy with `parent_id` after
   indexing all components. Read names, plugin names and slot labels from
   `name`, `plugin` and `slot`. Render components with zero ports too.
4. Index ports from both `ScriptGraph.ports[]` and every
   `ScriptComponent.ports[]`. Save the owner from the array containing the port.
   Port IDs are opaque and unique within a snapshot, including across owners.
   Component and port IDs may repeat in a different source. Validate the whole
   incoming snapshot before replacing the previous one. Check for duplicate
   IDs, unknown parents, hierarchy cycles, unsupported direction values, and
   binding endpoints or field indices that fail to resolve.

### Draw the script and component views

- In the script overview, draw the script's boundary inputs on the left,
  top-level components in slot columns, and script boundary outputs on the
  right. A script boundary port can also show its ROS topic and message type.
- Inside a component, draw that component's own input and output ports on the
  left and right, with its direct children between them. Make the view
  available for components that have ports even if they have no children.
  Keep breadcrumbs and selection keyed by the source and component or port ID.
- Use `NumericPort.direction` for the port's placement and label. The values
  are `1` for input, `2` for output and `0` for unspecified. Direction is
  relative to the owning component or script. An input may supply another
  component inside its owner, and an output may collect data from one.
  `role` is optional text for the inspector.
- Use `NumericLayout` to display the fields, offsets, widths, quantities and
  frames. A port with an empty numeric layout can still carry a ROS message or
  participate in a binding. Keep the port visible and omit the field list.

### Draw and inspect the bindings

In `layout_graph_topology.js`, create one directed edge per `PortBinding` by
resolving `from_port` and `to_port` in the same source. Draw it in the view
named by `scope_component`. An empty scope means the script overview. In that
overview, a wire can end on a top-level component's port even when the
component is closed. In a component view, a wire can connect the owner's
boundary ports and its direct children's ports.

A port click should show the incoming and outgoing bindings and their peer
ports. When a binding includes `fields[]`, look up each `from_field` and
`to_field` in the corresponding port's `layout.fields`. These are **field
indices**, while `NumericField.offset` is a position in the scalar data row.
Use the mapped field pair when a user selects a field. An empty `fields[]`
still produces a wire and a peer port in the inspector.

Use the same binding logic for both scripts. Remove inferred internal links
and inferred producer conflicts for `ScriptGraph`. A shared field name or a
matching `role` carries no wiring information. Multiple published edges may
end at the same port. A snapshot with `bindings: []` simply has no exported
internal wires. If support for the older `ScriptLayout` is kept during the
migration, keep its parser and behavior isolated from the new type.

### Draw ROS topic edges and attach live samples

Look for `topic` and `topic_type` on script boundary ports. Draw a ROS topic
node and connect it to each advertised boundary port using its direction.
Use topic name and ROS message type as the transport identity. For
`rpp_ros_interfaces/msg/NumericSample`, use the port's `name` as the
`interface_name` channel within that topic. Continue resolving live values
by topic and channel, with the layout's value count as a shape check.
For other ROS types, show the topic and type even when the inspector has no
message decoder.

A binding is a route description. Keep a live sample attached to the port
whose ROS stream supplied it. Internal ports can show their fields and peers
without displaying values from another port as their own.

### Example snapshot

This reduced example uses one numeric field and illustrative IDs. The source
and EKF are siblings. The port whose name appears on the EKF is
`measurement_0`. The binding identifies `SimGpsPose` as its producer.

```json
{
  "source": "/jetski/navigation_estimation",
  "revision": 1,
  "ports": [],
  "components": [
    {
      "id": "gps", "parent_id": "", "slot": "signal_source",
      "name": "SimGpsPose", "plugin": "rpp_ros2::RosPoseWithCovarianceStampedMeasurementSource",
      "ports": [
        {
          "id": "gps/pose", "name": "pose", "direction": 2, "role": "",
          "topic": "", "topic_type": "", "horizon_length": 0, "horizon_offsets_ns": [],
          "layout": {
            "value_count": 1,
            "fields": [
              {
                "name": "base.x", "coordinate_kind": 1, "quantity": 1,
                "offset": 0, "width": 1, "frame_id": "jetski/map",
                "child_frame_id": "jetski/base_link", "resource": "base"
              }
            ]
          }
        }
      ]
    },
    {
      "id": "ekf", "parent_id": "", "slot": "estimator",
      "name": "simulation_ekf", "plugin": "rpp_localization::Ekf",
      "ports": [
        {
          "id": "ekf/measurement_0", "name": "measurement_0", "direction": 1, "role": "",
          "topic": "", "topic_type": "", "horizon_length": 0, "horizon_offsets_ns": [],
          "layout": {
            "value_count": 1,
            "fields": [
              {
                "name": "base.x", "coordinate_kind": 1, "quantity": 1,
                "offset": 0, "width": 1, "frame_id": "jetski/map",
                "child_frame_id": "jetski/base_link", "resource": "base"
              }
            ]
          }
        }
      ]
    }
  ],
  "bindings": [
    {
      "from_port": "gps/pose", "to_port": "ekf/measurement_0", "scope_component": "",
      "fields": [{"from_field": 0, "to_field": 0}]
    }
  ]
}
```

With this input, draw `SimGpsPose.pose → simulation_ekf.measurement_0`. Click
`base.x` on either port to see the mapped field at the other end. Changing
either port's role or changing a field's display name leaves the wire in place.
Removing the binding removes the arrow even when both fields are called
`base.x`.

For the control view, the expected shape is
`navigation_reference → navigation_cascade → WaterjetAllocator_comp`, with
state supplied by the state provider. The visible edges correspond to the routes
exported in the snapshot. Between the two script overviews, the planar
`/jetski/state` ROS topic connects the localization boundary output to the
control boundary input.

Include a nested example where a component input supplies a child's input.
The same input appears on the parent card and on the left of the opened
component. Its outgoing wire appears only in the component view named by the
binding's scope. Also check a port-level binding without field pairs, two
sources with the same port IDs, and a valid snapshot with no bindings.
