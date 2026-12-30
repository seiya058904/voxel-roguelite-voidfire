#include "contours.gdshaderinc"

// The dark gap in a struck bell and the lens-shaped centre of a flower
// are real routes. Colour is restricted to the same arcs as the windup.
vec3 ceremony(vec2 p, float kind, float phase, float aperture, vec3 tint) {
	if (kind<34.5) {
		bool bell = kind<33.5;
		float d = bell ? gong_distance(p,phase,aperture) : petal_distance(p,phase,aperture);
		float aa = max(0.014,0.562*fwidth(d));
		float along = bell ? atan(abs(p.y),abs(p.x)+0.00001)*8.276 : p.y*5.24;
		float cut = abs(fract(along+0.5)-0.5);
		float hatch = 1.0-smoothstep(0.104,0.164,cut);
		float dotmark = length(vec2(cut*3.3,d*0.674));
		float rosette = 1.0-smoothstep(0.28,0.39,dotmark);
		float thread = 1.0-smoothstep(0.023,0.123+aa,d);
		float rim = 1.0-smoothstep(0.089,0.129+aa,abs(d-0.813));
		vec3 fill = tint*(0.519+0.339*hatch+1.057*rim+0.828*rosette);
		vec3 gold = bell ? vec3(1.0,0.677,0.164) : vec3(1.0,0.591,0.891);
		return (fill+gold*(thread*1.829+1.173*rosette))*(1.0-smoothstep(1.0-aa,1.0,d));
	}
	if (kind<35.5) {
		// Two bands of hot metal flow at different speeds along each channel.
		float d = length(vec2(p.x,max(0.0,abs(p.y)*(aperture+1.0)-aperture)));
		float u = p.y*(aperture+1.0)+aperture;
		float flow = 0.046*sin(u*3.16-25.4*phase)+0.061*sin(u*1.79-19.4*phase);
		float ridge = abs(abs(p.x+flow)-0.638);
		float crackle = grain(vec2((p.x+flow)*11.159,u*2.19-phase*13.4));
		float split = 1.0-smoothstep(0.019,0.079+fwidth(ridge),ridge);
		float core = exp(-18.4*(p.x-flow)*(p.x-flow));
		float cool = smoothstep(0.074,0.789,phase);
		float live = smoothstep(cool*0.531,cool*0.531+0.194,crackle);
		float crust = 1.0-smoothstep(0.79,0.839+0.16*crackle,d);
		vec3 heat = mix(vec3(0.657,0.018,0.001),vec3(1.0,0.102,0.005),live);
		heat += vec3(1.792,0.842,0.161)*(core*crackle*1.428+split*0.876);
		return heat*crust*(0.443+0.768*live);
	}
	float a = atan(p.y,p.x+0.00001);
	float r = length(p);
	float aa = max(0.006,fwidth(r));
	float cog = abs(fract(1.90986*a+0.5)-0.5);
	float gear = 1.0-smoothstep(0.274,0.336,cog);
	float stamp = abs(r-0.777-0.087*gear);
	float band = 1.0-smoothstep(0.033,0.052+aa,stamp);
	float hit = 1.0-pow(max(1.0-phase,0.0),3.0);
	float shock = exp(-97.6*(r-hit)*(r-hit));
	vec2 die = abs(p);
	float diamond = 1.0-smoothstep(0.028,0.053+aa,abs(die.x+die.y-0.391));
	vec3 anvil = tint*(0.413*gear+1.71*band+0.614*diamond);
	return (anvil+vec3(1.64,0.89,0.179)*(shock+0.716*diamond))*(1.0-smoothstep(0.912,1.0,r));
}
