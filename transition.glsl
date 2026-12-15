uniform sampler2D mist;
void main(){
    float r=length(uv-orb);
    float k=smoothstep(.0,1.,phaseTime);
    float w=1.-smoothstep(-.24,.24,r+.24-k*(length(vec2(ratio*.8,.9))+.48));
    pixel=vec4(texture(mist,vec2(st.x,1.-st.y)).rgb,1.)*(1.-w);
}
