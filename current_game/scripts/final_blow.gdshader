shader_type canvas_item;
uniform vec4 accent : source_color;
uniform float age = 0.0;
uniform int motif = 0;
float hash(float n){return fract(sin(n*45.17+8.3)*2345.23);}
float band(float x,float w){return 1.0-smoothstep(w,w+.003,abs(x));}
float crack(float x){float k=floor(x);return mix(hash(k),hash(k+1.),fract(x))-.5;}
// Signed distance from a rotating radial spoke, in screen-height units.
float spoke(float a,float n){return (fract(a*n/TAU+.5)-.5)*TAU/n;}
vec3 signature(vec3 c,vec2 q,vec3 ink,float t){
    float r=length(q);
    float a=atan(q.y,q.x+.000001);
    float x=abs(q.x), y=abs(q.y);
    float e=1.-exp(-t*9.);
    float edge=smoothstep(.17,.39,r);
    float w=0.;
    float u=0.;
    float v=0.;
    vec3 light=ink;
    if(motif==1){ // stereo equalizer, nested pulse fronts
        float bar=floor(x*38.);
        float h=.025+.052*(1.+sin(bar*.62-t*26.))+.034*hash(bar);
        w=step(.11,fract(x*38.))*step(.405-h,y)*step(.2,fract(y*92.));
        light=mix(ink,vec3(1.,.19,.74),smoothstep(.35,.72,x));
        w+=.7*band(fract((r-.52*e)*6.)-.5,.013);
    }else if(motif==2){ // rising fire tongues and glowing coals
        u=.47+.12*sin(a*8.+t*9.)+.046*sin(a*23.-t*13.)+.02*sin(43.*a+t*27.)-.12*q.y;
        w=smoothstep(u-.06,u+.08,r);
        light=mix(vec3(1.,.83,.2),vec3(.92,.06,.006),w);
        w+=.75*band(r-u,.008);
    }else if(motif==3){ // curling shadow iris
        u=r+.09*sin(a*7.+8.*r-6.*t)+.03*sin(a*14.+15.*r-12.*t);
        c*=1.-.92*smoothstep(.34,.59,u);
        w=.83*band(u-.47,.005)+.24*band(u-.5,.017);
    }else if(motif==4){ // branching electrical discharge
        u=spoke(a+.08,9.)*r+.075*crack(27.*r+floor(t*9.));
        w=band(u,.003)+.32*band(u,.015)+.60*band(u+.049*crack(54.*r)+.3*(r-.45),.0015);
        light+=vec3(.48)*band(u,.002);
    }else if(motif==5){ // rotating seal and runic ticks
        u=abs(spoke(a+t*.67,6.));
        w=band(r-.39,.003)+band(r-.408,.001)+band(r*cos(u)-.38,.003)+band(spoke(a-t*.45,48.),.009)*band(r-.43,.021);
    }else if(motif==6 || motif==9 || motif==13){ // three pigments / crema / sticky bubbles
        float n=motif==13?19.:36.;
        float k=floor(a*n/TAU+.5);
        u=spoke(a,n)*r;
        v=r-(.28+.30*hash(k)+.15*e);
        float blob=length(vec2(u,v*(motif==6?.45:1.)))-(.013+.043*hash(k+99.));
        w=1.-smoothstep(0.,.003,blob);
        if(motif==6){light=mod(k,3.)<1.?ink:(mod(k,3.)<2.?vec3(.32,.85,1.):vec3(.62,.4,1.));}
        if(motif==9){light=mix(ink,vec3(1.,.84,.55),hash(k));w+=band(r-.45-.045*sin(a*8.+t*8.),.015);}
        if(motif==13){w=.36*w+band(blob,.004)+.7*band(blob+.014,.002)*step(v,0.);}
    }else if(motif==7){
        float k=floor(q.y*39.);
        w=step(.67,hash(k+floor(t*11.)))*step(.5,fract(x*4.+hash(k)))*step(.3,x);
        light=q.x<0.?ink:vec3(1.,.08,.41);
        w*=.85*step(.15,fract(q.y*160.));
    }else if(motif==8 || motif==29){
        float k=floor(a*21./TAU+.5);
        u=abs(spoke(a,21.))*r;
        v=abs(r-.27-.34*hash(k)-e*.11);
        float size=.026+.042*hash(k+6.);
        w=1.-smoothstep(size,size+.004,(sqrt(u)+sqrt(v))*(sqrt(u)+sqrt(v)));
        if(motif==29){w=.75*exp(-20.*length(vec2(u,v)))+band(u,.009)*band(v,.016);}
    }else if(motif==10 || motif==18){
        u=x-.54-.16*(1.-e);
        if(motif==10){w=band(u+.46*y+.22*y*y,.037)*step(y,.32)+band(u+.12-.24*y,.017)*step(y,.24);}
        else{w=band(abs(u)-.62*y,.019)*step(y,.19)+.45*band(abs(u)-.62*y,.045)*step(y,.19);}
    }else if(motif==11){
        w=band(fract((q.y+.046*sin(q.x*21.-t*19.))*19.)-.5,.031)*step(y,.17)*smoothstep(.25,.54,x);
        w+=.4*band(y-.15-.08*sin(x*33.-t*29.),.006);
    }else if(motif==12 || motif==20 || motif==23){
        float n=motif==23?13.:10.;
        float k=floor((a+t*.36)*n/TAU+.5);
        u=abs(spoke(a+t*.36,n))*r;v=abs(r-.35-.19*hash(k)-.13*e);
        if(motif==12){w=band(u,.044)*band(v,.068);light=mix(vec3(1.,.96,.82),vec3(.94,.06,.19),step(u+v,.03));}
        if(motif==20){float coin=length(vec2(u*1.4,v));w=band(coin,.046)*.4+band(coin-.045,.004)+band(coin-.03,.002);}
        if(motif==23){w=band(u+.32*v-.048,.003)*step(v,.15)+.28*step(u+.32*v,.048);}
    }else if(motif==14 || motif==24 || motif==28){
        u=fract(17.*(q.y+.19*x));v=fract(9.*x-4.*t);
        if(motif==14){w=step(u,.11)*v*v+band(q.y+.19*x,.013);}
        if(motif==24){w=step(.23,u)*band(x-.52,.067)*step(y,.21)*step(.52,fract(t*3.+y*5.));}
        if(motif==28){w=step(.5,fract(floor(x*16.-6.*t)*.5+floor(q.y*16.)*.5))*step(.49,x)*.72;}
    }else if(motif==15){
        w=step(.49+.11*sin(17.*a)+.07*sin(31.*a)-.11*e,r)*(.42+.39*step(.71,sin(q.x*264.)*sin(q.y*264.)));
    }else if(motif==16 || motif==17 || motif==19 || motif==25 || motif==26){
        if(motif==16){w=band(x-.42-.056*sin(q.y*16.+t*18.)-.033*sin(q.y*28.-t*27.),.029)+.5*band(x-.5,.052);}
        if(motif==17){w=band(fract((r-.22*e)*12.)-.5,.07)*band(r-.47,.12)*step(y,x*.54);}
        if(motif==19){w=band(r-.41,.016)*step(.22,fract(a*6./TAU+t))+.64*band(r-.445,.005)+band(r*cos(spoke(a,6.))-.45,.006);}
        if(motif==25){w=band(spoke(a+r*1.6+t*.6,8.)*r,.07*r)+band(spoke(a+r*1.6+t*.6,8.)*r-.06,.01)*step(.5,fract(r*29.));}
        if(motif==26){w=.42*band(fract(r*66.)-.5,.08)*band(r-.47,.14)+band(q.y+q.x*.42-.17+.35*t,.008);}
    }else if(motif==21){
        u=floor(x*40.);v=.18+.09*sin(.42*u-t*4.);
        w=band(y-v,.025+.073*hash(u))*step(.32,fract(40.*x))*step(.34,x)+band(y-v,.12)*band(fract(x*40.)-.65,.034)*step(.34,x);
    }else if(motif==22){
        u=spoke(a+t*.5,4.);v=spoke(a-t*.37,4.);
        w=band(r*cos(u)-.34,.005)+band(r*cos(v)-.36,.006);
        light=.6+.4*cos(vec3(0.,2.,4.)+a*3.+r*6.-4.*t);
    }else if(motif==27){w=band(y-.28-.18*crack(29.*x)-.05*crack(x*63.),.013)*step(.23,x);}
    return mix(c,light,clamp(w*edge*(1.-smoothstep(.42,.79,t)),0.,1.));
}
void fragment(){
    vec2 p = UV - 0.5;
    float hit = exp(-age*9.0);
    float pull = smoothstep(0.27,0.82,age);
    float zoom = 1.0 + 0.15*(1.0-hit)*(1.0-pull);
    vec2 uv = p/zoom+0.5;
    vec2 q=p*vec2(1.77778,1.);
    float falloff=smoothstep(.19,.51,length(q))*(1.-pull);
    if(motif==3){uv+=falloff*.047*vec2(-q.y,q.x)*sin(24.*length(q)-age*15.);}
    if(motif==7){uv.x+=falloff*.12*crack(floor(p.y*44.)+floor(age*9.));}
    vec3 c = texture(TEXTURE,clamp(uv,vec2(0.),vec2(1.))).rgb;
    if(motif==7){c.r=texture(TEXTURE,uv+vec2(.028*falloff,0.)).r;}

    float r = length(p*vec2(1.46,1.0));
    float rim = smoothstep(0.21,0.73,r);
    float angle = atan(p.y,p.x+0.00001);
    float ray = pow(max(0.,sin(angle*73.+sin(angle*43.)*4.)),15.);
    vec3 ink = accent.rgb;
    c = (c-0.35)*1.19+0.35;
    c *= 1.0-rim*0.85;
    c += ink*ray*rim*(0.7+hit)*(1.0-pull);
    c += ink*(0.32*hit+0.16*(1.0-pull)*smoothstep(0.72,1.0,c.r));
    c=signature(c,q,ink,age);
    float bar = abs(p.y);
    c = mix(c,vec3(0.008,0.009,0.022),smoothstep(0.411,0.414,bar));
    c += ink*0.8*(1.0-smoothstep(0.0,0.002,abs(bar-0.412)));
    COLOR=vec4(c*(1.0-smoothstep(0.78,0.92,age)),1.0);
}
