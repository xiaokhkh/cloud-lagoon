uniform sampler2D mist;
void main(){
    vec2 dp=1./vec2(textureSize(mist,0));
    vec4 c=texture(mist,st)*.40;
    c+=.15*(texture(mist,st+dp)+texture(mist,st-dp)+texture(mist,st+dp*vec2(-1.,1.))+texture(mist,st+dp*vec2(1.,-1.)));
    pixel=c;
}
