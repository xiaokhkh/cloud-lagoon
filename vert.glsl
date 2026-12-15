#version 300 es
precision highp float;
uniform vec4 rect;
uniform float ratio,off;
out vec2 uv;
out vec2 st;
void main(){
    st=vec2(gl_VertexID&1,gl_VertexID>>1);
    vec2 p=2.*st-1.;
    uv=rect.xy+p*rect.zw;
    gl_Position=off>.5?vec4(p,0.,1.):vec4(uv.x*2./ratio,1.-2.*uv.y,0.,1.);
}
