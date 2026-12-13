import Board from "6502.ts/lib/machine/stella/Board";
import Config from "6502.ts/lib/machine/stella/Config";
import Cartridge from "6502.ts/lib/machine/stella/cartridge/CartridgeF4";
import Surface from "6502.ts/lib/video/surface/ArrayBufferSurface";
import PCM from "6502.ts/lib/tools/AudioOutputBuffer";

const $ = id => document.getElementById(id);
const canvas = $("screen"), ctx = canvas.getContext("2d",{alpha:false});
let paused = false, started = false;
let board, fps, cycles, clock, gain, nextTime = 0, frameTime = 0;
const rom = () => assets[$("tv").value];
function render(){
  $("download").href="data:application/octet-stream;base64,"+rom();
  $("download").download=`Le-Terrier-${$("tv").value}.bin`;
  $("download").textContent=`Télécharger la ROM ${$("tv").value}`;
  $("cart").textContent=`${$("tv").value} · ${fps} Hz`;
  $("play").textContent=started?"↻ Rejouer":"▶ Jouer";
  $("pause").textContent=paused?"▶ Reprendre":"Pause";
  $("pause").disabled=!started;
  document.querySelector(".paused").hidden=!paused;
}
function volume(){
  const v=+$("volume").value;
  if(gain) gain.gain.value=paused?0:v;
}
$("volume").oninput=volume;
function sound(){
  if(!clock){
    clock=new AudioContext();
    const filter=clock.createBiquadFilter();
    filter.type="highpass"; filter.frequency.value=30;
    gain=clock.createGain(); gain.connect(filter).connect(clock.destination);
  }
  clock.resume(); volume();
}
function pause(on){
  if(!on)sound();
  paused=on; frameTime=0; volume();render();
}
function load(){
  const tvMode=["NTSC","PAL","SECAM"].indexOf($("tv").value);
  fps=tvMode?50:60;
  const config=Config.create({tvMode,pcmAudio:true,emulatePaddles:false});
  cycles=Config.getClockHz(config)/fps;
  const bytes=Uint8Array.from(atob(rom()),c=>c.charCodeAt(0));
  board=new Board(config,new Cartridge(bytes,false));
  const video=board.getVideoOutput(), audio=board.getPCMChannel();
  const w=canvas.width=video.getWidth(),h=canvas.height=video.getHeight();
  const image=ctx.createImageData(w,h);
  video.setSurfaceFactory(()=>Surface.createFromArrayBuffer(w,h,image.data.buffer));
  video.newFrame.addHandler(()=>ctx.putImageData(image,0,0));
  const rate=audio.getSampleRate(),size=audio.getFrameSize();
  audio.setFrameBufferFactory(()=>new PCM(new Float32Array(size),rate));
  audio.newFrame.addHandler(data=>{
    if(!clock || paused || !started || nextTime>clock.currentTime+.18)return;
    const buffer=clock.createBuffer(1,size,rate);
    buffer.copyToChannel(data.getContent(),0);
    const src=clock.createBufferSource();
    src.buffer=buffer; src.connect(gain);
    nextTime=Math.max(clock.currentTime+.035,nextTime);
    src.start(nextTime);nextTime+=buffer.duration;
  });
  board.boot();board.resume();
  board.tick(8*cycles);
  render();
}
function launch(finale){
  sound();
  if(board.getBus().peek(0x84)===3){started=false;load();}
  paused=false;started=true;volume();
  const reset=board.getControlPanel().getResetButton();
  reset.toggle(true);board.tick(cycles*2);reset.toggle(false);
  if(finale){
    board.getBus().write(0x86,159);
    board.getBus().write(0x87,fps-1);
  }
  frameTime=0;render();
}
$("play").onclick=()=>launch(false);
$("boss").onclick=()=>launch(true);
$("pause").onclick=()=>pause(!paused);
$("tv").onchange=()=>{started=false;paused=false;load();};
const keys=new Set();
document.querySelectorAll("[data-dir]").forEach(b=>{
  b.onpointerdown=e=>{b.setPointerCapture(e.pointerId);keys.add(b.dataset.dir);};
  b.onlostpointercapture=()=>keys.delete(b.dataset.dir);
});
window.onkeydown=e=>{
  if(e.target.matches("input,select"))return;
  if(e.key.startsWith("Arrow")){e.preventDefault();keys.add(e.key.slice(5));}
  if(e.code==="Space"){e.preventDefault();if(!e.repeat){if(!started)launch(false);else if(paused)pause(false);else keys.add("Fire");}}
  if(e.code==="KeyP"&&started&&!e.repeat)pause(!paused);
};
window.onkeyup=e=>keys.delete(e.code==="Space"?"Fire":e.key.slice(5));
window.onblur=()=>keys.clear();
document.onvisibilitychange=()=>{if(document.hidden&&started)pause(true);};
function update(t){
  if(started&&!paused){
    const joy=board.getJoystick0();
    let pad;
    try {pad=navigator.getGamepads?.()[0];} catch {} // blocked by some embedded viewers
    const dirs=["Up","Down","Left","Right","Fire"];
    dirs.forEach((dir,i)=>{
      const axis=pad?.axes[i<2?1:0]||0;
      joy["get"+dir]().toggle(keys.has(dir)||!!pad?.buttons[[12,13,14,15,0][i]]?.pressed||
        (i<4&&axis*(i%2?1:-1)>.5));
    });
    if(!frameTime||t-frameTime>150)frameTime=t;
    while(frameTime<=t){board.tick(cycles);frameTime+=1000/fps;}
  }
  $("status").textContent=paused?"Ⅱ En pause":!started?"● Prêt":
    ["● Accueil","● Chasse","● Résultat","● Finale JBAM"][board.getBus().peek(0x84)];
  requestAnimationFrame(update);
}
volume();load();requestAnimationFrame(update);
