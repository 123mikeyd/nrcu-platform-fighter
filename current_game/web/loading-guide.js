// Full-game loading cards. Canonical move routes: Legends_Working 28aaf62.
// Each list is neutral / side / up / down unless it supplies an explicit direction.
const loadingGuide = (() => {
 const cards = [
  ['teknium','Teknium','Press Down + Special again while the grenade is out to detonate it.',
   ['Jab','Side strike string','Uppercut','Low Sweep'],['Optic Blast','Shadow Kick','Holy Ignition','Holy Hand Grenade'],['Air Kick','Superman Punch','Backflip Kick','Stamp']],
  ['doge_v2','Mikey D','WOW: land five different moves to turn on five lights on his belt buckle. The next special spends them for a boost, hit or miss.',
   ['Six Piece (six presses)','Shake; running: Shoulder Check','Beg','Bark'],['Super Doge Punch','Flying Tackle','Flame Uppercut','Tyson Counter'],['Air Punch (8, front only)','Forward: Catch; back: Dig','Snap','Sit']],
  ['ggb','GGB','Use a gust to push the opponent back, or take off with Wing Rise.',
   ['Double Chomp','Short Sting','Gummy Uppercut','Jelly Sweep'],['Sticky Goo','Wing Gust','Wing Rise / Flip / Dive','Steel Form'],['Gummy Spin','Short Sting','Bump','Stinger']],
  ['turbofit','Sovthpaw','Tap Attack for jab, elbow, then headbutt. Run forward into Attack for Pit Check.',
   ['Jab string','Guitar Swing','Rising guitar swing','Goalkeeper Kick'],['Power Chord','Sound Wave','Snapline','Sound Orb'],['Air Kick','Superman Punch','Backflip Kick','Down Kick']],
  ['don_v2','Don Piedro Savastano','Hold Down + Special to charge KI on his armor. Gold fur and a blue-white aura mean full power. Neutral Special spends all KI for a blast that grows with charge.',
   ['Chest Chops (hold)','Ki Palm; running: Lariat','Headbutt','WOO Chop; diagonal down: Bear Trap'],['Ground: Spirit Bomb; air: Final Flash','RKO','Blast Off','Power Up (hold)'],['Single Hurricane (7, spinning kick)','Forward: Double Axe Handle; back: Hip Attack','Press','Diving Elbow']],
  ['witcheer','Witcheer','With the cane out, neutral Attack boxes instead. Aim backward for a turnaround kick.',
   ['Cane Jab → Double Tap → Curtain Call','Forward: Hook; at speed: Vault','Flick','Trip'],['Cane Boomerang','Toss','Air Swim','Absorb Dance'],['Air Kick','Forward: Superman Punch; back: Turnaround Kick','Backflip Kick','Down Kick']],
  ['mephisto','Mephisto','Tap neutral Attack again to continue Nightmare Waltz.',
   ['Nightmare Waltz',"Guardian’s Backhand",'Midnight Uppercut','Shadow Sweep'],['Barrier','Slumber Burst (hold, then release)','Pair Teleport','Dream Hand'],['Orbit Veil','Star Heel','Moon Bloom','Falling Star']],
  ['flownium','Flownium','Down + Special is Suit Up: Jacket, Twin Gauntlets, Armoured Suit. 25 damage breaks the plating and drops a stage. Moves are listed stage 1 / 2 / 3.',
   ['Jab, Gauntlet Cross / Twin Jab, Backhand / Haymaker','Gauntlet Hook / Overhead Chop / Shoulder Charge','Piston Uppercut / Twin Riser / Rising Two-Fist','Shin Kick / Hydraulic Sweep / Ground Slam'],['Rocket Punch / Charge Shot (hold, then release) / Palm Beam','Burst Step / Thruster Dash / Ram Jet','Gauntlet Haul / Thruster Lift / Full Burn','Suit Up (in the suit: Purge)'],['Flare Spin / Gyro / Meteor Fist','Forward: Drive / Double Hammer; back: Back Burner / Back Fist','Skyhook / Uplink / Skybreaker','Hammer Drop / Pile Driver / Dropship']],
  ['fleety','Fleety','Press Attack for each Business Casual follow-up. Last Cent lets a fourth press extend the string.',
   ['Business Casual','Forward: Executive Decision; running: Late for Work','Promotion','Budget Cuts'],['Loose Change','Overdraft','Corporate Ladder','Insufficient Funds'],['Pocket Check','Forward: Bounced Cheque; back: Kickback','Shakedown','Bear Market']],
  ['quark','Quark','Quantum Leap leaves rings behind. Phase Rush reaches farther with rings in play and bursts each one it crosses; Collapse jumps to a ring in reach.',
   ['Palm Strike → Spark Cross → Ring Breaker','Phase Swipe; running: Phase Lunge','Spark Uppercut','Energy Sweep'],['Overload (hold, then release)','Phase Rush','Quantum Leap','Collapse / Relocate'],['Crackling Field','Forward: Phase Slash; back: Back-Phase Elbow','Energy Pop','Phase Dive']],
  ['bobo','Hermes Crab','Hold Special to charge Claw Blast, then release it.',
   ['Quick Jab → Backhand Swipe','Overhead Chop','Piston Uppercut','Hydraulic Sweep'],['Claw Blast (hold, then release)','Rocket Dash','Thruster Rise','Bomb Drop'],['Two-Sided Cannon Pulse','Forward Cannon Burst','Twin Upward Cannons','Claw Hammer Drop']],
  ['nous_girl','Nous Girl','The ring at her feet closes on every beat. Start a move as it turns pink: it hits harder, and a hit stores Groove for Drop the Beat.',
   ['Snare → Hi-Hat → Kick Drum','Turntable; running: Crowd Surf','Treble Kick','Breakbeat'],['Bass Note','Beat Step','Volume Up','Drop the Beat'],['Feedback','Forward: Side B; back: Rewind','High Note','Bass Stomp']],
  ['adolan','Adolan','Tap Special to call one brother, hold it to call more. The gold lights over his head are the brothers at home; with none home the horn only toots.',
   ['Prick → Prod → Bell Ringer','Lance; running: Joust','Sun Spikes','Ankle Biter'],['Horn Call','Spear Vault','Spiral Lift','Hypno Eye'],['Sun Wheel','Forward: Sky Lance; back: Toll','Fanfare','Pike Drop']],
  ['arts_bro','Arts Bro','Down + Special spends the paint over his palm on a Living Sketch, a drawing of himself that throws every Ink Bolt he throws. Down + Special again bursts it.',
   ['Pencil → Ink → Colour','Broad Stroke; running: Smear','Highlight','Drop Shadow'],['Ink Bolt','Brush Dash','Flourish','Living Sketch'],['Splatter','Forward: Crop; back: Background','Skyline','Drip']],
  ['glitchwave','Glitchwave','His Echo repeats what he did 1.2 seconds ago and hits for half damage when it stands apart from him. Down + Special puts him back where it stands.',
   ['Tear → Bit Flip → Crash','Lag Spike; running: Overrun','Overflow','Z-Fight'],['Glitch Knife','Frame Skip','Cape Warp','Rewind'],['Infinite Loop','Forward: Scanline; back: Rollback','Skybox','Dropped Frame']],
  ['gottz','GottZ','Hits taken while he Braces do half damage and light an X over his head, up to three. The next Haymaker spends them for extra damage.',
   ['Swat → Forearm → Dome','Stiff Arm; running: Big Boot','Time Check','Doorstop'],['Haymaker (hold to charge)','Shoulder Check','Rising Knee','Brace'],['Cannonball','Forward: Both Boots; back: Trust Fall','Header','Dead Weight']],
  ['tinuviel','Tinuviel','Starfall, Hair Lash and Moonrise each hang a star over the opponent they hit, up to three. Lullaby puts a starred opponent to sleep, longer for each star.',
   ['Glint → Gleam → Pirouette','Crescent; running: Nightingale','First Star','Niphredil'],['Starfall','Hair Lash','Moonrise','Lullaby'],['Starwheel','Forward: Comet; back: Tresses','Corona','Falling Star']],
  ['realtimeuk','RealtimeUK','He plays Fleety’s ground moves and specials, Last Cent included, with five air attacks of his own.',
   ['Business Casual','Forward: Executive Decision; running: Late for Work','Promotion','Budget Cuts'],['Loose Change','Overdraft','Corporate Ladder','Insufficient Funds'],['Pardon Me','Forward: Mind the Gap; back: After You','Changing of the Guard','Queue Jump']],
  ['sahil','Sahil','Each special redraws him in one of his art styles for 4.5 seconds and changes his Attack moves. A style that ends is crossed out for 3 seconds.',
   ['Sight → Frame','Cross Out; running: Smudge','Highlight','Horizon'],['Ink Stroke: ink','Samurai Draw: samurai','Mecha Boost: mecha','Chibi Pop: chibi'],['Spread','Forward: Vanishing Point; back: Blind Spot','Zenith','Drop Shadow']],
  ['sidbin','Sidbin','Blind Side: his hits on an opponent’s back do 1.4 times the damage. His lenses turn prismatic while he is behind someone in reach.',
   ['Brush Off → Coat Snap','Alley Boot; running: Slip Past','Collar Up','Loose Chain'],['Glint','Smoke Drift','Updraft','About Face'],['Swirl','Forward: Heel Down; back: Over the Shoulder','Looking Up','Looking Down']],
  ['gille','Gille','Stand still for a second and the cuff of his beanie turns green: the next special is its full version. Works On My Machine only counters while he stands still.',
   ['Knock Knock','Please Open Your Own Thread (grab); running: Last Mile','Thermos Pop','Left at the Door'],['Send Logs','What Version Are You On?','Pinged On My Day Off','Works On My Machine'],['Off and On Again','Forward: Bump; back: Out of Office','Escalate','Marked as Resolved']],
  ['coffeeblender','CoffeeBlender','Hits and Top Up fill the Caffeine bar. Full: Buzzed for 6 seconds, faster, with more hits on the spinning moves. Then a 3 second Crash, slow, with the bar locked empty.',
   ['Pulse','Handle Hook; running: Rolling Boil','Whipped Peak','Spill'],['Espresso Shot','Frappe Dash','Froth Up','Top Up (hold)'],['Blend','Forward: Cream Top; back: Backwash','Shaken','Grind']],
  ['cthulhu','Cthulhu','Hold Down + Special to turn to stone for up to 1.5 seconds: hits do half damage and cannot move him, but he cannot act. In the air the statue drops and hits.',
   ['Feeler Flick','Big Head; running: Belly Slide','Wing Clap','Tail Spin'],['Ink Spit','Tentacle Tug','Flap Flap Flap','Figurine (hold)'],['Whirl','Forward: Reach; back: Wing Slap','Dome','Plop']],
  ['sudonightwing','SudoNightwing','Down + Special flips him between the A-Side (sword on his back: fast, short reach) and the B-Side (sword in hand: cuts that reach further, hit harder and destroy projectiles, but are slower). Ground moves are listed A-Side / B-Side.',
   ['Crossfade / Scratch','Boogie Shoe / Long Play; running: Knee Slide / Cut the Track','Fever Point / High Cut','Floor Split / Low End'],['Spin a Record','Fast Forward','45 RPM','Flip the Record'],['Mirror Ball','Forward: Drop the Bass; back: Backspin','Treble','Needle Drop']],
  ['emo','Emozilla','Zilla: he grows as he is hurt, to one and a half times his size at 50% damage and twice at 100%. Bigger, he reaches further and launches harder, and is a bigger target.',
   ['Whatever','Goggle Bonk; running: Pill Roll','Eye Roll','Flop'],['Heavy Sigh (hold)','Rampage','Big Huff','Little Brothers'],['Tumble Dry','Forward: Lean In; back: Cold Shoulder','Not Listening','Dead Weight']]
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
  const image=node('img');image.alt='';image.src='kit/'+(['teknium','doge_man','ggb','turbofit','don_piedro','witcheer','mephisto','flownium'].includes(id)?id+'.webp':id+'_full.png');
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
