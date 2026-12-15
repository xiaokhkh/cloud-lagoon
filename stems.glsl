#version 300 es
precision highp float;
in vec2 loc;
in vec4 tint;
in float feather;
in float kind;
out vec4 pixel;
void main(){
    float a;
    vec3 col=tint.rgb;
    if(kind>.5){
        float d=length(loc);
        float d2=d+.085*pow(1.-feather,5.)*cos(atan(loc.y,loc.x)*7.);
        a=1.-smoothstep(max(.0,.67-feather*1.1),.99,d2);
        col=mix(col,vec3(.847,.778,.422),(1.-smoothstep(.05,.30,d))*pow(1.-feather,5.));
    }else{
        a=(1.-smoothstep(max(.02,.69-feather),.99,abs(loc.x)))*smoothstep(.0,.28,loc.y)*(1.-smoothstep(.74,1.,loc.y));
    }
    float alpha=tint.a*a;
    pixel=vec4(col*alpha,alpha);
}
