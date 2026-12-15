uniform vec4 grip;
uniform vec4 arc;
uniform vec4 cloud; // horizontal shift, sky level, size and side
uniform float opacity;
uniform float wind;
// Distances are thousandths of the vertical field of view.
float bank(vec3 p){
    float d=oval(p-vec3(-74.,-21.,-26.),vec3(73.,65.,59.));
    d=soft(d,oval(p-vec3(-151.,-3.,-37.),vec3(57.,39.,44.)),23.);
    d=soft(d,oval(p-vec3(-190.,12.,-40.),vec3(61.,27.,34.)),19.);
    d=soft(d,oval(p-vec3(-43.,1.,-30.),vec3(74.,42.,50.)),18.);
    return d;
}
float mass(vec3 p){
    float d=oval(p-vec3(43.,1.,2.),vec3(62.,60.,62.));
    d=soft(d,oval(p-vec3(-7.,16.,23.),vec3(68.,52.,67.)),18.);
    d=soft(d,oval(p-vec3(-74.,27.,17.),vec3(56.,35.,45.)),15.);
    d=soft(d,oval(p-vec3(-115.,44.,6.),vec3(62.,31.,38.)),17.);
    d=soft(d,oval(p-vec3(95.,7.,3.),vec3(40.,45.,54.)),24.);
    d=soft(d,oval(p-vec3(145.,38.,-2.),vec3(52.,34.,39.)),17.);
    d=soft(d,oval(p-vec3(15.,54.,9.),vec3(128.,28.,48.)),17.);
    d=soft(d,oval(p-vec3(32.,79.,-7.),vec3(52.,11.,22.)),10.);
    return d;
}
float mixNoise(vec3 p){
    return noise3(p*.025)*28.+noise3(p*.064)*15.+noise3(p*.126)*7.5+noise3(p*.31)*3.5;
}
float neck(vec3 p,vec2 b,vec2 v,float taper){
    vec2 d=p.xy-b;
    float h=sat(dot(d,v)/(dot(v,v)+1.));
    float w=mix(40.,16.,smoothstep(.2,.82,h));
    w*=1.-.53*taper*smoothstep(.1,.74,h);
    float stem=length(vec3(d-v*h,p.z)) - w;
    float ball=length(vec3(d-v,p.z))-mix(36.,24.,taper);
    return soft(stem,ball,9.);
}
void main(){
    float s=cloud.z;
    vec2 loc=vec2(uv.x-cloud.x,uv.y-cloud.y)*1000./s;
    loc.x*=cloud.w;
    vec2 root=(grip.xy-cloud.xy)*1000./s;
    root.x*=cloud.w;
    vec2 tip=(grip.zw-cloud.xy)*1000./s;
    tip.x*=cloud.w;
    vec2 delta=tip-root;
    float strength=arc.x;
    bool pinch=strength>.001;
    float f=cloud.w*wind;
    vec2 q=loc;
    if(pinch){
        float fall=bell((q.x-root.x)/72.)*bell((q.y-root.y)/111.);
        float under=smoothstep(-45.,42.,q.y);
        vec2 pull=vec2(.50*delta.x,delta.y*mix(1.,.2+.8*under,step(0.,delta.y)));
        q-=pull*fall*strength*mix(.45,.18,arc.y);
    }
    vec2 front=q-vec2(f,0.);
    vec2 back=q-vec2(-.39*f,0.);
    float bound=min(mass(vec3(front,15.)),bank(vec3(back,-30.)));
    if(pinch)bound=min(bound,neck(vec3(loc,0.),root,delta,arc.y));
    if(bound>29.||loc.y < -121.){pixel=vec4(0.);return;}
    vec3 sum=vec3(0.);
    float trans=1.;
    float phase=t*.023+cloud.x*2.;
    vec3 drift=vec3(phase*22.,phase*9.,phase*12.);
    const vec3 sunlight=vec3(.66,-.59,.29);
    for(int i=0;i<21;i++){
        float z=114.-float(i)*10.8;
        vec3 pf=vec3(front,z);
        vec3 pb=vec3(back,z);
        float a=mass(pf);
        float b=bank(pb);
        float d=min(a,b);
        float l=200.;
        if(pinch){
            l=neck(vec3(loc,z-23.),root,delta,arc.y)+(1.-strength)*65.;
            d=soft(d,l,17.);
        }
        if(d>22.)continue;
        vec3 mat=a<b?pf:pb;
        vec3 seed=mat-drift;
        float n=mixNoise(seed)*mix(.43,.88,smoothstep(-1.,15.,l-min(a,b)));
        d+=n;
        float den=1.-smoothstep(-14.,9.,d);
        if(den<.001)continue;
        vec3 ray=sunlight*27.;
        float lit=min(mass(pf+ray),bank(pb+ray));
        if(pinch)lit=soft(lit,neck(vec3(loc,z-23.)+ray,root,delta,arc.y)+(1.-strength)*65.,17.);
        lit+=noise3((seed+ray)*.025)*28.+noise3((seed+ray)*.064)*13.;
        float light=smoothstep(-11.,22.,lit);
        float bottom=smoothstep(48.,100.,mat.y);
        float v=light*.91-n*.005+.075+.55*bottom;
        v+=.092*(1.-smoothstep(-57.,55.,mat.y));
        float pulled=1.-smoothstep(-2.,19.,l-min(a,b));
        v+=.32*pulled;
        v+=.255*smoothstep(23.,109.,mat.x)+.106*bell((mat.x+59.)/62.);
        v-=.095*bell((mat.x+15.)/62.)*bell((mat.y-35.)/60.);
        vec3 shade=mix(vec3(.534,.557,.776),vec3(.78,.817,1.015),sat(v));
        shade+=vec3(.052,.021,.002)*bottom;
        if(night>.5){
            // Moonlight and a warm horizon bounce, as on the white backs below.
            float pearl=sat(.095+.84*v+.12*light);
            shade=mix(vec3(.333,.393,.609),vec3(.817,.852,1.009),pearl);
            shade+=vec3(.095,.075,.035)*light*bell((mat.y+41.)/42.);
            shade+=vec3(.074,.032,.046)*bottom+.13*vec3(.64,.79,.96)*pulled;
        }
        float part=den*.49;
        sum+=trans*part*shade;
        trans*=1.-part;
        if(trans<.013)break;
    }
    pixel=vec4(sum,1.-trans)*opacity;
}
