// Common coordinate system for the moving air-water interface.
uniform highp sampler2D grid;
uniform vec2 extent;
uniform vec4 touchBall;
float level(){return mix(.446,.466,wide);}
vec4 waveAt(vec2 xz) {
    vec2 coord=(xz+vec2(extent.x*.5,.078))/extent;
    return (textureLod(grid,coord,0.)*255.-128.)/vec4(5300.,182.,182.,28000.);
}
vec3 waterEdge(float x) {
    vec4 q=waveAt(vec2(x,0.));
    vec4 a=vec4(29.,52.,89.,143.)*x+vec4(1.21,-1.58,1.95,-2.14)*t+vec4(2.8,.55,1.04,4.72);
    vec4 scale=vec4(.00175,.00121,.00059,.00034);
    float high=dot(sin(a),scale);
    float tilt=dot(cos(a),scale*vec4(29.,52.,89.,143.));
    float capillary=bell((touchBall.y-level())/.028);
    float push=capillary*bell((x-touchBall.x)/max(.002,touchBall.z*.85));
    return vec3(level()-high-.014*tanh(q.x*76.)+.0033*push,tilt+q.y,q.z);
}
