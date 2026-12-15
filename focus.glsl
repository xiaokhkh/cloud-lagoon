uniform sampler2D mist;
vec4 sampleWool(vec2 p){
    return texture(mist,vec2(p.x,1.-p.y));
}
void main(){
    float z=smoothstep(.65,.76,st.y);
    float blur=mix(.00062,.00195,z)+.00047*(1.-smoothstep(.42,.51,st.y));
    if(night>.5)blur=.00054+.00073*z+.00025*(1.-smoothstep(.47,.544,st.y));
    vec2 d=vec2(blur/ratio,blur);
    vec2 off=vec2(d.x,-d.y);
    vec2 pt=st;
    float lens=0., wet=0., rim=0.;
    if(night>.5 && abs(uv.y-level())<.103 && touchBall.z>.0){
        vec3 meniscus=waterEdge(uv.x);
        float u=uv.y-meniscus.x;
        float film=bell((u-.0015)/.0022);
        wet=smoothstep(-.0006,.0014,u)*(1.-smoothstep(.033,.083,u))*(1.-smoothstep(1.4,1.84,length(uv-touchBall.xy)/touchBall.z));
        lens=wet*bell(u/.027);
        float local=(uv.x-touchBall.x)/touchBall.z;
        float refraction=clamp(meniscus.y,-.34,.34);
        pt.x-=(.16*(uv.x-touchBall.x)+.013*refraction)*lens/ratio*bell(local*.64);
        pt.y+=lens*(.0057+.004*meniscus.z+.0015*cos(local*4.-t*3.));
        rim=film;
    }
    vec4 c=.18*sampleWool(pt);
    c+=.125*(sampleWool(pt+d*vec2(1,0))+sampleWool(pt-d*vec2(1,0))+
             sampleWool(pt+d*vec2(0,1))+sampleWool(pt-d*vec2(0,1)));
    c+=.08*(sampleWool(pt+off)+sampleWool(pt-off)+sampleWool(pt+d)+sampleWool(pt-d));
    if(night>.5 && st.y>.474 && c.a>.002){
        vec2 coords=tankUV(uv);
        vec3 here=textureLod(landscape,coords,0.).rgb;
        vec3 local=textureLod(landscape,coords,3.2).rgb;
        float rim=smoothstep(.006,.082,here.g-here.b*.88);
        float stem=smoothstep(.043,.192,here.g-local.g);
        float layer=bell((st.y-mix(.515+.067*coords.x,.526+.127*coords.x,wide))/.029);
        float closeup=smoothstep(.68,.76,st.y);
        float occ=rim*stem*(.12+layer*.74+closeup*.61);
        c*=1.-min(.93,occ);
        c.rgb*=1.-.09*smoothstep(.591,.689,st.y)*(1.-smoothstep(.16,.31,local.g));
    }
    if(night>.5){
        c.rgb*=mix(vec3(1.),vec3(.621,.819,.939),wet);
        c.rgb+=vec3(.041,.142,.189)*c.a*lens;
        c*=1.-rim*.77;
    }
    pixel=c;
}
