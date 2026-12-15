#version 300 es
precision highp float;
uniform float t,ratio,wide;
uniform vec2 resolution;
uniform vec4 burst;
out float opacity;
out float detail;
float hash(uint x){
    x=(x^(x>>16u))*2246822519u;
    x=(x^(x>>13u))*3266489917u;
    return float(x^(x>>16u))/4294967295.;
}
void main(){
    uint id=uint(gl_VertexID)+482u;
    float n=hash(id);
    float line=mix(.446,.466,wide);
    float height=fract(hash(id+80u)+t*(.06+.095*n));
    float y=mix(.765,line,height);
    float x=(hash(id+30u)-.5)*ratio;
    float size=.00051+.00106*n;
    if(id%7u==0u){
        x=ratio*(mix(-.349,.363,step(.5,hash(id+81u)))+.044*sin(7.*n));
        size*=2.1;
    }
    x+=.006*sin(t*1.8+n*13.+height*9.)+.003*sin(t*2.7+n*6.);
    opacity=smoothstep(0.,.25,height)*(1.-smoothstep(.95,1.,height))*(.24+.49*hash(id+11u));
    if(burst.z>.0){
        float age=burst.w;
        float a=hash(id+67u)*6.283;
        x=burst.x+cos(a)*burst.z*(.6+1.39*age)+.003*sin(age*8.+n*24.);
        y=burst.y+sin(a)*burst.z*(.72+.45*age)-age*age*(.058+.188*n);
        size=burst.z*(.018+.102*n);
        opacity=smoothstep(.0,.12,age)*(1.-smoothstep(.34,1.45,age))*smoothstep(line,line+.008,y);
    }
    if(burst.z<.0){
        float amp=burst.y;
        float age=burst.w;
        float s=-burst.z;
        float side=id%2u==0u?1.:-1.;
        if(id<494u){
            float launch=age-.048-.033*n;
            float velocity=(.14+.27*hash(id+8u))*sqrt(amp);
            float gravity=2.24;
            float lift=launch*(velocity-.5*gravity*launch);
            x=burst.x+side*(s*(.74+.34*n)+(.06+.157*n)*launch);
            y=line-lift;
            size=(.00113+.00131*hash(id+29u))*sqrt(amp);
            opacity=smoothstep(.0,.008,lift)*(.52+.47*n);
        }else{
            float fall=age-.062-.037*n;
            x=burst.x+side*(s*(.84+.47*n)+.018*fall)+.004*sin(9.*fall+n*8.);
            float depth=(.025+.044*hash(id+51u))*amp*(1.-exp(-13.*fall))-fall*(.038+.067*n);
            y=line+depth;
            size=.00125+.0023*hash(id+34u);
            opacity=smoothstep(.003,.014,depth)*(1.-smoothstep(.66,1.11,fall))*.76;
        }
    }
    gl_Position=vec4(x*2./ratio,1.-y*2.,0.,1.);
    gl_PointSize=max(1.65,size*resolution.y*2.);
    detail=burst.z<.0 ? (id<494u ? 1.5 : .88) : smoothstep(.0013,.0039,size);
}
