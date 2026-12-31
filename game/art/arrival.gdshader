shader_type spatial;
render_mode unshaded;

void vertex() {
	VERTEX.xz += UV * INSTANCE_CUSTOM.r;
	COLOR = vec4(0.98, 0.06, 0.26, 0.4);
}

#include "pulse.gdshaderinc"
