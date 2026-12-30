shader_type canvas_item;
uniform bool camp = false;
uniform float frame = 1.0;

void fragment() {
	vec2 p = UV;
	float water = camp ? step(.68,p.y)*step(.68,p.x) : step(.58,p.y)*step(.445,p.x);
	float wave = sin(floor(p.y*35.0)*1.2-TIME*2.4);
	vec2 drift = camp ? vec2(.006,.004) : vec2(.009,0.);
	vec4 scene = texture(TEXTURE,p+drift*wave*water);
	vec2 corner = abs((p-.5)*vec2(1.6,1.)) - vec2(.52,.22);
	float edge = .28-length(max(corner,vec2(0.)));
	if (frame>0.001) {
		float d = edge+.29*(1.-frame);
		if(d<0.) discard;
		if(d<.058) scene = d<.022 ? vec4(.24,.18,.2,1.) : vec4(1.,.96,.83,1.);
	}
	COLOR = vec4(scene.rgb,COLOR.a);
}
