shader_type spatial;
uniform vec3 tint : source_color = vec3(0.6);
uniform vec3 lamp : source_color = vec3(1.0,0.88,0.68);
uniform int surface = 0;
uniform bool use_wall_scan = false;
uniform sampler2D wall_scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int zone = 0;
uniform float breaker_clock = -1.0;
varying vec3 p;
varying vec3 n;
float hash21(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7)))*43758.545);}
float noise2(vec2 v){vec2 i=floor(v),f=fract(v);f=f*f*(3.0-2.0*f);
return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
float mask(float d,float width,float aa){return 1.-smoothstep(width,width+aa,d);}
vec2 paper(vec2 q,float aa){
    vec2 repeat_size=vec2(.275,.182);
    vec2 t=q/repeat_size;
    t.x+=mod(floor(t.y),2.0)*.5;
    vec2 r=(fract(t)-.5)*repeat_size;
    float line=mask(abs(abs(r.x)*.58+abs(r.y)-.056),.0013,aa);
    float petal=mask(abs(length(vec2(abs(r.x)*1.13-.021,r.y*1.29))-.018),.0015,aa);
    float bud=mask(length(r),.0073,aa);
    return vec2(max(line*.44,max(petal*.68,bud)),max(line*.42,petal*.63));
}
float mottles(vec2 q){
    return noise2(q*vec2(.83,.50))*.48+noise2(q*vec2(3.5,1.8))*.30+noise2(q*14.)*.22;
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
float pool=1.0;
if(zone==0){
    vec2 local=fract(p.xz/6.0+.5)-.5;
    float direct=exp(-dot(local,local)*7.);
    pool=mix(.48,1.28,direct);
}

else if(zone==1){
    float lamp_dist=abs(mod(p.z-4.+3.,6.)-3.);
    pool=.57+.74*exp(-lamp_dist*lamp_dist*.39);
}
else if(zone==2){pool=.46+.37*pow(abs(cos((p.z-3.0)*.24)),4.0);}
float grid_power=1.0;
if(zone==0){
    vec2 tile=round(p.xz/6.0);
    float segment=min(4.0,floor(abs(tile.x-2.0)+.67*abs(tile.y-3.0)));
    float step_at=.11+segment*.46;
    grid_power=1.-smoothstep(step_at,step_at+.34,breaker_clock);
}
vec3 shade=tint*v;
float strength=.32;
float aaf=max(.001,length(fwidth(q)));
float coarse=1.-smoothstep(.05,.18,aaf);
float micro=1.-smoothstep(.012,.055,aaf);
float normal_bump=0.;
vec2 scanned_normal=vec2(0.);
if(zone==0){
    strength=.17;
    if(surface==0){
        vec2 brocade=paper(q,max(.0015,aaf*.61))*coarse;
        float seam=mask(abs(fract((q.x+.11)/.54)-.5)*.54,.0014,max(.003,aaf*.65));
        float panel=noise2(vec2(floor((q.x+.11)/.54),0.31));
        float damp=mottles(q+vec2(7.3,1.9));
        float rising=1.-smoothstep(.075,.68+damp*.52,p.y);
        float tide=smoothstep(.49,.78,damp)*rising;
        float ceiling_damp=(.3+.7*smoothstep(.59,.79,damp))*smoothstep(2.71,3.06,p.y);
        float paper_grain=(noise2(q*vec2(476.,126.))-.5)*micro;
        shade=tint*(.885+.125*panel+.06*paper_grain+.105*brocade.y-seam*.075);
        shade=mix(shade,tint*vec3(.64,.55,.42),tide*.81+ceiling_damp*.23);
        shade*=1.-brocade.x*.235;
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
        normal_bump=brocade.y*.0028+paper_grain*.0012-seam*.0018+bond*.0013;
        sheen=.88;
    } else if(surface==1){
        float damp=mottles(q*.51);
        float boundary=smoothstep(.40,.67,damp);
        float flatter=noise2(q*vec2(6.7,1.4));
        float rows=cos(q.x*506.+noise2(q*65.)*3.9)*cos(q.y*484.)*micro;
        float fibers=(noise2(q*vec2(298.,121.))-.5)*micro;
        float abrasion=smoothstep(.64,.79,noise2(q*vec2(.56,.94)));
        shade=tint*(.79+flatter*.12+rows*.13+fibers*.42+abrasion*.17);
        shade=mix(shade,shade*vec3(.63,.62,.55),boundary*.68);
        normal_bump=rows*.0016+fibers*.0035;
        sheen=.99;
    } else if(surface==2){
        vec2 grid=q/.6;
        vec2 ij=floor(grid);
        vec2 tile=min(fract(grid),1.-fract(grid))*.6;
        float gasket=1.-smoothstep(.006,.012+min(aaf*.33,.02),min(tile.x,tile.y));
        float leak=smoothstep(.66,.89,noise2(ij*.36+4.1))*noise2(q*6.);
        float holes=smoothstep(.62,.86,hash21(floor(q*155.)))*micro;
        float chroma=.88+.22*hash21(ij)-leak*.23-holes*.16;
        shade=tint*chroma*(1.-gasket*.50);
        normal_bump=-gasket*.0019-holes*.0021;
        sheen=.97;
    } else if(surface==5){
        shade=tint*(.67+.27*noise2(q*vec2(122.,3.1))+.20*noise2(q*2.4));
        float scraped=smoothstep(.70,.86,mottles(q*4.1))*smoothstep(.06,.13,p.y);
        shade=mix(shade,vec3(.27,.20,.105),scraped*.36);
        sheen=.62;
    }
}
if(zone==1){
    strength=.18;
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
        float wet=smoothstep(.43,.76,noise2(q*vec2(1.07,.49)))*(.54+.46*noise2(q*3.1));
        float chip=(noise2(q*vec2(103.,111.))-.50)*micro;
        float speck=smoothstep(.62,.85,noise2(q*123.))*micro;
        shade=tint*(.75+.20*hash21(cell)+.15*mottles(q)+speck*.15+chip*.27);
        shade*=1.-groove*.39+wet*.13;
        float lamp_band=abs(mod(p.z-4.+3.,6.)-3.);
        float fake=exp(-lamp_band*lamp_band*.54)*exp(-pow(abs(p.x)*1.24,2.));
        shade+=vec3(.144,.038,.021)*fake*(.50+.42*wet);
        normal_bump=-groove*.0018+chip*.0017;
        sheen=mix(.63,.35,wet);
    } else if(surface==2){
        vec2 d=min(fract(q/.60),1.-fract(q/.60))*.60;
        float grid=mask(min(d.x,d.y),.005,max(.005,aaf*.40));
        shade=tint*(.72+.31*noise2(floor(q/.60)*.63))*(1.-grid*.41+fleck*.07);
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
        strength=.025;
        sheen=.31;
    }
}
ALBEDO=shade;
ROUGHNESS=sheen;
if(zone==0 || zone==1){SPECULAR=zone==1?.42:.34;}
if(zone==0 || zone==1){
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
}
EMISSION=shade*lamp*pool*(zone==0?strength*grid_power:(zone==1?strength:(zone==2?.26:.32)));
if(surface==9 && zone==1){
    ALBEDO=tint*.35;
    EMISSION=tint*(1.08+.18*noise2(q*vec2(9.,4.)));
    ROUGHNESS=.28;
}
if(surface==6 && zone==0){
    float rib=mask(abs(fract(q.x*32.)-.5),.052,.07)*micro;
    float end_dirt=.92+noise2(q*vec2(7.,2.8))*.12;
    ALBEDO=mix(tint*.085,tint*end_dirt,grid_power);
    EMISSION=tint*grid_power*(1.26-rib*.20)*end_dirt;
}
}
