#version 300 es
precision highp float;
in vec2 membrane;
in float light;
in float side;
in float part;
uniform vec4 animal,shape;
out vec4 pixel;
void main(){
    float u=membrane.x;
    float v=membrane.y;
    float spread=smoothstep(.065,.69,shape.y);
    float film=sin(v*(part<1.5?69.:48.)+1.15*u+.46*sin(animal.z-v*5.));
    float line=pow(.5+.5*film,4.)*(1.-smoothstep(.024,.109,fwidth(v)));
    float edge=min(1.-u,min(v,1.-v));
    float border=exp(-edge*24.);
    float rib=.42+.11*cos(v*18.+u*3.+animal.z)*u+.26*line+.22*border;
    float depth=mix(.58,.95,smoothstep(.009,.023,shape.x));
    float alpha=(.69-.34*u+rib*.45)*smoothstep(0.,.064,edge)*spread*shape.z*depth;
    vec3 c=mix(vec3(.32,.436,.652),vec3(1.046,.967,.993),light);
    c+=vec3(.128,.152,.156)*(line+border*.45);
    c+=vec3(.068,-.037,-.09)*max(.0,1.-u*1.55);
    float face=abs(cos(animal.x));
    if(part>1.5) alpha*=.91;
    if(part<1.5)alpha*=.51+.49*smoothstep(.05,.7,face);
    pixel=vec4(c*alpha,alpha);
}
