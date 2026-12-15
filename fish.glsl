// Local +X is the fish's nose, +Z faces the viewer.
uniform vec4 animal;
uniform vec4 drop;
uniform vec4 shape;
uniform vec2 centre;
uniform float alpha;
float phase,seed,k,aa;
mat2 yaw;
mat2 spin(float a){
    float c=cos(a),s=sin(a); return mat2(c,s,-s,c);
}
float fill(float d){return 1.-smoothstep(-aa,aa,d);}
vec3 fishSpace(vec3 p){
    p.xz=yaw*p.xz;
    p.z-=k*.155*sin(phase+2.1*p.x)*pow(clamp(.36-p.x,0.,1.26),2.);
    p.y+=k*(.023*cos(phase+2.7*p.x)+.035*sin(p.x*3.7));
    return p;
}
float body(vec3 p){
    vec3 q=fishSpace(p);
    float x=q.x;
    float thick=clamp(1.+.22*x-.344*x*x,.54,1.14);
    float h=mix(.997,(.511+.039*cos(seed*16.9))*thick,k);
    float w=mix(.994,.434*thick,k);
    float d=oval(q,vec3(1.,h,w));
    if(k<1.) d+=(1.-k)*(.075*noise3(p*4.+seed)+.047*noise3(p*10.+seed)+.034*noise3(p*23.+.1*t));
    return d;
}
vec3 normalAt(vec3 p){
    vec2 v=vec2(.014,-.014);
    return normalize(v.xyy*body(p+v.xyy)+v.yyx*body(p+v.yyx)+v.yxy*body(p+v.yxy)+v.xxx*body(p+v.xxx));
}
vec3 skin(vec3 p,vec3 n){
    vec3 q=fishSpace(p);
    float iris=length(q.xy-vec2(.737,-.042));
    vec3 lamp=normalize(vec3(.614,-.766,.257));
    float diffuse=smoothstep(-.77,.8,dot(n,lamp));
    float rim=pow(1.-clamp(n.z,.0,1.),2.);
    float gill=bell((q.x-.453+.61*q.y*q.y)*39.)*sat(1.-abs(q.y)*2.48);
    float fleck=noise3(q*2.8+seed*9.)+.38*noise3(q*6.+seed)+.11*noise3(q*16.+seed);
    float head=smoothstep(.33,.65,q.x);
    float cap=length((q.xy-vec2(.52,-.393))*vec2(.73,1.));
    float pigment=1.-smoothstep(.256,.389,cap+.14*fleck);
    if(mod(seed,4.)==1.)pigment=max(pigment,.87*smoothstep(.08,.26,fleck-q.y*.42-.102));
    if(mod(seed,4.)==2.)pigment*=.22;
    if(mod(seed,4.)==3.)pigment*=.54;
    vec3 shadow=vec3(.338,.406,.613);
    vec3 sun=vec3(1.021,.943,.933);
    vec3 c=mix(shadow,sun,diffuse);
    c+=vec3(.009,.065,.112)*smoothstep(.157,.47,q.y);
    c=mix(c,mix(vec3(.531,.244,.313),vec3(1.049,.619,.372),diffuse),pigment*.91);
    vec2 grid=vec2((q.x+.21*q.y*q.y)*12.2,asin(clamp(q.y/.55,-.99,.99))*5.5);
    grid.x+=.5*mod(floor(grid.y),2.);
    vec2 cell=fract(grid)-.5;
    float line=bell((cell.x-.53*cell.y*cell.y+.28)*11.);
    float facet=hash(floor(grid)+seed);
    float shine=(.021+.042*facet)*line+.036*(facet-.5);
    c+=vec3(.62,.85,1.)*(.189*rim+shine*(1.-head));
    c+=vec3(.64,.82,1.)*.226*pow(max(0.,dot(n,normalize(vec3(.25,-.671,.68)))),14.);
    c*=1.-.136*gill;
    if(q.x>.881)c*=1.-.265*smoothstep(.88,.984,q.x)*bell((q.y-.039+.014*sin(t*4.+seed))*88.);
    if(iris<.16){
        vec3 eye=mix(vec3(.966,.792,.533),vec3(.241,.244,.332),smoothstep(.061,.095,iris));
        eye=mix(eye,vec3(.021,.052,.09),fill(iris-.059));
        eye+=vec3(1.)*bell(length(q.xy-vec2(.762,-.076))/.021);
        c=mix(c,eye,fill(iris-.089));
    }
    return c;
}
void main(){
    k=drop.x;
    phase=animal.z;
    seed=animal.w;
    float r=shape.x;
    aa=clamp(.81/(r*resolution.y),.007,.119);
    float view=cos(animal.x);
    yaw=spin(-animal.x);
    vec2 p=spin(-animal.y)*((uv-centre)/r);
    p/=vec2(1.+drop.w*.4,1.-drop.w);
    vec4 image=vec4(0.);
    if(k<1.){
        float rim=length(p);
        float glow=(.35*bell(rim*.91)+.221*bell((rim-.94)*4.))*(1.-k)*(1.-smoothstep(1.1,1.49,rim));
        image=vec4(vec3(.59,.691,1.)*glow,glow);
    }
    if(abs(p.x)<1.19&&abs(p.y)<1.19){
        vec3 pos=vec3(p,1.46),front=pos;
        float minD=10.;
        for(int i=0;i<28;i++){
            float d=body(pos);
            if(d<minD){minD=d;front=pos;}
            if(d<.001||pos.z < -1.25)break;
            pos.z-=max(.004,d*.915);
        }
        float opacity=1.-smoothstep(.001,aa+.033*(1.-k),minD);
        if(opacity>.001){
            vec3 n=normalAt(front);
            vec3 c=skin(front,n);
            float softLit=dot(normalize(front)*.77+n*.23,vec3(.716,-.556,.335));
            vec3 cotton=mix(vec3(.408,.479,.718),vec3(.975,.989,1.091),smoothstep(-.76,.51,softLit));
            c=mix(cotton,c,smoothstep(.164,.879,k));
            if(k>.54){
                vec2 m=spin(.56+.224*cos(phase))*(p*vec2(sign(view),1.)-vec2(.338*abs(view),.139));
                m.x+=.222;
                float d=length(m/vec2(.343,.118))-1.;
                float f=smoothstep(.26,.79,abs(view))*smoothstep(.54,.89,k)*.41*fill(d*.17);
                float vein=sin(atan(m.y,.415-m.x)*45.);
                c=mix(c,vec3(.856,.838,.948)+.077*vein,f);
            }
            image=vec4(c*opacity,opacity)+image*(1.-opacity);
        }
    }
    float depth=smoothstep(.008,.026,r);
    image.rgb=mix(image.rgb,vec3(.112,.214,.374)*image.a,k*(1.-depth)*.25);
    pixel=image*alpha;
}
