// Full-game loading cards. Canonical move routes: Legends_Working 28aaf62.
// Each list is neutral / side / up / down unless it supplies an explicit direction.
const loadingGuide = (() => {
 const cards = [
  ['teknium','Teknium','Press Down + Special again while the grenade is out to detonate it.',
   ['Jab','Side strike string','Uppercut','Low Sweep'],['Optic Blast','Shadow Kick','Holy Ignition','Holy Hand Grenade'],['Air Kick','Superman Punch','Backflip Kick','Stamp']],
  ['doge_man','Doge Man','At speed, a forward attack can become a shoulder check.',
   ['Six-hit boxing string','Roundhouse','Flash Kick','Bark'],['Super Doge Punch (ground)','Flying Punch','Flame Uppercut','Tyson Counter'],['Superman Punch','Dropkick','Backflip Kick','Down Kick']],
  ['ggb','GGB','Use a gust to push the opponent back, or take off with Wing Rise.',
   ['Double Chomp','Short Sting','Gummy Uppercut','Jelly Sweep'],['Sticky Goo','Wing Gust','Wing Rise / Flip / Dive','Steel Form'],['Gummy Spin','Short Sting','Bump','Stinger']],
  ['turbofit','Sovthpaw / TurboFit','Tap Attack for jab, elbow, then headbutt. Run forward into Attack for Pit Check.',
   ['Jab string','Guitar Swing','Rising guitar swing','Goalkeeper Kick'],['Power Chord','Sound Wave','Snapline','Sound Orb'],['Air Kick','Superman Punch','Backflip Kick','Down Kick']],
  ['don_piedro','Don Piedro','Tap for each chest chop. Standing Side + Attack goes for the RKO; at a fast forward run it becomes a Clothesline.',
   ['Chest chops','Leaping RKO','Lunging Uppercut','Leg Sweep'],['Beam','Ki Blast','Hurricane Kick','Spirit Bomb (ground)'],['Single Hurricane','Superman Punch','Rising Uppercut (provisional)','Downward Bicycle']],
  ['witcheer','Witcheer','With the cane out, neutral Attack boxes instead. Aim backward for a turnaround kick.',
   ['Cane Jab → Double Tap → Curtain Call','Forward: Hook; at speed: Vault','Flick','Trip'],['Cane Boomerang','Toss','Air Swim','Absorb Dance'],['Air Kick','Forward: Superman Punch; back: Turnaround Kick','Backflip Kick','Down Kick']],
  ['mephisto','Mephisto','Tap neutral Attack again to continue Nightmare Waltz.',
   ['Nightmare Waltz',"Guardian’s Backhand",'Midnight Uppercut','Shadow Sweep'],['Barrier','Slumber Burst (hold, then release)','Pair Teleport','Dream Hand'],['Orbit Veil','Star Heel','Moon Bloom','Falling Star']],
  ['flownium','Flownium','Down + Special is Suit Up: Jacket, Twin Gauntlets, Armoured Suit. 25 damage breaks the plating and drops a stage. Moves are listed stage 1 / 2 / 3.',
   ['Jab, Gauntlet Cross / Twin Jab, Backhand / Haymaker','Gauntlet Hook / Overhead Chop / Shoulder Charge','Piston Uppercut / Twin Riser / Rising Two-Fist','Shin Kick / Hydraulic Sweep / Ground Slam'],['Rocket Punch / Charge Shot (hold, then release) / Palm Beam','Burst Step / Thruster Dash / Ram Jet','Gauntlet Haul / Thruster Lift / Full Burn','Suit Up (in the suit: Purge)'],['Flare Spin / Gyro / Meteor Fist','Forward: Drive / Double Hammer; back: Back Burner / Back Fist','Skyhook / Uplink / Skybreaker','Hammer Drop / Pile Driver / Dropship']],
  ['fleety','Fleety','Press Attack for each Business Casual follow-up. Last Cent lets a fourth press extend the string.',
   ['Business Casual','Forward: Executive Decision; running: Late for Work','Promotion','Budget Cuts'],['Loose Change','Overdraft','Corporate Ladder','Insufficient Funds'],['Pocket Check','Forward: Bounced Cheque; back: Kickback','Shakedown','Bear Market']],
  ['quark','Quark','Quantum Leap leaves rings behind. Phase Rush reaches farther with rings in play and bursts each one it crosses; Collapse jumps to a ring in reach.',
   ['Palm Strike → Spark Cross → Ring Breaker','Phase Swipe; running: Phase Lunge','Spark Uppercut','Energy Sweep'],['Overload (hold, then release)','Phase Rush','Quantum Leap','Collapse / Relocate'],['Crackling Field','Forward: Phase Slash; back: Back-Phase Elbow','Energy Pop','Phase Dive']]
 ];
 const host=by('loadingGuide'), nav=host.querySelector('nav'), article=host.querySelector('article');
 const dirs=['Neutral','Side','Up','Down']; let index=0, timer=0, manual=false;
 function node(tag,text){const el=document.createElement(tag);if(text)el.textContent=text;return el;}
 function bindings(){
  const rows=by('keysTable').rows;
  host.querySelector('.bindings').textContent=['P1','P2','Pad'].map((name,i)=>`${name}: ${rows[3].cells[i+1].textContent} Attack / ${rows[4].cells[i+1].textContent} Special`).join(' · ');
 }
 function show(i){
  index=(i+cards.length)%cards.length;const [id,name,tip,...groups]=cards[index];
  const image=node('img');image.alt='';image.src='kit/'+(['fleety','quark'].includes(id)?id+'_full.png':id+'.webp');
  const body=node('div');body.append(node('h2',name),node('p',tip));
  const columns=node('div');columns.className='kit-columns';
  groups.forEach((moves,g)=>{if(!moves.length)return;const section=node('section');section.append(node('h3',['Ground attack','Special','Air attack'][g]));const dl=node('dl');moves.forEach((move,k)=>{if(move)dl.append(node('dt',dirs[k]),node('dd',move));});section.append(dl);columns.append(section);});
  body.append(columns);article.replaceChildren(image,body);[...nav.children].forEach((b,k)=>b.setAttribute('aria-current',String(index===k)));
 }
 function choose(i){manual=true;show(i);}
 cards.forEach((card,i)=>{const button=node('button',card[1]);button.type='button';button.onclick=()=>choose(i);nav.append(button);});
 host.querySelector('.prev').onclick=()=>choose(index-1);host.querySelector('.next').onclick=()=>choose(index+1);
 host.querySelector('.cancel').onclick=()=>{stop();location.reload();};
 host.onkeydown=e=>{if(e.altKey||e.ctrlKey||e.metaKey||e.shiftKey||!['ArrowLeft','ArrowRight'].includes(e.key))return;e.preventDefault();choose(index+(e.key==='ArrowLeft'?-1:1));};
 function start(){if(!host.hidden)return;host.hidden=false;document.body.classList.add('kit-loading');manual=false;bindings();show(0);window.addEventListener('keyboard-layout',bindings);
  if(!matchMedia('(prefers-reduced-motion: reduce)').matches)timer=setInterval(()=>{if(!manual&&!document.hidden&&!host.matches(':hover, :focus-within')&&!document.querySelector('dialog[open]'))show(index+1);},7000);
 }
 function stop(){clearInterval(timer);timer=0;window.removeEventListener('keyboard-layout',bindings);host.hidden=true;document.body.classList.remove('kit-loading');}
 window.addEventListener('pagehide',stop);return {start,stop};
})();
