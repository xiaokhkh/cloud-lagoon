#version 300 es
precision highp float;
in float opacity;
in float detail;
out vec4 pixel;
void main(){
    vec2 q=gl_PointCoord-.5;
    float d=length(q);
    float v=.24*exp(-18.*d*d);
    float halo=.39*exp(-200.*(d-.36)*(d-.36));
    float glint=.87*exp(-96.*dot(q-vec2(.149,-.226),q-vec2(.149,-.226)));
    float a=min(1.,mix(v,halo+glint+.065,detail))*opacity*(1.-smoothstep(.39,.49,d));
    if(detail>1.)a=(1.-smoothstep(.12,.486,d))*(.82+.26*glint)*opacity;
    pixel=vec4(vec3(.63,.915,1.)*a,a);
}
