#version 300 es
precision highp float;
precision highp sampler3D;
in vec2 uv;
in vec2 st;
out vec4 pixel;
uniform sampler2D landscape;
uniform sampler3D volume;
uniform vec2 resolution;
uniform float ratio,t,wide,motion;
float sat(float a){return clamp(a,0.,1.);}
float bell(float a){return exp(-a*a);}
float noise3(vec3 p){return textureLod(volume,(p+.5)/64.,0.).r-.5;}
float soft(float a,float b,float k){
    float h=max(k-abs(a-b),0.);
    return min(a,b)-.25*h*h/k;
}
float oval(vec3 p,vec3 r){ return (length(p/r)-1.)*min(r.x,min(r.y,r.z)); }
vec2 texUV(vec2 p){
    float a=mix(max(.505,ratio),max(1.775,ratio),wide);
    float v=(p.y-.082)/.845;
    if(v<.15) v=.15*exp((v-.15)/.15);
    if(v>.69) v=.69+(p.y-.66505)*.914;
    return vec2(.5+p.x/a,min(v,.998));
}
float ridgeAt(float x){
    float k=texUV(vec2(x,.5)).x;
    return mix(.479+.052*k+.005*sin(k*4.1),.475+.152*k-.005*cos(6.28*k),wide);
}
vec3 field(vec2 p){
    vec2 v=texUV(p);
    vec3 c=textureLod(landscape,v,0.).rgb;
    float sky=smoothstep(.7,.89,c.b)*smoothstep(.42,.57,c.g)*(1.-smoothstep(.415,.445,p.y));
    float grass=smoothstep(.46,.5,p.y)*smoothstep(-.015,.11,c.g-c.b);
    float lum=dot(c,vec3(.26,.63,.11));
    vec3 green=mix(vec3(lum),c,.76)*vec3(.92,.875,.811)+vec3(.002,.012,.049);
    green*=1.-.09*bell((v.x-.30)*3.)*bell((v.y-.57)*12.);
    vec3 mountain=c*vec3(.93,.87,.89)+vec3(.034,.019,.04);
    vec3 base=mix(mountain,green,grass);
    base=mix(base,c*vec3(.95,.96,1.)+vec3(.01,.01,.025),smoothstep(.54,.65,p.y)*smoothstep(.44,.8,lum));
    vec3 blue=c*vec3(.86,.89,.98)+vec3(.071,.047,.012);
    blue-=vec3(.127,.092,.019)*smoothstep(.16,.41,p.y);
    float haze=noise3(vec3(p.x*6.+t*.009,p.y*15.,1.4))*.027+noise3(vec3(p.x*3.-t*.013,p.y*11.,2.))*.046;
    blue+=haze*vec3(1.,1.,.38);
    return mix(base,blue,sky);
}
uniform float night;
uniform vec2 orb;
uniform float phaseTime;
float hash(vec2 p) {
  vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
  q+=dot(q,q.yzx+19.19);
  return fract((q.x+q.y)*q.z);
}

vec2 tankUV(vec2 p){
    float width=mix(max(ratio,.475),max(ratio,1.774),wide);
    float x=.5+p.x/width;
    // Project each vertical band onto the same framing as the meadow.
    float line=mix(.446,.466,wide);
    float y=p.y;
    if(y<line){
        y-=mix(.021,.014,wide)*smoothstep(.03,.34,y)*(1.-smoothstep(.359,line,y));
    }else{
        float target=mix(.506+.067*x,.521+.127*x,wide);
        float source=mix(.509+.113*x,.518+.209*x,wide);
        float diff=source-target;
        y+=diff*min(1.,(y-line)/(target-line))*(1.-smoothstep(target,1.,y));
    }
    return vec2(x,y);
}
