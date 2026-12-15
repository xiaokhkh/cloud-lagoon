#version 300 es
precision highp float;
uniform vec2 centre;
uniform vec4 animal,shape;
uniform float ratio;
out vec2 membrane;
out float light;
out float side;
out float part;
mat2 turn(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
void main(){
    int strip=gl_VertexID/6;
    int corner=gl_VertexID%6;
    int i=strip%14+(corner==1||corner==2||corner==4?1:0);
    int j=strip/14+(corner==2||corner==4||corner==5?1:0);
    float u=float(i)/14.;
    float v=float(j)/16.;
    float b=v*2.-1.;
    float phase=animal.z;
    float seed=animal.w;
    float k=smoothstep(.06,.84,shape.y);
    float type=float(gl_InstanceID);
    vec3 p;
    float hand=mod(type,2.)*2.-1.;
    float sp=sin(phase-1.74);
    float r=phase-1.74-2.32*u;
    float ribbon=sin(r+1.16*b+.84*hand);
    float flutter=.045*sin(r*1.15+5.8*b);
    if(type<1.5){
        // Two sheets attach to the same peduncle. The outer rays reach farther,
        // with increasing lateral displacement and phase lag towards the tips.
        float ly=.5+.5*cos(3.87*b+.4*hand);
        float span=1.06+.38*pow(abs(b),.8)-.20*ly+.17*sin(seed*81.)+.07*hand;
        float reach=u*k*span;
        float oscillation=.23*sp+.65*sin(r)*u*u;
        p.x=-.83-reach*(.947-.205*oscillation*oscillation+.065*ribbon);
        p.y=.015+b*(.093+u*k*(.58+.087*hand+.073*sp))+
             u*k*(.099*hand+.129*ribbon+.09*abs(b))+u*u*flutter;
        p.z=oscillation+.047*hand+u*k*(.237*hand+.106*sin(r+3.*b)+.091*cos(8.*b));
        p.x+=u*u*(.056*cos(8.*b+r)+.033*cos(19.*b+phase));
    }else if(type<2.5){
        // Dorsal
        p.x=.38-v*.97-u*.23*k;
        p.y=-.335+.12*b*b-k*u*(.17+.242*pow(sin(v*3.14159),.61)-.064*b);
        p.z=.087*sin(phase+p.x*2.)+.037*u*sin(phase-2.*v);
    }else if(type<4.5){
        // Paired pectoral fins open while the fish is facing the lens.
        float fan=.49+.45*cos(phase*1.33);
        p=vec3(.33,.115,.296*hand);
        p+=vec3(-.521+.218*fan+.129*b,.16+.253*fan+.211*b,.36*hand+.17*hand*b)*k*u;
        p.y+=.074*sin(u*3.14)*cos(phase*1.33)+b*.069;
        p.z+=hand*.076*u*sin(phase+3.*v);
    }else{
        p=vec3(-.044-.587*v-.29*k*u,.29+k*u*(.25-.057*b)-v*v*.12,.064*sin(phase-1.15));
    }
    p.xz=turn(animal.x)*p.xz;
    membrane=vec2(u,v);
    side=hand;
    part=type;
    light=clamp(.56-p.y*.39+.21*p.z+.10*ribbon,.045,1.);
    vec2 loc=turn(animal.y)*p.xy*vec2(1.+shape.w*.4,1.-shape.w);
    vec2 q=centre+shape.x*loc;
    gl_Position=vec4(q.x*2./ratio,1.-2.*q.y,0.,1.);
}
