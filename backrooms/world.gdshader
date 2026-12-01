shader_type spatial;
#include "res://backrooms/lobby/carpet.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.6);
uniform vec3 lamp : source_color = vec3(1.0,0.88,0.68);
uniform int surface = 0;
uniform bool use_wall_scan = false;
uniform sampler2D wall_scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int zone = 0;
uniform float breaker_clock = -1.0;
uniform float hall_clock = -1.0;
uniform sampler2D lobby_fixtures : filter_nearest, repeat_disable;
varying vec3 p;
varying vec3 n;
float hash21(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7)))*43758.545);}
float noise2(vec2 v){vec2 i=floor(v),f=fract(v);f=f*f*(3.0-2.0*f);
return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
float mask(float d,float width,float aa){return 1.-smoothstep(width,width+aa,d);}
float mottles(vec2 q){
    return noise2(q*vec2(.83,.50))*.48+noise2(q*vec2(3.5,1.8))*.30+noise2(q*14.)*.22;
}
// One texel per lobby cell: power, tube direction, breaker band, open room.
vec4 fixture(vec2 cell){
    ivec2 tile=ivec2(cell);
    if(tile.x<0 || tile.y<0 || tile.x>=15 || tile.y>=11){return vec4(0.);}
    return texelFetch(lobby_fixtures,tile,0);
}
float circuit(float group){
    float step_at=.11+group*.46;
    return 1.-smoothstep(step_at,step_at+.34,breaker_clock);
}
vec2 lobby_irradiance(vec2 cell,vec3 position,vec3 normal,vec4 entry){
    vec2 offset=position.xz-cell*6.;
    vec2 axis=entry.g>.5?vec2(0.,1.):vec2(1.,0.);
    vec2 emitter=cell*6.+clamp(dot(offset,axis),-.66,.66)*axis;
    vec3 beam=vec3(emitter.x-position.x,2.88-position.y,emitter.y-position.z);
    float distance2=dot(beam,beam);
    vec3 incoming=normalize(beam+vec3(.00001,.00001,0.));
    float front=max(dot(normal,incoming),0.);
    float down=max(incoming.y,0.);
    float direct=(.21+.79*front)*(.28+.72*down)*4.70/(1.45+distance2);
    // Ceiling and high wall spill are broad but much weaker than the fixture itself.
    float spill=.36*exp(-dot(offset,offset)*.105)*smoothstep(2.10,3.03,position.y);
    float power=entry.r*circuit(round(entry.b*4.));
    return vec2((direct+spill)*power,spill*power);
}
float red_signal(float z){
    return hall_clock<0.?1.:.79+.21*sin(6.283185307*.72*hall_clock-.17*z);
}
float hall_lamp(vec3 spot,vec3 norm,float z){
    // Closest point on a finite strip parallel to the corridor.
    vec3 d=vec3(-spot.x,2.86-spot.y,z+clamp(spot.z-z,-.64,.64)-spot.z);
    float distance2=dot(d,d);
    vec3 ray=normalize(d+vec3(.00001,.00001,0.));
    float front=max(dot(norm,ray),0.);
    float spill=.18*exp(-pow((spot.z-z)*.72,2.))*smoothstep(2.17,3.05,spot.y);
    return ((.30+.70*front)*(.23+.77*max(ray.y,0.))*7.3/(1.40+distance2)+spill)*red_signal(z);
}
float hall_reflection(vec3 pos,float rough,vec3 camera_world){
    vec3 view_dir=normalize(camera_world-pos);
    vec3 ray=reflect(-view_dir,vec3(0.,1.,0.));
    if(ray.y<=.055){return 0.;}
    vec2 at=pos.xz+ray.xz*((2.87-pos.y)/ray.y);
    if(at.y<2.8 || at.y>125.2){return 0.;}
    float fixture_z=4.+6.*round((at.y-4.)/6.);
    float dx=min(abs(at.x-.115),abs(at.x+.115));
    float z=abs(fixture_z-at.y);
    float broad=(.65+rough*2.8);
    vec2 distance_box=vec2(dx/broad,max(0.,z-.36)/(broad*2.0));
    float fall=exp(-dot(distance_box,distance_box)*14.);
    float fresnel=.28+.72*pow(1.-clamp(view_dir.y,0.,1.),3.);
    return fall*fresnel*red_signal(fixture_z)*(1.-smoothstep(.28,.77,rough))*(1.-smoothstep(22.,45.,distance(pos,camera_world)));
}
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
float pool=zone==2?.46+.37*pow(abs(cos((p.z-3.0)*.24)),4.0):1.;
float grid_power=1.0;
if(zone==0){
    vec2 tile=round(p.xz/6.0);
    grid_power=circuit(min(4.,floor(abs(tile.x-2.)+.67*abs(tile.y-3.))));
}
vec3 shade=tint*v;
float aaf=max(.001,length(fwidth(q)));
float micro=1.-smoothstep(.012,.055,aaf);
float normal_bump=0.;
vec2 scanned_normal=vec2(0.);
if(zone==0){
    if(surface==0){
        float brocade=lobby_brocade(q,aaf);
        float seam=mask(abs(fract((q.x+.11)/.54)-.5)*.54,.0014,max(.003,aaf*.65));
        float panel=noise2(vec2(floor((q.x+.11)/.54),0.31));
        float damp=mottles(q+vec2(7.3,1.9));
        float rising=1.-smoothstep(.075,.68+damp*.52,p.y);
        float tide=smoothstep(.49,.78,damp)*rising;
        float ceiling_damp=(.3+.7*smoothstep(.59,.79,damp))*smoothstep(2.71,3.06,p.y);
        float paper_grain=(noise2(q*vec2(476.,126.))-.5)*micro;
        shade=tint*(.885+.125*panel+.06*paper_grain+.036*brocade-seam*.037);
        shade=mix(shade,tint*vec3(.64,.55,.42),tide*.81+ceiling_damp*.23);
        shade*=1.-brocade*.125;
        float lifted=mask(abs(fract((q.x+.11)/.54)-.498)*.54,.0009,max(.0018,aaf*.45));
        float adhesive=noise2(vec2(floor((q.x+.11)/.54)*2.7,q.y*7.4));
        float bond=smoothstep(.38,.68,adhesive)*lifted;
        shade*=1.-bond*.16;
        if(use_wall_scan && an.y<.55){
            vec2 uv=vec2(q.x,-q.y)*2.05+vec2(.07,.34);
            vec3 image=texture(wall_scan,uv).rgb;
            float actual_grain=dot(image,vec3(.33,.53,.14));
            shade*=mix(.76,1.11,smoothstep(.10,.68,actual_grain));
            scanned_normal=(texture(wall_bump,uv).xy*2.-1.)*.31;
        }
        normal_bump=brocade*.00085+paper_grain*.0012-seam*.0018+bond*.0013;
        sheen=.88;
    } else if(surface==1){
        float compressed;
        shade=lobby_carpet(q,tint,compressed);
        sheen=mix(.98,.85,compressed);
    } else if(surface==2){
        vec2 grid=q/.6;
        vec2 ij=floor(grid);
        vec2 tile=min(fract(grid),1.-fract(grid))*.6;
        float gasket=1.-smoothstep(.006,.012+min(aaf*.33,.02),min(tile.x,tile.y));
        float leak=smoothstep(.66,.89,noise2(ij*.36+4.1))*noise2(q*6.);
        float holes=smoothstep(.62,.86,hash21(floor(q*155.)))*micro;
        float chroma=.88+.22*hash21(ij)-leak*.15-holes*.068;
        shade=tint*chroma*(1.+gasket*.10);
        normal_bump=-gasket*.00035-holes*.00048;
        sheen=.97;
    } else if(surface==5){
        shade=tint*(.67+.27*noise2(q*vec2(122.,3.1))+.20*noise2(q*2.4));
        float scraped=smoothstep(.70,.86,mottles(q*4.1))*smoothstep(.06,.13,p.y);
        shade=mix(shade,vec3(.27,.20,.105),scraped*.36);
        sheen=.62;
    }
}
if(zone==1){
    if(surface==3){
        float dirty=mottles(q*.83);
        float drag=noise2(q*vec2(2.55,.31));
        float split=.0;
        if(an.y<.5){
            split=smoothstep(1.02,1.048,p.y);
        }
        shade=tint*(.90+.16*dirty+.064*drag+fleck*.06)*mix(vec3(.65,.61,.57),vec3(1.),split);
        shade*=1.-mask(abs(p.y-1.04),.008,aaf)*.23;
        shade*=1.-(1.-smoothstep(.01,.43,p.y+(dirty-.5)*.39))*.32;
        if(use_wall_scan && an.y<.55){
            float offset=an.x>.55?p.x*.153:p.z*.173;
            vec2 uv=vec2(q.x,-q.y)*.61+vec2(.23+offset,.04);
            vec3 image=texture(wall_scan,uv).rgb;
            float value=dot(image,vec3(.27,.63,.10));
            float worn=1.-smoothstep(.49,.64,value);
            shade*=mix(.53,1.19,smoothstep(.47,.72,value));
            shade=mix(shade,shade*vec3(.64,.72,.74),worn*.46);
            float heel=smoothstep(.63,.82,noise2(q*vec2(2.9,15.7)))*smoothstep(.18,.46,p.y)*(1.-smoothstep(.58,1.11,p.y));
            shade=mix(shade,shade*1.28,heel*.48);
            scanned_normal=(texture(wall_bump,uv).xy*2.-1.)*.40;
            sheen=mix(.76,.92,worn);
        }else{sheen=.83;}
        normal_bump=fleck*.0013;
    } else if(surface==4){
        vec2 cell=floor(q/.64);
        vec2 t=min(fract(q/.64),1.-fract(q/.64))*.64;
        float groove=1.-smoothstep(.003,.008+min(.027,aaf*.31),min(t.x,t.y));
        float wet=smoothstep(.39,.73,noise2(q*vec2(1.07,.49)))*(.54+.46*noise2(q*3.1));
        float chip=(noise2(q*vec2(103.,111.))-.50)*micro;
        float speck=smoothstep(.62,.85,noise2(q*123.))*micro;
        shade=tint*(.75+.20*hash21(cell)+.15*mottles(q)+speck*.15+chip*.27);
        shade*=1.-groove*.39+wet*.13;
        normal_bump=-groove*.0018+chip*.0017;
        sheen=mix(.63,.35,wet);
        if(use_wall_scan){
            vec2 uv=vec2(p.x,-p.z)*.49+vec2(.19,.33);
            vec3 scan=texture(wall_scan,uv).rgb;
            float gray=dot(scan,vec3(.28,.59,.13));
            float deposit=smoothstep(.53,.77,noise2(q*vec2(.58,.81)))*.26;
            float worn_path=(1.-smoothstep(.71,1.99,abs(p.x)))*.13;
            vec2 tile=uv*4.;
            vec2 joints=min(fract(tile),1.-fract(tile));
            float seam=mask(min(joints.x,joints.y),.009,.016+min(aaf*.12,.01));
            shade=mix(scan*1.30,vec3(gray)*1.19,.66)*(.94+.15*mottles(q)+chip*.13-deposit+worn_path)*(1.-seam*.17);
            scanned_normal=(texture(wall_bump,uv).xy*2.-1.)*.40;
            normal_bump=chip*.0014-seam*.00075;
            sheen=clamp(.72-.40*wet+deposit-worn_path,.28,.84);
        }
    } else if(surface==2){
        vec2 tile=(q+vec2(0.,4.))/vec2(.80,1.28);
        vec2 d=min(fract(tile),1.-fract(tile))*vec2(.80,1.28);
        float grid=mask(min(d.x,d.y),.008,max(.005,aaf*.40));
        float grain=hash21(floor(q*239.))*micro;
        float stains=smoothstep(.61,.87,mottles(q*.57));
        shade=tint*(.79+.20*noise2(floor(tile)*.63))*(1.-grid*.41+grain*.06-stains*.20);
        sheen=.86;
    } else if(surface==5){
        shade=tint*(.70+.16*noise2(q*vec2(35.,5.2))+.20*noise2(q*.9));
        sheen=.55;
    } else if(surface==7){
        float grill=mask(abs(fract(q.x*31.)-.5),.095,.09);
        shade=tint*(.68+.28*noise2(q*7.))*(1.-.12*grill*micro);
        sheen=.30;
    } else if(surface==8){
        shade=tint*(.72+.27*mottles(q));
        sheen=.31;
    }
}
if(zone==2){
    float traffic=noise2(q*vec2(.65,.21));
    float abrasion=smoothstep(.57,.84,traffic);
    if(surface==3 || surface==4){
        bool horizontal=an.y>.65;
        vec2 st=(horizontal?vec2(q.x,-q.y):vec2(q.x,-p.y))*(horizontal?.71:.55)+vec2(.19,.27);
        float gray=use_wall_scan?dot(texture(wall_scan,st).rgb,vec3(.31,.59,.10)):.51;
        vec2 spall=vec2(noise2(q*vec2(4.5,1.2)),noise2(q*vec2(22.,9.)));
        float patches=smoothstep(.54,.84,spall.x*.65+spall.y*.35);
        if(horizontal){
            vec2 slab=min(fract((q+.01)/3.),1.-fract((q+.01)/3.))*3.;
            float joint=mask(min(slab.x,slab.y),.004,max(.004,aaf*.25));
            float oil=smoothstep(.56,.82,noise2(q*vec2(1.33,.68))*.68+traffic*.32);
            float rubber=smoothstep(.64,.83,noise2(q*vec2(3.83,.48)))*abrasion;
            shade=tint*(.70+gray*.39+patches*.09 + fleck*.14 - joint*.29);
            shade=mix(shade,shade*vec3(.47,.52,.49),oil*.50+rubber*.19);
            sheen=mix(.88,.47,oil);
            normal_bump=-joint*.0008;
        }else{
            float wall_tide=(1.-smoothstep(.07,.6+traffic*.53,p.y))*patches;
            float form=mask(abs(fract(p.y/1.26)-.5)*1.26,.003,max(.003,aaf*.21));
            float efflorescence=smoothstep(.70,.86,spall.y)*(1.-smoothstep(.16,1.23,p.y));
            shade=tint*(.81+gray*.31+.13*patches-form*.15);
            shade=mix(shade,shade*vec3(.62,.67,.55),wall_tide*.66);
            shade+=tint*efflorescence*.11;
            sheen=.88;
        }
        if(use_wall_scan) scanned_normal=(texture(wall_bump,st).xy*2.-1.)*(horizontal?.25:.30);
    }else if(surface==5){
        float paint_chip=smoothstep(.64,.87,mottles(q*4.3));
        shade=mix(shade,shade*vec3(.55,.65,.63),paint_chip*.32);
    }
}
ALBEDO=shade;
ROUGHNESS=sheen;
if(zone==0 || zone==1){SPECULAR=zone==1?.42:.34;}
if(zone==0 || zone==1 || zone==2){
    vec3 vx=dFdx(VERTEX),vy=dFdy(VERTEX);
    vec3 rx=cross(vy,NORMAL),ry=cross(NORMAL,vx);
    float det=dot(vx,rx);
    if(abs(det)>1e-9){
        vec3 grad=sign(det)*(dFdx(normal_bump)*rx+dFdy(normal_bump)*ry);
        NORMAL=normalize(abs(det)*NORMAL-grad);
    }
    if(use_wall_scan && an.y<.55){
        vec3 tangent=an.x>.55?vec3(0.,0.,1.):vec3(1.,0.,0.);
        vec3 bump=tangent*scanned_normal.x+vec3(0.,scanned_normal.y,0.);
        NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump,0.)).xyz);
    }
    if((zone==1 || zone==2) && surface==4 && use_wall_scan && n.y>.55){
        vec3 bump=vec3(scanned_normal.x,0.,-scanned_normal.y);
        NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump,0.)).xyz);
    }
}
EMISSION=shade*lamp*pool*(zone==2?.26:.32);
if(zone==2){
    vec2 cell=floor(p.xz/6.+.5);
    vec2 local=p.xz-cell*6.;
    float switched=abs(mod(cell.x+cell.y*2.,4.)-1.)>.3?1.:0.;
    float fixture=switched*exp(-dot(local,local)*.17);
    float incidence=.38+.62*clamp(n.y,0.,1.);
    float spill=fixture*incidence*(n.y<-.7?.34:1.);
    EMISSION=shade*vec3(.79,.94,.87)*(.12+spill*.64);
}
if(zone==0){
    vec3 wall_normal=normalize(n);
    vec3 offset_position=p+wall_normal*.16;
    vec2 cell=round(offset_position.xz/6.);
    vec4 base=fixture(cell);
    vec2 delta=offset_position.xz-cell*6.;
    vec2 next_x=cell+vec2(sign(delta.x),0.);
    vec2 next_z=cell+vec2(0.,sign(delta.y));
    vec2 intensity=lobby_irradiance(cell,p,wall_normal,base);
    intensity+=lobby_irradiance(next_x,p,wall_normal,fixture(next_x))*smoothstep(.66,2.99,abs(delta.x))*.78;
    intensity+=lobby_irradiance(next_z,p,wall_normal,fixture(next_z))*smoothstep(.66,2.99,abs(delta.y))*.78;
    intensity*=base.a;
    float edge_bounce=.90+.10*smoothstep(.02,.23,p.y);
    EMISSION=shade*(vec3(.98,.93,.83)*(intensity.x*1.31)*edge_bounce+vec3(.72,.73,.62)*.075*grid_power);
}else if(zone==1){
    float first=4.+6.*clamp(floor((p.z-4.)/6.),0.,20.);
    float second=min(124.,first+6.);
    float direct=hall_lamp(p,normalize(n),first);
    if(second>first){direct+=hall_lamp(p,normalize(n),second)*.82;}
    vec3 red=vec3(1.,.31,.24);
    EMISSION=shade*(red*(.056+direct*1.11)+vec3(.022,.014,.012));
    if(surface==4 && n.y>.65){EMISSION+=vec3(.36,.12,.08)*hall_reflection(p,sheen,CAMERA_POSITION_WORLD);}
}

if(surface==9 && zone==1){
    ALBEDO=tint*.35;
    EMISSION=tint*(1.08+.18*noise2(q*vec2(9.,4.)))*red_signal(4.+6.*round((p.z-4.)/6.));
    ROUGHNESS=.28;
}
if(surface==6 && zone==0){
    float rib=mask(abs(fract(q.x*32.)-.5),.052,.07)*micro;
    float end_dirt=.92+noise2(q*vec2(7.,2.8))*.12;
    ALBEDO=mix(tint*.085,tint*end_dirt,grid_power);
    EMISSION=tint*grid_power*(1.26-rib*.20)*end_dirt;
}
}
