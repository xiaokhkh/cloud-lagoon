#version 300 es
precision highp float;
uniform float ratio,t,layer,petals,wide,motion,night;
out vec2 loc;
out vec4 tint;
out float feather;
out float kind;
float h(float i){
    uint x=uint(i)*1597334677u+3069851u;
    x=(x^(x>>16u))*2246822519u;
    x=(x^(x>>13u))*3266489917u;
    return float(x^(x>>16u))/4294967295.;
}
void main(){
    float id=float(gl_InstanceID)+layer*14531.;
    float u=h(id+4213.);
    float z=h(id+100.);
    float n=h(id+700.);
    float pick=h(id+800.);
    float b=h(id+553.);
    float x=(u-.5)*(ratio+.15);
    float horizon=.436;
    float k=x/max(ratio,wide>.5?1.775:.505)+.5;
    float crest=mix(.479+.052*k+.005*sin(k*4.1),.475+.152*k-.005*cos(6.28*k),wide);
    float y=mix(mix(crest+.007,.714,z),.766+pow(z,1.64)*.485,layer);
    float nearField=smoothstep(.769,1.21,y);
    float dist=1./(y-horizon);
    float stem=(.057+.108*n+.019*pick)*mix(1.,1.23,layer);
    float width=(.0021+.005*b)*mix(1.,1.78,layer);
    float lean=(pick-.53)*.72;
    float wave=sin(10.*x+1.65*t+1.9*z)+.57*sin(36.*x+2.5*t-3.*z)+.21*sin(13.*n+3.1*t);
    float wind=wave*.126*motion;
    float tip=petals>.5?1.:floor(float(gl_VertexID)/2.)*.2;
    float side=float(gl_VertexID%2)*2.-1.;
    float slope=(lean+wind*tip)*tip;
    float depth=dist+sin(lean*16.)*tip*.037;
    vec2 axis=vec2(dist*x+stem*slope,1.-stem*tip*(1.-.38*slope*slope))/depth;
    axis.y+=horizon;
    float fwidth0=mix(.00016,.0026+nearField*.0104,layer);
    float w=width*mix(1.2,.12,tip)/dist;
    float spread=w+fwidth0*1.76;
    vec2 p=axis+vec2(side*spread,0.);
    float light=.5+.5*sin(19.*x+1.3*t-5.*z+1.9*n);
    vec3 grass=mix(vec3(.067,.179,.082),vec3(.412,.551,.206),b*.75+.25*light);
    grass+=tip*vec3(.036,.05,.073);
    grass=mix(grass*.85,grass,smoothstep(0.,.55,tip));
    tint=vec4(grass,mix(.45,.70,layer)*w/spread);
    loc=vec2(side,tip);
    feather=clamp(fwidth0/spread,0.,1.);
    kind=petals;
    if(petals>.5){
        float blooming=step(.959+.014*layer,h(id+342.))*smoothstep(.568,.692,y);
        float r=(.005+.008*n)*mix(.995,1.17,layer)/dist;
        vec2 q=vec2(side,float(gl_VertexID>>1)*2.-1.);
        float diameter=r+fwidth0*1.7;
        p=axis+q*vec2(diameter,diameter*mix(.56,.83,layer));
        feather=clamp(fwidth0/diameter,0.,1.);
        loc=q;
        tint=vec4(mix(vec3(.72,.751,.922),vec3(.943,.939,1.),b),blooming*mix(.93,.98,layer)*r/diameter);
    }
    if(night>.5){
        // Clusters of threadlike aquatic leaves. The nearest row is defocused
        // and the light on the oxygen beads changes with the surface.
        float bank=mix(.52+.067*k,.528+.127*k,wide);
        float bed=mix(bank+.015+.017*z,.747+pow(z,1.91)*.374,layer);
        float drift=.22*sin(16.*x+t*1.16+2.4*z)+.109*sin(31.*x-t*1.7+2.*n);
        float height=(.013+.027*n)*mix(1.,2.04,layer);
        float y0=bed+.005*cos(48.*x+7.*b);
        float angle=.12+.66*(pick-.55)+drift;
        vec2 node=vec2(x+height*tip*(angle*tip+.228*(b-.5)),y0-height*tip*(1.-.33*angle*angle));
        float focus=mix(.00025,.0014+.015*smoothstep(.727,1.08,bed),layer);
        float vein=(.00041+.00046*b)*(1.-.83*tip)*mix(1.,2.28,layer);
        float width0=vein+focus*1.55;
        p=node+vec2(side*width0,0.);
        vec3 leaf=mix(vec3(.033,.158,.171),vec3(.295,.478,.277),.59*b+.21*light+.2*tip);
        leaf+=vec3(.057,.068,.136)*tip*tip;
        feather=focus/width0;
        tint=vec4(leaf,mix(.36,.803,layer)*vein/width0);
        if(petals>.5){
            vec2 q=vec2(side,float(gl_VertexID>>1)*2.-1.);
            loc=q;
            float dew=step(mix(.956,.807,layer),h(id+342.));
            float r0=(.00046+.00084*n)*mix(1.,2.37,layer);
            float radius=r0+1.47*focus;
            feather=focus/radius;
            p=node+q*radius;
            vec3 pearl=mix(vec3(.529,.69,.956),vec3(.98,.944,1.),b);
            tint=vec4(pearl,dew*(.45+.49*light)*r0/radius);
        }
    }
    gl_Position=vec4(p.x*2./ratio,1.-p.y*2.,0.,1.);
}
