(()=>{
const c=by('ring'),g=c.getContext('2d'),bg=new Image();bg.src=getComputedStyle(by('gate')).backgroundImage.slice(5,-2);
const ink='#101d22',paper='#fff1cf',colors=['#fa4324','#31cee3'],keys=new Set(),taps=new Set(),pads=[{},{}];
let fs,particles,frame,freeze,shake,pause,over,local=false,last,acc,raf,cx,cy,z,announce,until;
const ledges=[[-370,370,0],[-275,-104,-120],[104,275,-120],[-82,82,-221]],clamp=(v,a,b)=>Math.min(b,Math.max(a,v));
const bindings=[['KeyA','KeyD','KeyW','KeyS','Space','KeyJ','KeyK','ShiftLeft'],['ArrowLeft','ArrowRight','ArrowUp','ArrowDown','Enter','Comma','Period','ShiftRight']];
const remap={KeyF:'KeyJ',KeyG:'KeyK',Numpad0:'Enter',Numpad1:'Comma',Numpad2:'Period'};
function mapped(code){
 if(!window.nrcuPreset)return remap[code]||code;
 if(code.startsWith('Numpad'))return remap[code];
 if(window.nrcuPreset===1)return ({KeyL:'Space',KeyF:null,KeyG:null})[code]===null?null:code==='KeyL'?'Space':code;
 return ({ArrowLeft:'KeyA',ArrowRight:'KeyD',ArrowUp:'KeyW',ArrowDown:'KeyS',KeyZ:'KeyJ',KeyX:'KeyK',KeyC:'Space',KeyA:'ArrowLeft',KeyD:'ArrowRight',KeyW:'ArrowUp',KeyS:'ArrowDown',KeyF:'Comma',KeyG:'Period',Space:'Space',Enter:'Enter',ShiftLeft:'ShiftLeft',ShiftRight:'ShiftRight'})[code];
}
addEventListener('keyboard-layout',()=>{keys.clear();taps.clear();for(const a of fs||[]){a.pending=null;a.buffer=0;a.repeatJump=false}});
function press(k){
 if(!keys.has(k)){
  const i=k==='Space'?0:k==='Enter'?1:-1;
  if(i>=0&&fs&&(!i||local)&&taps.has(k))fs[i].repeatJump=true;
  taps.add(k)
 }
 keys.add(k)
}
addEventListener('keydown',e=>{if(!window.dueling)return;let k=mapped(e.code);if(k==='Escape'&&!e.repeat){toggle();e.preventDefault();return}if(k&&!pause&&!e.repeat){press(k);e.preventDefault()}});
addEventListener('keyup',e=>keys.delete(mapped(e.code)));
for(let btn of document.querySelectorAll('[data-k]')){btn.onpointerdown=e=>{btn.setPointerCapture(e.pointerId);press(btn.dataset.k)};btn.onlostpointercapture=()=>keys.delete(btn.dataset.k)}
function spawn(i,lives=3){return {i,lives,x:(i?1:-1)*(lives===3?166:66),y:lives===3?0:-260,face:i?-1:1,vx:0,vy:0,ground:lives===3?0:-1,air:1,rise:1,percent:0,inv:lives===3?0:90,stun:0,atk:0,lag:0,charge:0,guard:0,energy:100,drop:0,grace:0,dash:0,buffer:0,action:'',combo:0,chain:0}}
function start(){unlock();by('guide').close();window.dueling=true;by('gate').hidden=true;by('spar').hidden=false;by('pausebox').hidden=true;pause=over=false;keys.clear();taps.clear();fs=[spawn(0),spawn(1)];particles=[];cx=0;cy=-92;z=1.27;frame=-95;freeze=shake=acc=until=0;announce='';last=performance.now();cancelAnimationFrame(raf);raf=requestAnimationFrame(loop)}
function leave(){window.dueling=false;cancelAnimationFrame(raf);by('spar').hidden=true;by('gate').hidden=false;keys.clear();taps.clear()}
function toggle(){if(!window.dueling)return;if(over){start();return}pause=!pause;for(const a of fs){a.pending=null;a.buffer=0;a.repeatJump=false}keys.clear();taps.clear();by('pausebox').hidden=!pause;by('result').textContent='Paused';by('resume').textContent='Resume';by('versus').textContent=local?'Restart vs CPU':'Restart · 2 players'}
by('quick').onclick=start;by('leave').onclick=leave;by('back').onclick=toggle;by('resume').onclick=toggle;by('versus').onclick=()=>{local=!local;start()};addEventListener('blur',()=>{if(window.dueling&&!pause)toggle()});window.endDuel=leave;
function controls(a,b){let i=a.i;
 if(i&&!local){const dx=b.x-a.x,dist=Math.abs(dx),dy=b.y-a.y,edge=Math.abs(a.x)>358,dir=edge?-Math.sign(a.x):Math.sign(dx),danger=b.atk>0&&dist<112;
 return {x:edge||dist>48?dir:0,up:edge&&a.y>35||dy< -69,down:!edge&&dy>77,jump:edge&&a.y>12&&a.air||!edge&&dy< -85&&frame%25===0,hit:!edge&&dist<88&&frame%19===0,skill:edge?a.y>47&&!a.air&&a.vy>=0:dist<165&&frame%61===0,guard:danger&&frame%51<18,hold:false}}
 const k=bindings[i],pad=navigator.getGamepads?.()[i],btn=j=>pad?.buttons[j]?.pressed,axis=j=>pad?.axes[j]||0;
 const states=[axis(0)<-.3||btn(14),axis(0)>.3||btn(15),axis(1)<-.4||btn(12),axis(1)>.4||btn(13),btn(2)||btn(3),btn(0),btn(1),btn(4)||btn(5)||btn(6)||btn(7),btn(9)];
 const down=j=>keys.has(k[j])||states[j]||(j<4&&taps.has(k[j])),fresh=j=>taps.has(k[j])||states[j]&&!pads[i][j];
 const r={x:+!!down(1)-!!down(0),up:down(2),down:down(3),jump:fresh(4),hit:fresh(5),skill:fresh(6),guard:down(7),hold:down(5)};if(fresh(8))toggle();pads[i]=states;return r}
function burst(x,y,col,n,power){for(let i=0;i<n&&particles.length<170;i++){let angle=Math.random()*6.283,d=(.2+Math.random())*power;particles.push({x,y,col:i%3?col:paper,vx:Math.cos(angle)*d,vy:Math.sin(angle)*d,t:12+Math.random()*15})}}
function move(a,u){
 for(const k of ['lag','stun','inv','atk','drop','grace','dash','chain','buffer'])if(a[k]>0)a[k]--;
 if(!a.chain)a.combo=0;if(!a.buffer&&!u.jump)a.repeatJump=false;if(u.jump)a.buffer=9;
 if(!a.i||local){
  if(u.skill||u.hit)a.pending={skill:u.skill,hit:u.hit,up:u.up,down:u.down,expires:frame+7};
  if(a.pending&&frame>a.pending.expires)a.pending=null;
  if(a.pending&&!a.stun&&!a.lag&&!u.guard){Object.assign(u,a.pending);a.pending=null}
 }
 a.guard=u.guard&&a.ground>=0&&!a.stun&&!a.lag&&!a.charge&&a.energy>0;
 if(a.guard){a.energy-=.73;if(a.energy<=0){a.guard=false;a.stun=58;effect('block')}}else a.energy=Math.min(100,a.energy+.33);
 if(!a.stun&&!a.guard){
  if(!a.lag&&u.x&&!a.charge)a.face=u.x;
  if(!a.dash)a.vx+=(u.x*(a.charge?1.5:6.65)-a.vx)*(a.ground>=0?.59:.24);
  if(a.ground>0&&u.down&&!u.hit&&!u.skill){a.ground=-1;a.drop=12;a.y+=5}
  if(!a.lag&&a.buffer&&(a.ground>=0||a.grace||a.air)){const aerial=a.ground<0&&!a.grace;if(aerial)a.air--;a.vy=aerial&&a.vy<0&&(!a.i||local)?-Math.hypot(13.6,Math.max(-13.6,a.vy)):-13.6;a.ground=-1;a.grace=a.charge=0;a.buffer=a.repeatJump?9:0;a.repeatJump=false;burst(a.x,a.y,colors[a.i],8,4);effect('jump')}
  if(!a.lag){let kind='';if(u.skill&&u.up&&a.rise){a.vy=-18.4;a.vx=u.x*7;a.rise=0;a.ground=-1;a.dash=11;kind='rise'}
   else if(u.skill&&!u.up){kind=u.down?'quake':'rush';if(kind==='rush'){a.vx=a.face*13;a.dash=9}else a.vy=12}
   else if(u.hit||a.charge){if(u.hold&&a.charge<45)a.charge++;else kind=u.up?'lift':u.down?'spike':'slash'}
   if(kind){a.inv=0;a.power=a.charge/45;a.charge=0;a.action=kind;a.atk=kind==='slash'?10:14;a.duration=a.atk;a.lag=a.atk+(kind==='slash'?5:13)+Math.round(a.power*12);a.connected=false;effect('slash')}
  }
 }else{a.vx*=a.guard?.52:.973;if(a.stun)a.vx+=u.x*.064}
 const old=a.y;a.x+=a.vx;a.vy=Math.min(a.vy+.54,u.down&&!a.stun?17:11.7);if(u.down&&a.vy>0&&!a.stun)a.vy=Math.min(17,a.vy+1.3);a.y+=a.vy;
 const was=a.ground;a.ground=-1;
 ledges.forEach(([l,r,h],i)=>{if(a.vy>=0&&a.x>=l&&a.x<=r&&old<=h&&a.y>=h&&!(i&&a.drop)){a.y=h;a.vy=0;a.ground=i;a.air=a.rise=1;if(was<0)burst(a.x,a.y,ink,6,3)}});
 if(was>=0&&a.ground<0&&!a.drop)a.grace=6;
 if(!a.stun&&a.y>0&&a.y<78&&Math.abs(Math.abs(a.x)-370)<34&&a.vy>=0&&u.x*a.x<0&&!u.down){a.y=0;a.x=Math.sign(a.x)*355;a.ground=0;a.air=a.rise=1;a.vy=0;a.inv=12;burst(a.x,0,paper,10,5)}
 if(a.stun>6&&frame%2===0)burst(a.x,a.y-32,colors[a.i],3,2);
}
function strike(a,b){if(!a.atk||a.connected||b.inv||a.atk>a.duration-2)return;
 let up=['rise','lift'].includes(a.action),down=['spike','quake'].includes(a.action),dx=(b.x-a.x)*a.face,dy=b.y-a.y;
 if(dx< (up||down?-62:-22)||dx>(up||down?75:102)||dy< (up?-125:-69)||dy>(down?114:66))return;
 a.connected=true;const col=colors[a.i];if(b.guard){b.energy-=22+a.power*42;b.vx=a.face*5;effect('block');burst(b.x,b.y-40,'#3bf3ff',14,7);if(b.energy<=0)b.stun=64;freeze=3;return}
 const special=['rise','rush','quake'].includes(a.action),dmg=(special?13:8)+Math.round(a.power*16);b.percent+=dmg;
 let force=6.7+b.percent*.115+a.power*10+(special?2:0);b.vx=(up?.37:1)*force*(dx<0?-a.face:a.face);b.vy=down&&b.ground<0?force:-(up?1.22:.59)*force;
 b.stun=Math.floor(10+force*.86);b.dash=b.charge=b.atk=b.lag=0;b.inv=7;b.ground=-1;a.combo++;a.chain=48;
 freeze=force>19?8:4;shake=Math.min(14,force*.52);burst(b.x,b.y-38,col,34,14);effect('hit');if(a.combo>=2||force>21){announce=a.combo>=2?a.combo+' HIT!':'BREAK!';until=frame+37}
}
function tick(){if(freeze>0){freeze--;return}frame++;if(frame<0){if(frame%30===0)effect('ui');return}if(frame===0)effect('go');
 const [a,b]=fs,u=controls(a,b),v=controls(b,a);taps.clear();move(a,u);move(b,v);strike(a,b);strike(b,a);
 for(const p of fs){if(Math.abs(p.x)>775||p.y>365||p.y< -575){effect('ko');shake=17;freeze=11;burst(clamp(p.x,-610,610),clamp(p.y,-370,225),colors[p.i],74,23);announce='K.O.';until=frame+53;
  if(--p.lives===0){over=pause=true;by('result').textContent=(p.i?'P1':local?'P2':'CPU')+' wins';by('resume').textContent='Rematch';by('versus').textContent=local?'Restart vs CPU':'Restart · 2 players';by('pausebox').hidden=false;return}fs[p.i]=spawn(p.i,p.lives)}}
 particles=particles.filter(p=>{p.x+=p.vx;p.y+=p.vy;p.vy+=.32;return --p.t>0});shake*=.78;
 let target=Math.min(1.38,1130/(Math.abs(a.x-b.x)+350),485/(Math.abs(a.y-b.y)+236),590/(Math.max(0,a.y,b.y)+245));z+=(target-z)*(target<z?.19:.04);cx+=(clamp((a.x+b.x)/2,-285,285)-cx)*.12;cy+=(clamp((a.y+b.y)/2-60,-290,60)-cy)*.13
}
function poly(color,...xy){g.fillStyle=color;g.beginPath();for(let i=0;i<xy.length;i+=2)g.lineTo(xy[i],xy[i+1]);g.closePath();g.fill()}
function line(col,w,...xy){g.strokeStyle=col;g.lineWidth=w;g.beginPath();for(let i=0;i<xy.length;i+=2)g.lineTo(xy[i],xy[i+1]);g.stroke()}
function label(text,x,y,size,col=paper){g.font=size+'px Title, sans-serif';g.textAlign='center';g.lineWidth=5;g.strokeStyle=ink;g.strokeText(text,x,y);g.fillStyle=col;g.fillText(text,x,y)}
function fighter(a){let col=colors[a.i],swing=a.atk?Math.sin(Math.PI*a.atk/a.duration):0,run=a.ground<0?.8:Math.sin(frame*.35)*Math.min(1,Math.abs(a.vx)/6),breathe=Math.sin(frame*.12+a.i)*2;
 g.save();g.translate(a.x,a.y);if(a.inv&&frame%6<3)g.globalAlpha=.55;
 label(a.i?(local?'P2':'CPU'):'P1',0,-101,16,col);g.scale(a.face,1);g.rotate(a.stun?-.48:0);
 if(a.guard||a.charge){g.beginPath();g.arc(0,-40,45+(a.guard?a.energy/10:a.charge/3),0,7);g.fillStyle=col+'42';g.fill();g.strokeStyle=col;g.lineWidth=3;g.stroke()}
 g.lineJoin='round';g.lineCap='round';
 for(const side of [-1,1]){let x=side*(20+run*18),y=-4-Math.max(0,run*side)*14;line(ink,14,0,-36,side*13+8,-23,x,y,x+7,y);line('#435157',4,side*13+8,-24,x,y-6)}
 g.translate(swing*8,breathe+(a.guard||a.charge?9:0));
 poly(col,-2,-62,-37,-67,-67,-58+breathe*3,-95,-67+run*7,-74,-47,-39,-56,-6,-49);
 poly(ink,-14,-60,14,-63,19,-45,12,-35,22,-18,-6,-25,-35,-17,-18,-40);poly('#34454b',-12,-56,12,-53,3,-35,-8,-41);line(col,6,-15,-36,11,-34);
 poly(ink,-16,-65,-12,-82,3,-90,17,-78,13,-61,0,-54);poly(paper,-4,-78,14,-80,17,-67,8,-60,-1,-65);poly(ink,-2,-74,15,-72,2,-69);line(col,5,-14,-60,11,-58);
 if(!a.i)poly(ink,-30,-76,0,-94,31,-78,16,-75,-13,-73);else poly(ink,-17,-73,-28,-94,-3,-85,6,-96,14,-82);
 line(ink,12,-11,-53,-25,-40,-8,-43);line(col,7,-11,-47,-7,-42);
 let angle=a.action==='rise'||a.action==='lift'?-1.25:a.action==='spike'||a.action==='quake'?.97:0;
 g.translate(10,-52);g.rotate(a.atk?angle:0);line(ink,13,0,0,16,-5,21+33*swing,-13+swing*15);line(col,9,15+28*swing,-8,23+33*swing,-13+swing*15);
 if(a.atk){let k=a.atk/a.duration;g.rotate(2.4-4.8*k);poly(col,15,0,68,-47,83,-31,91,0,81,28,66,43,75,13);poly(paper,44,-8,81,-22,89,1,80,21,79,1)}g.restore()
}
function render(){g.fillStyle=paper;g.fillRect(0,0,1280,720);if(bg.naturalWidth)g.drawImage(bg,-30-cx*.075,-105-cy*.09,1340,1005);
 g.save();g.translate(640+(Math.random()-.5)*shake,344+(Math.random()-.5)*shake);g.scale(z,z);g.translate(-cx,-cy);
 for(const [l,r,h] of ledges){let d=h?18:58;poly(ink,l-5,h,r+5,h,r-9,h+d*.45,r-38,h+d,l+34,h+d,l+9,h+d*.45);line('#fce5ae',4,l,h,r,h);line('#b3311d',4,l+6,h+7,r-6,h+7);for(let x=l+24;x<r-20;x+=36)line('#485253',2,x,h+12,x+9,h+d*.65);if(!h)for(let x of [l+35,r-35])poly('#ac251b',x-8,30,x+9,30,x+8,123,x,100,x-8,143)}
 for(const a of fs)fighter(a);for(const p of particles){g.globalAlpha=Math.min(1,p.t/9);line(p.col,3,p.x,p.y,p.x-p.vx*.95,p.y-p.vy*.95)}g.restore();
 for(const a of fs){let x=a.i?947:333,col=colors[a.i];poly(ink,x-135,600,x+148,600,x+126,697,x-149,697);poly(col,x-139,600,x-128,600,x-142,697,x-153,697);label(a.i?(local?'P2':'CPU'):'P1',x-81,644,29,col);label(a.percent+'%',x+40,674,75,a.percent>95?'#ff6840':paper);for(let j=0;j<a.lives;j++)poly(col,x-112+j*21,658,x-95+j*21,658,x-99+j*21,671,x-116+j*21,671)}
 if(frame<30)label(frame<0?String(Math.ceil(-frame/32)):'FIGHT!',640,319,120);else if(frame<until)label(announce,640,126,66,'#ffde65');
}
function loop(t){if(!window.dueling)return;acc+=Math.min(85,t-last);last=t;while(acc>=1000/60){if(!pause)tick();acc-=1000/60}if(!pause)render();raf=requestAnimationFrame(loop)}
})();
