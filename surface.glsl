uniform sampler2D above;
vec3 skyAt(vec2 pt) {
    return textureLod(above,vec2(.5+pt.x/ratio,1.-pt.y*resolution.y/float(textureSize(above,0).y)),0.).rgb;
}
// Short wind waves with oblique headings. The local slope steers the
// reflected sky and moves the bands of light below the surface.
vec2 facets(vec2 p) {
    vec4 a=vec4(35.,-85.,124.,-199.)*p.x + vec4(63.,127.,-217.,330.)*p.y
           +t*vec4(1.08,-1.31,1.81,-2.35);
    a+=noise3(vec3(p*vec2(18.,33.),t*.27))*vec4(.9,1.4,2.17,3.5);
    vec4 w=cos(a);
    return vec2(dot(w,vec4(.021,-.013,.009,-.006)),dot(w,vec4(.039,.028,-.018,.016)));
}
vec3 lakeMirror(float x, float depth) {
    float f=clamp(depth,.0,1.);
    float z=.212*f/(1.31-.61*f);
    vec2 p=vec2(x,z);
    vec4 h=waveAt(p);
    p.y+=clamp(h.x*2.11,-.017,.017);
    vec2 n=facets(p)+.41*h.yz;
    float flow=noise3(vec3(p*vec2(59.,135.),t*.41));
    n+=flow*vec2(.019,.038);
    float slope=clamp(n.y,-.18,.18);
    float sy=level()-.038-.21*(1.-f)-slope*1.19;
    vec2 from=vec2(x+n.x*.95,clamp(sy,.09,level()-.032));
    vec3 reflection=skyAt(from);
    // The bright path from the moon is broken into short horizontal dashes.
    float mx=(x-orb.x)+n.x*(.99+f*.47);
    float moon=bell(mx/(.021+.016*(1.-f)));
    float trail=bell((x-orb.x)/(.072+.031*(1.-f)));
    float flash=bell((slope-.015+.035*f+.035*flow)/.018);
    vec3 color=mix(vec3(.076,.139,.302),reflection*vec3(.825,.862,.963),.49+.11*f);
    color+=vec3(.102,.128,.159)*trail;
    color+=vec3(.658,.699,.705)*moon*(.119+.84*flash);
    color+=vec3(.181,.23,.269)*flash*(.24+.72*trail)*sat(.52+flow);
    float ridge=smoothstep(.014,.194,length(h.yz));
    color+=vec3(.17,.234,.232)*ridge*(.38+.62*flash);
    color=mix(color,vec3(.14,.204,.379),.52*smoothstep(.42,1.,f));
    // The leading crest and the trough behind it catch different light.
    float brighten=smoothstep(.00016,.00176,h.x);
    float darken=smoothstep(.00016,.00176,-h.x);
    color*=1.-.48*darken;
    color+=vec3(.205,.296,.35)*brighten*(.65+.35*flash);
    if(touchBall.z>.0){
        float ballY=touchBall.y-level();
        float footprint=(x-touchBall.x+.39*n.x)/touchBall.z;
        float dy=(z*1.17+ballY+.33*slope)/touchBall.z;
        float echo=bell(footprint*.87)*bell(dy*.61)*smoothstep(-.151,-.026,ballY);
        color+=vec3(.41,.446,.5)*echo;
    }
    return color;
}
void main(){
    float x=uv.x, y=uv.y;
    vec3 surf=waterEdge(x);
    float baseY=level();
    float d=y-surf.x;
    float bank=baseY-mix(.026,.023,wide);
    float aa=max(.00034,.74/resolution.y);
    float band=max(.005,surf.x-bank);
    float shade=smoothstep(bank-.002,bank+.002,y);
    if(shade<.001){pixel=vec4(0.);return;}
    float key=bell((x-orb.x)/.092);
    float w=.0029+.0013*sin(x*41.+t*1.44)+.00081*cos(x*88.-t*1.4)+.0024*abs(surf.y)+.002*abs(surf.z);
    vec3 col=vec3(.0);
    if(d<.003){
        // A pixel near the horizon covers several wavelets in depth.
        float f=-d/band;
        float dy=1./(resolution.y*band);
        col=(lakeMirror(x,f-.42*dy)+lakeMirror(x,f-.143*dy)
             +lakeMirror(x,f+.143*dy)+lakeMirror(x,f+.42*dy))*.25;
        col=mix(col,vec3(.174,.241,.441),smoothstep(.5,1.,f)*.46);
    }
    if(d>-.003) {
        float v=max(0.,d);
        vec2 p=vec2(x+v*.36,v*4.7);
        p.y+=.012*noise3(vec3(x*52.-t*.55,p.y*26.,t*.38));
        vec2 sw=facets(p);
        float caustics=sw.y+.33*waveAt(vec2(p.x,min(.27,p.y))).z;
        float curl=noise3(vec3(p*vec2(33.,41.)+vec2(t*.25,0.),t*.31));
        float line=bell((caustics+.021+.061*curl)/.024);
        line*=sat(.44-sin(p.y*63.+x*39.+t*.89)*.19+.83*curl);
        float radiance=.5+.5*sin(x*24.+.94*t+.35*cos(39.*x-2.3*t));
        float moonlit=bell((x+v*.51-orb.x)/.091);
        vec3 waterColor=skyAt(vec2(x,min(.498,max(baseY+.011,y))));
        vec3 pool=vec3(.061,.183,.341)+vec3(.094,.147,.209)*moonlit;
        pool+=vec3(.176,.247,.265)*(line+.22*curl)*(.31+.69*radiance+.25*key);
        float strength=(1.-smoothstep(.0,.043,v))*.89;
        waterColor=mix(waterColor,pool,strength);
        float lobe=exp(-v*22.)*(.5+.5*moonlit);
        waterColor+=vec3(.09,.204,.221)*lobe*(.37+.54*radiance+.42*moonlit);
        // Past the copied region, fade the illumination over the live plants.
        float depthFade=1.-smoothstep(.018,.044,y-baseY);
        col=mix(col,waterColor,smoothstep(-aa,aa,d));
        shade*=depthFade;
    }
    float rim=bell((d+.00038)/(.00048+aa*.65));
    float beam=bell((d-w)/(.00048+aa*.54));
    float bevel=bell((d-.54*w)/max(.001,.33*w));
    float shine=.39+.36*cos(x*37.-1.3*t+surf.y*9.)+.17*sin(x*73.+1.42*t+surf.z*6.);
    float glint=smoothstep(.33,.91,shine);
    float caress=(.72+.41*key)+.65*smoothstep(.15,.57,abs(surf.y));
    col*=1.-.46*bevel;
    col+=vec3(.541,.692,.787)*rim*(.37+.59*glint+.47*key);
    col+=vec3(.288,.504,.594)*beam*(.24+.81*glint)*caress;
    col+=vec3(.09,.199,.236)*bell(d/.006)*(.39+.67*glint+.26*key);
    col+=vec3(.22,.25,.29)*bell(d/.012)*key*(.19+.52*glint);
    float shaft=0.;
    if(y>baseY){
        float ray=y-baseY;
        float r=x+ray*.53;
        float ripple=waveAt(vec2(r,.017)).y;
        float path=bell((r-orb.x)/.069)+.24*bell((r-.036)/.157);
        float beamPattern=noise3(vec3(r*83.+.55*t,1.5,t*.52))
                    +.67*noise3(vec3(r*184.-.75*t,4.,t*.81));
        shaft=(.61+beamPattern)*path*smoothstep(.0,.033,ray)*(1.-smoothstep(.024,.12,ray));
        shaft+=.67*abs(ripple)*(1.-smoothstep(.0,.053,ray));
    }
    pixel=vec4(col*shade+vec3(.096,.158,.192)*max(.0,shaft),shade);
}
