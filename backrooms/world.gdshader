shader_type spatial;
uniform vec3 tint : source_color = vec3(0.6);
uniform vec3 lamp : source_color = vec3(1.0,0.88,0.68);
uniform int surface = 0;
uniform int zone = 0;
uniform float breaker_clock = -1.0;
varying vec3 p;
varying vec3 n;
float hash21(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7)))*43758.545);}
float noise2(vec2 v){vec2 i=floor(v),f=fract(v);f=f*f*(3.0-2.0*f);
return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
vec3 an=abs(normalize(n));
vec2 q=an.y>.55?p.xz:(an.x>.55?p.zy:p.xy);
float fleck=(noise2(q*118.0)-.5)*clamp(1.05-length(fwidth(q))*39.0,0.0,1.0);
float grime=noise2(q*vec2(1.6,.8))*.58+noise2(q*9.0)*.28+noise2(q*.26)*.14;
float v=.87+grime*.27+fleck*.28;
float sheen=.91;
if(surface==0){
    float stripe=sin(q.x*102.0)*(.6+.4*sin(q.x*24.0));
    float scroll=sin(q.x*24.0+sin(q.y*31.0)*1.8)*sin(q.y*33.0);
    v+=.027*stripe*clamp(1.0-length(fwidth(q))*20.0,0.0,1.0)+.042*scroll;
    v*=mix(.62,1.0,smoothstep(.02,.76,p.y+(grime-.5)*.36));
    v*=1.0-(1.0-smoothstep(.001,.013,abs(fract(q.x/0.53)-.5)))*.085;
} else if(surface==1){
    float fibers=sin(q.x*210.0+sin(q.y*13.0)*2.4)*sin(q.y*217.0+sin(q.x*11.0));
    v=.78+1.05*fleck+grime*.33+fibers*.11*clamp(1.0-length(fwidth(q))*48.0,0.0,1.0);
    v*=mix(.58,1.0,smoothstep(.20,.59,noise2(q*.56)));
} else if(surface==2 || surface==4){
    float s=surface==2?.6:.86;
    vec2 d=min(fract(q/s),1.0-fract(q/s));
    v*=mix(.38,1.0,smoothstep(.007,.019,min(d.x,d.y)));
    if(surface==4){v*=.93+.14*sin(q.x*1.38);sheen=.32;}
} else if(surface==3){
    v*=.68+noise2(q*25.0)*.27+noise2(q*1.1)*.24;
    if(an.y<.5){v*=.74+.26*smoothstep(0.0,1.5,p.y);v*=mix(.66,1.0,smoothstep(.002,.019,min(abs(fract(q.y/1.16)-.5),abs(fract(q.x/2.61)-.5))));}
    sheen=.77;
} else if(surface==5){
    v*=.82+.27*noise2(q*vec2(59.0,2.1));sheen=.49;
}
float pool=1.0;
if(zone==0){vec2 f=abs(fract(p.xz/6.0)-.5);pool=mix(.68,1.07,exp(-dot(f,f)*5.0));}
else if(zone==1){pool=.62+.36*pow(abs(cos(p.z*.235)),5.0);}
else if(zone==2){pool=.46+.37*pow(abs(cos((p.z-3.0)*.24)),4.0);}
float grid_power=1.0;
if(zone==0){
    vec2 tile=round(p.xz/6.0);
    float segment=min(4.0,floor(abs(tile.x-2.0)+.67*abs(tile.y-3.0)));
    float step_at=.11+segment*.46;
    grid_power=1.-smoothstep(step_at,step_at+.34,breaker_clock);
}
ALBEDO=tint*v;
ROUGHNESS=sheen;
EMISSION=tint*v*lamp*pool*(zone==0?.38*grid_power:(zone==1?.31:(zone==2?.26:.32)));
if(surface==6 && zone==0){
    ALBEDO=mix(tint*.10,tint,grid_power);
    EMISSION=tint*grid_power*.88;
}
}
