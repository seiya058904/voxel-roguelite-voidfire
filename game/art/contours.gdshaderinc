// Unit stroke distance. The same circular caps, chords, and open slots as
// Encounter.Zone. Both the telegraph and the afterimage use this function.
float gong_distance(vec2 p, float arc_extent, float arc_aperture) {
	p = abs(p);
	float mid = (1.0 + arc_aperture) * 0.5;
	float high = sqrt(max(0.0,mid*mid - arc_extent*arc_extent));
	float radial = abs(length(p) - mid);
	float tip = length(p - vec2(arc_extent,high));
	return (p.x*high < arc_extent*p.y ? tip : radial) / max(0.001,1.0-mid);
}

float petal_distance(vec2 p, float arc_extent, float arc_aperture) {
	p = abs(vec2(p.x, p.y*(arc_extent+arc_aperture)));
	float sag = 1.0 - arc_aperture;
	float tangent = (arc_extent*arc_extent-sag*sag)/(2.0*sag);
	float radial = abs(length(vec2(p.x+tangent,p.y)) - tangent - sag);
	float tip = length(p - vec2(0.0,arc_extent));
	return (p.y*tangent > arc_extent*(p.x+tangent) ? tip : radial) / arc_aperture;
}
