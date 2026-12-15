// Sky, liquid surface and the soft illumination below it.
float stars(vec2 p,float count,float density,float radius){
    vec2 q=p*count;
    vec2 cell=floor(q), local=fract(q);
    float n=hash(cell);
    if(n>density) return 0.;
    vec2 v=(local-.15-.7*vec2(hash(cell+1.76),hash(cell+.321)))/count;
    float b=hash(cell+.61);
    float d=length(v);
    float sz=max(.48/resolution.y,radius*mix(.26,1.,b));
    float beam=bell(d/sz)+.153*bell(d/(sz*3.9));
    if(b>.925&&radius>.001)
       beam+=.40*(bell(v.x/(sz*.41))*bell(v.y/(sz*4.4))+bell(v.y/(sz*.4))*bell(v.x/(sz*3.7)));
    return beam*mix(.4,.98,b)*(.86+.14*sin(t*(.73+2.*n)+b*69.));
}

vec3 aquarium(vec2 p){
    vec2 q=tankUV(p);
    float line=mix(.446,.466,wide);
    float y=p.y-line;
    float x=p.x;
    // Leave a clean volume below the independently shaded surface.
    if(y>-.018)q.y=max(q.y,line+.009);
    vec3 c=textureLod(landscape,q,0.).rgb;
    float lum=dot(c,vec3(.24,.65,.11));
    float beyond=1.-smoothstep(-.014,.008,y);
    if(y<.008){
        vec3 air=mix(c,vec3(lum),.19)*vec3(.94,.91,.96)+vec3(.073,.056,.078);
        float twilight=1.-smoothstep(.32,.425,p.y);
        float haze=.018*noise3(vec3(x*4.-t*.01,p.y*13.,1.))+.009*noise3(vec3(x*10.,p.y*29.,1.15));
        float starscape=stars(p+9.4,37.,.062,.00079)+stars(p+6.27,78.,.027,.00038);
        air+=twilight*(haze+vec3(.79,.861,1.)*starscape*.38*(1.-smoothstep(.17,.285,p.y)));
        air+=vec3(.062,.027,.012)*bell((p.y-.389)/.067)*bell((x/ratio-.18)/.54);
        c=mix(c,air,beyond);
    }
    if(y>-.014){
        float a=x+y*.525;
        float beams=noise3(vec3(a*12.+t*.083,1.,t*.061))+.42*noise3(vec3(a*46.-t*.139,5.,t*.086))+.18*noise3(vec3(a*165.,4.,t*.138));
        float rays=pow(sat(.44+beams),2.);
        float leaves=smoothstep(-.082,.045,c.g-c.b)*smoothstep(.015,.04,y);
        float key=bell((x/ratio-.205)/.42);
        vec3 lake=mix(c,vec3(lum),.24)*vec3(.935,.847,.879)+vec3(.061,.052,.093);
        lake+=vec3(.025,.018,.056)*(1.-leaves);
        lake+=vec3(.101,.139,.186)*rays*exp(-max(y,.0)*6.)*smoothstep(.0,.06,y)*(.42+.58*key);
        // Brighter tips on the right, cooler fill in the hollows.
        lake+=leaves*vec3(.24,.133,.095)*smoothstep(.12,.61,lum)*(.43+.63*key);
        lake+=vec3(.021,.027,.036)*smoothstep(.68,.92,p.y);
        c=mix(c,lake,1.-beyond);
    }
    return c;
}
vec3 celestial(vec3 c,vec2 p){
    vec2 d=p-orb;
    float r=length(d);
    if(r>.265)return c;
    float rad=mix(.028,.032,wide);
    float aa=1.06/resolution.y;
    float sphere=1.-smoothstep(rad-aa,rad+aa,r);
    if(night>.5){
        rad=mix(.0127,.016,wide);
        float size=length(d)/rad;
        float edge=1.-smoothstep(.92-aa/rad,1.+aa/rad,size);
        vec3 softMoon=vec3(.962,.952,1.)+.052*noise3(vec3(d*221.,1.38))+.034*noise3(vec3(d*513.,3.));
        c+=vec3(.48,.507,.65)*(.136*bell(r/.083)+.377*bell(size*.517)+.24*bell(size*.91));
        c=mix(c,softMoon,edge*.91);
    }else{
        float f=bell(r/.088);
        c=mix(c,vec3(1.,.883,.672),.48*f);
        c+=vec3(.25,.218,.13)*bell(r/.046);
        c=mix(c,vec3(1.,.998,.881),sphere);
    }
    return c;
}
void main(){
    vec3 c=night>.5?aquarium(uv):field(uv);
    c=celestial(c,uv);
    c+=(hash(gl_FragCoord.xy)-.5)/365.;
    pixel=vec4(c,1.);
}
