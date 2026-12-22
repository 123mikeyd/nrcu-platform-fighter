let ctx,master,noise,clock=0,step=0,timer,muted=false;
function note(f,end,dur,g,type='sine',at=ctx.currentTime){
 let o=type==='noise'?ctx.createBufferSource():ctx.createOscillator(),v=ctx.createGain();
 if(type==='noise'){o.buffer=noise;o.loop=true;const filter=ctx.createBiquadFilter();filter.type='bandpass';filter.frequency.value=f;filter.Q.value=.75;o.connect(filter).connect(v)}
 else{o.type=type;o.frequency.setValueAtTime(f,at);o.frequency.exponentialRampToValueAtTime(end,at+dur);o.connect(v)}
 v.gain.setValueAtTime(.0001,at);v.gain.exponentialRampToValueAtTime(g,at+Math.min(.012,dur*.15));v.gain.exponentialRampToValueAtTime(.0001,at+dur);v.connect(master);o.start(at);o.stop(at+dur+.01)
}
function score(){
 if(!ctx||muted||document.hidden)return;
 const battle=!!window.dueling||document.body.classList.contains('running');
 const beat=battle?.122:.176;
 if(clock<ctx.currentTime)clock=ctx.currentTime+.025;
 while(clock<ctx.currentTime+.16){
  const i=step%16,bar=Math.floor(step/16)%8,root=[38,38,34,36,38,41,34,36][bar],hz=n=>440*2**((n-69)/12);
  if(i===0){for(const d of [0,7,12])note(hz(root+d),hz(root+d)*1.002,beat*19,.07,'sine',clock)}
  if([0,6,10].includes(i)||battle&&i%4===0){note(144,39,.34,.24,'sine',clock);note(470,470,.085,.065,'noise',clock);note(hz(root-12),hz(root-12),.42,.11,'triangle',clock)}
  if(i===4||i===12){note(212,114,.18,.095,'sine',clock);note(1450,1450,.19,battle?.1:.045,'noise',clock)}
  if(battle&&i%2===0)note(7700,7700,.07,.048,'noise',clock);
  const melody=[[62,0,69,0,0,72,0,69,0,65,0,0,64,0,60,0],[62,0,0,0,57,0,60,0,62,0,0,65,0,0,69,0],[70,0,69,0,0,65,0,62,0,60,0,0,57,0,60,0],[60,0,64,0,67,0,0,0,72,0,69,0,0,67,64,0]][bar%4][i];
  if(melody){let f=hz(melody+(bar>=4?12:0));note(f*1.02,f,.49,.084,'triangle',clock);note(f*2,f*2,.16,.034,'sine',clock);note(f,f,.35,.021,'sine',clock+beat*3)}
  clock+=beat;step++
 }
}
function unlock(){if(!window.AudioContext)return;if(!ctx){ctx=new AudioContext();master=ctx.createGain();master.gain.value=.58;master.connect(ctx.destination);noise=ctx.createBuffer(1,ctx.sampleRate,ctx.sampleRate);let data=noise.getChannelData(0);for(let i=0;i<data.length;i++)data[i]=Math.random()*2-1;timer=setInterval(score,60);score()}if(ctx.state==='suspended')ctx.resume();by('audio').textContent=muted?'♪ Music off':'♫ Music on'}
function effect(which){if(!ctx||muted)return;const [a,b,d,v,f]={jump:[240,880,.21,.13,2500],slash:[960,110,.12,.065,3100],hit:[240,43,.28,.38,1260],ko:[460,28,.85,.5,620],block:[1200,370,.19,.13,5000],ui:[670,880,.1,.09,1700],go:[525,1050,.42,.18,2700]}[which];note(a,b,d,v,'triangle');note(f,f,d*.8,v*.64,'noise')}
by('audio').onclick=()=>{if(ctx)muted=!muted;unlock();if(ctx)master.gain.setTargetAtTime(muted?0:.58,ctx.currentTime,.022);if(document.body.classList.contains('running'))by('canvas').focus()};
document.addEventListener('visibilitychange',()=>{if(ctx)master.gain.setTargetAtTime(document.hidden||muted?0:.58,ctx.currentTime,.04)});
document.addEventListener('click',e=>{if(e.target.closest('button')&&!e.target.closest('#audio')){unlock();effect('ui')}},true);
