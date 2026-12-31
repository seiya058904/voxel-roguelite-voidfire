shader_type spatial;
render_mode unshaded;

// Opaque voxel lighting. Alpha is the energy of each piece, not opacity.
// Feed linear HDR values directly into the unshaded pass for the bloom mask.
#include "pulse.gdshaderinc"
