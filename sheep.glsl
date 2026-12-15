uniform vec4 animal;  // yaw, nod, gait, time seed
uniform vec4 drop;    // emergence, hover, depth, squash
uniform vec4 shape;   // radius, unused, stride, ground contact
uniform vec2 centre;
uniform float alpha;
float born,head,fluff,graze,yaw,seed;
vec2 basis;
vec3 chin;
mat2 spin(float a){
    float s=sin(a),c=cos(a);
    return mat2(c,s,-s,c);
}
vec3 local(vec3 p){
    p.xz=mat2(basis.x,-basis.y,basis.y,basis.x)*p.xz;
    return p;
}
float thread(vec3 p){
    vec3 a=p+vec3(seed,seed*.4,0.);
    return noise3(a*6.)*.053+noise3(a*13.)*.038+noise3(a*30.)*.024+noise3(a*57.)*.016;
}
float form(vec3 p,out float id){
    float k=born;
    vec3 e=local(p);
    vec3 v=e;
    v.y+=.027*k*sin(4.*v.x);
    v.x+=.072*k;
    vec3 rad=mix(vec3(1.,.994,.985),vec3(.986,.665,.609),k);
    float d=oval(v,rad);
    if(k>.02) {
        vec3 top=v;
        top.y+=.116;
        d=soft(d,oval(top,rad*vec3(.9,.9,.98)),.19*k);
    }
    d+=thread(v)*fluff;
    if(k<1.){
        vec3 tuft=v+vec3(0.,.03*t,seed*2.+.11*t);
        d+=(1.-k)*(.047*noise3(tuft*4.)+.058*noise3(tuft*13.)+.033*noise3(tuft*38.));
    }
    id=0.;
    if(head<.001)return d;
    vec3 h=(e-chin)/head;
    h.xy=spin(-.52*graze)*h.xy;
    h.xz=spin(-.18*sin(seed*4.+.6*t))*h.xz;
    float neck=oval(e-mix(vec3(.55,-.025,0.),chin,.6),head*vec3(.33,.3,.281));
    d=soft(d,neck,.12*head);
    float skull=oval(h,vec3(.244,.243,.216))+thread(h*.52)*.45;
    d=soft(d,head*skull,.048);
    vec3 face=h-vec3(.145,.103,0.);
    face.xy=spin(-.9)*face.xy;
    float snout=oval(face,vec3(.224,.132,.144));
    if(snout*head<d){id=1.;d=snout*head;}
    vec3 eye=h-vec3(.152,.018,0.);
    eye.z=abs(eye.z)-.136;
    float pupil=(length(eye)-.031)*head;
    if(pupil<d){id=2.;d=pupil;}
    float nose=oval(h-vec3(.264,.241,0.),vec3(.081,.068,.093))*head;
    if(nose<d){id=2.1;d=nose;}
    vec3 ear=h;
    ear.z=abs(ear.z);
    ear-=vec3(-.053,-.065,.224);
    ear.yz=spin(.22+.10*sin(t*4.1+seed))*ear.yz;
    ear.xz=spin(-.24)*ear.xz;
    float flap=oval(ear,vec3(.078,.050,.165))*head;
    if(flap<d){id=3.;d=flap;}
    vec3 tail=e-vec3(-.994,-.014*sin(t*3.3+seed),0.);
    float tip=oval(tail,head*vec3(.145,.16,.127));
    if(tip<d){id=0.;d=tip;}
    if(e.y>.355) {
        vec3 leg=e;
        float gait=sin(animal.z)*sign(e.x)*sign(e.z)*shape.z;
        leg.x=abs(leg.x-.12*gait)-.56;
        leg.z=abs(leg.z)-.257;
        leg.y-=.718-.05*abs(gait);
        float hoof=oval(leg,head*vec3(.094,.4,.085));
        if(hoof<d){id=4.;d=hoof;}
    }
    return d;
}
float f(vec3 p){float tag; return form(p,tag);}
vec3 normalAt(vec3 v,float d){
    vec2 a=vec2(1.,-1.);
    vec3 g=a.xyy*f(v+a.xyy*d)+a.yyx*f(v+a.yyx*d)+a.yxy*f(v+a.yxy*d)+a.xxx*f(v+a.xxx*d);
    return normalize(g);
}
// Tall stems and the original flowers interrupt the lower silhouette.
float cover(vec2 p,vec2 screen,float front){
    float h=mix(.59,.41,front);
    vec2 w=screen*vec2(403.,74.);
    float breeze=sin(screen.x*21.+t*2.5)*.035*motion;
    float n=noise3(vec3(w.x*1.65+(p.y+.1)*(.48+breeze),w.y*.835,7.));
    float n2=noise3(vec3(.47*w.x+p.y*breeze,w.y*.5,17.));
    float n3=noise3(vec3(3.1*w.x+.7*p.y,1.37*w.y,12.));
    float edge=(n*.65+n2*.4+n3*.31)*mix(.49,.43,front);
    vec3 color=textureLod(landscape,texUV(screen),0.).rgb;
    float stem=smoothstep(.01,.35,color.g-color.b);
    float daisy=smoothstep(.49,.77,color.b)*smoothstep(.55,.7,screen.y);
    float cut=h+.135-(stem*.19+daisy*.38)+edge;
    float softness=mix(.113,.261,front);
    return smoothstep(cut-softness,cut+softness,p.y);
}
void main(){
    born=drop.x;
    fluff=mix(.49,.83,born);
    float r=shape.x;
    float depth=drop.z;
    float front=smoothstep(.635,.742,depth);
    float squash=drop.w;
    seed=animal.w;
    graze=animal.y;
    yaw=animal.x;
    basis=vec2(cos(yaw),sin(yaw));
    head=smoothstep(.27,1.,born);
    chin=vec3(mix(.56,1.038+.056*sin(graze*2.),head),mix(-.05,-.333+graze*.782,head),.038*sin(seed+t*.58));
    vec2 pp=(uv-centre)/r;
    vec2 p=pp/vec2(1.+squash*.36,1.-squash);
    float dist=length(p);
    float wool=1.-born;
    float placing=smoothstep(.1,.91,shape.w);
    float shade=bell((pp.x+.25)*1.04)*bell((pp.y-.42)*2.52)*.54*placing;
    float glow=wool*(.294*bell(dist*.88)+.209*bell((dist-.99)*4.));
    vec3 glowColor=vec3(.884,.911,1.);
    vec4 fog=vec4(glowColor*glow,glow);
    vec4 outCol=fog+(1.-fog.w)*vec4(vec3(.018,.041,.076)*shade,shade);
    if(abs(p.x)<1.71&&abs(p.y)<1.16){
        vec3 pos=vec3(p,1.72);
        float tag=0.;
        float ds=1.;
        float aa=max(.025,1.04/(r*resolution.y));
        float minD=1000.;
        vec3 closest=pos;
        float mat=0.;
        for(int i=0;i<32;i++){
            ds=form(pos,tag);
            if(ds<minD){minD=ds; closest=pos; mat=tag;}
            if(ds<.002||pos.z< -1.52)break;
            pos.z-=max(.009,ds*.86);
        }
        float solid=1.-smoothstep(.001,aa+.006+.043*wool,minD);
        if(solid>.0){
            pos=closest;
            float fw=mix(.059,.047,born);
            vec3 nor=normalAt(pos,fw);
            vec3 sphere=normalize(pos+vec3(0.,.03,.07));
            nor=normalize(mix(sphere,nor,.15+.66*born));
            vec3 light=normalize(vec3(.94,-.63,-.19));
            float nd=dot(nor,light);
            float lambert=smoothstep(-.225,.39,nd);
            float rim=pow(1.-sat(nor.z),2.);
            float e=noise3(local(pos)*36.)*.095+noise3(local(pos)*72.)*.065;
            vec3 lavender=vec3(.32,.369,.599);
            vec3 lightWool=vec3(.89,.811,.858);
            vec3 c=mix(lavender,lightWool,lambert);
            c+=vec3(.011,.025,.082)*(1.-sat(nor.y*.6+.44));
            c+=.087*rim+e*.64+.033*noise3(local(pos)*10.);
            if(mat>.5 && mat<1.5)c=mix(vec3(.28,.298,.412),vec3(.90,.802,.695),lambert);
            else if(mat>1.5&&mat<2.9)c=vec3(.057,.041,.087)+lambert*.058;
            else if(mat>2.9&&mat<3.5)c=mix(vec3(.156,.141,.233),vec3(.64,.57,.537),lambert);
            else if(mat>3.5)c*=.63;
            c=mix(c,vec3(.665,.711,.908),.068*(1.-front));
            vec3 cotton=mix(vec3(.575,.60,.822),vec3(.86,.89,1.058),smoothstep(-.74,.41,dot(nor,vec3(.77,-.48,.14))));
            cotton+=rim*.03+e*.12;
            c=mix(cotton,c,smoothstep(.08,.98,born));
            float curtain=cover(pp,uv,front);
            float hide=curtain*placing; hide=max(hide,smoothstep(.37,.79,pp.y)*placing);
            float crest=ridgeAt(centre.x);
            if(depth<crest+.015){
                float hedge=smoothstep(.015,.11,textureLod(landscape,texUV(uv),0.).g-textureLod(landscape,texUV(uv),0.).b);
                hide=max(hide,hedge*sat((crest+.015-depth)*61.));
            }
            solid*=1.-hide;
            outCol=mix(outCol,vec4(c,1.),solid);
        }
    }
    pixel=outCol*alpha;
}
