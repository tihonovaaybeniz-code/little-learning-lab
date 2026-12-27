import * as T from 'three'
import { Trip } from './trip.mjs'
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js'

// 正交镜头对齐 1600×900 的溪岸。木板、邮差、信封和水纹都在实时场景中。
const $=id=>document.getElementById(id)
const scene=new T.Scene(), camera=new T.OrthographicCamera(0,1600,900,0,1,4000)
camera.position.z=2000
const canvas=document.querySelector('canvas')
let renderer
try{ renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true}) }
catch(e){ $('bubble').hidden=false; $('bubble').textContent='请用支持 WebGL 2 的浏览器打开'; throw e }
function resize(){
  const scale=Math.min(1.5,devicePixelRatio)
  renderer.setSize(canvas.clientWidth*scale,canvas.clientHeight*scale,false)
}
resize()
window.addEventListener('resize',resize)
scene.add(new T.HemisphereLight(0xfff9ef,0xffe2d8,1.89))
function light(c,x,y,z,power){
  const lamp=new T.DirectionalLight(c,power)
  lamp.position.set(x,y,z)
  scene.add(lamp)
}
light(0xfff1d2,-6,9,5,2.05)
light(0xffefd8,3,5,-4,2.4)
light(0xc2edff,4,1,3,.48)

function place(parent,node,x=0,y=0,z=0){
  node.position.set(x,y,z);parent.add(node);return node
}
const group=(parent,...p)=>place(parent,new T.Group(),...p)
function mesh(parent,geometry,color,...p){
  const material=color.isMaterial?color:new T.MeshStandardMaterial({color,roughness:.51})
  return place(parent,new T.Mesh(geometry,material),...p)
}
const sphere=new T.SphereGeometry(1,32,22)
function oval(parent,color,x,y,z,rx,ry,rz,tilt=0){
  const m=mesh(parent,sphere,color,x,y,z)
  m.scale.set(rx,ry,rz);m.rotation.z=tilt;return m
}
const box=(parent,color,x,y,z,w,h,d,r)=>mesh(parent,new RoundedBoxGeometry(w,h,d,4,r),color,x,y,z)
const flat=(color,opacity=1)=>new T.MeshBasicMaterial({color,transparent:true,opacity,depthWrite:false})
function softShadow(parent,x,y,z,w,h){
  const obj=group(parent,x,y,z)
  for(let i=1;i<=6;i++)oval(obj,flat(0x143638,.091),0,0,0,w*(.6+i*.075),h*(.5+i*.1),1)
  return obj
}
function heart(parent,x,y,z,size,color){
  const s=new T.Shape()
  s.moveTo(0,-.9);s.bezierCurveTo(-2,0,-.82,1.5,0,.64);s.bezierCurveTo(.82,1.5,2,0,0,-.9)
  const h=mesh(parent,new T.ExtrudeGeometry(s,{depth:.22,bevelThickness:.12,bevelSize:.09,bevelSegments:4}),color,x,y,z)
  h.scale.setScalar(size);return h
}
const ivory=0xffedce,pink=0xff6789,dark=0x401832,gold=0xffb82f
// 邮差栗栗。栗色圆耳、小斗篷与橡果帽分层，过桥时帽叶会慢半拍回落。
const fairy=group(scene,220,70,500),body=group(fairy),head=group(body,0,284,0)
const eyes=[],feet=[]
const ground=softShadow(scene,220,70,260,155,35)
const fur=0xd8793e,coat=0x159786,muzzle=0xffdb93
for(const side of [-1,1]){
  feet.push(oval(fairy,fur,side*45,26,8,39,29,49))
  oval(body,coat,side*81,104,-19,59,32,47,-side*.57)
}
oval(body,coat,0,106,0,103,98,89)
oval(body,0x64cead,0,90,12,110,72,79)
oval(body,gold,0,158,25,109,31,89)
oval(head,fur,0,-1,0,162,137,128)
oval(head,muzzle,0,-43,51,137,89,86)
for(const s of [-1,1]){
  oval(head,fur,s*126,86,-8,58,61,42)
  oval(head,0x923d27,s*126,84,14,37,39,30)
  oval(head,0xfe9363,s*96,-54,111,20,11,9,-s*.10)
  const eye=group(head,s*62,1,118);eyes.push(eye)
  oval(eye,dark,0,0,0,22,30,14)
  oval(eye,0x854325,0,-11,9,15,12,5)
  oval(eye,0xfff8dd,-6,10,13,7,8,4)
  oval(eye,0xffffff,6,-11,14,3,3,2)
  oval(head,0x834127,s*66,47,109,17,5,6,-s*.23)
}
oval(head,0x662825,0,-60,137,22,16,6)
oval(head,0xff8474,0,-68,141,14,7,4)
oval(head,0x55302c,0,-34,136,15,10,9)
oval(head,0xffe2bd,-4,-31,144,4,2,2)
const cap=group(head,-12,111,2)
oval(cap,0x31795c,0,7,0,118,35,112,-.11)
oval(cap,0x52b45f,-1,29,-5,98,45,100,-.11)
oval(cap,0x8dd338,13,76,0,25,59,19,-1.08)
oval(cap,0xb5e54e,-38,74,0,19,42,16,.81)
oval(cap,0xffd14f,12,23,105,15,16,12)
const letter=group(body,0,111,103)
box(letter,ivory,0,0,0,137,85,14,6)
for(const s of [-1,1]){
  box(letter,0xd49266,s*31,18,8,79,3,2,1).rotation.z=s*.56
  oval(body,ivory,s*76,105,113,23,29,25,-s*.44)
}
heart(letter,0,-5,10,15,0xe82548)
// 选对后，信封右上角会真的贴上一枚带三横的邮票。
const stamp=group(letter,43,22,13)
box(stamp,0xffefd0,0,0,0,30,33,3,2)
for(const [i,width] of [16,12,21].entries())box(stamp,0x963338,0,8-i*8,2,width,3,2,1)
const receipt=heart(scene,1030,739,510,34,0xff4169)
const stars=Array.from({length:11},(_,i)=>heart(scene,0,0,540,9,i%2?gold:pink))
const clamp=t=>Math.max(0,Math.min(1,t))
const smooth=t=>t*t*(3-2*t)
const lerp=(a,b,t)=>a+(b-a)*t
const pi=Math.PI
// 木纹随顶面一起转动，避免把高光和边缘画死在背景上。
function board(parent,w){
  const shape=new T.Shape(),r=43,x=w/2-10
  shape.moveTo(-x+r,-51)
  shape.lineTo(x-r,-51);shape.quadraticCurveTo(x,-51,x,-51+r)
  shape.lineTo(x,51-r);shape.quadraticCurveTo(x,51,x-r,51)
  shape.lineTo(-x+r,51);shape.quadraticCurveTo(-x,51,-x,51-r)
  shape.lineTo(-x,-51+r);shape.quadraticCurveTo(-x,-51,-x+r,-51)
  const geo=new T.ExtrudeGeometry(shape,{depth:24,bevelSegments:5,bevelThickness:10,bevelSize:10})
  geo.rotateX(-pi/2);geo.translate(0,-12,0)
  const pos=geo.attributes.position,colors=[]
  for(let i=0;i<pos.count;i++){
    const side=clamp((pos.getY(i)+4)/24)
    colors.push(.71+.29*side,.35+.65*side,.2+.8*side)
  }
  geo.setAttribute('color',new T.Float32BufferAttribute(colors,3))
  const art=document.createElement('canvas')
  art.width=768;art.height=160
  const ctx=art.getContext('2d')
  ctx.fillStyle='#fff7e6';ctx.fillRect(0,0,768,160)
  for(let i=0;i<65;i++){
    const px=(i*113)%710,py=(i*71)%160
    ctx.strokeStyle=i%2?'#b04a1620':'#ffffffa8';ctx.lineWidth=i%3+1
    ctx.beginPath();ctx.moveTo(px,py)
    ctx.bezierCurveTo(px+54,py+4,px+98,py-6,px+160,py-1);ctx.stroke()
  }
  const map=new T.CanvasTexture(art)
  map.repeat.set(1/w,1/120);map.offset.set(.5,.5)
  return mesh(parent,geo,new T.MeshStandardMaterial({map,vertexColors:true,roughness:.46}))
}
const planks=[554,390,680].map((w,i)=>{
  const y=558-i*144
  const base=group(scene,800,y,0)
  softShadow(base,4,-25,-118,w*.54,54)
  const ripple=mesh(base,new T.RingGeometry(.977,1,80),flat(0xffffdd,.4),0,-15,-100)
  const deck=group(base)
  deck.rotation.x=.73
  const top=board(deck,w)
  for(const s of [-1,1]){
    oval(deck,0xb45b23,s*(w/2-42),24,0,14,3,14)
    oval(deck,0xffbe2f,s*(w/2-42),25,0,12,7,12)
  }
  const glow=mesh(deck,new T.OctahedronGeometry(1),flat(0xffffcf),-w*.29,42,-26)
  const hit=document.createElement('button')
  hit.className='hit';hit.ariaLabel=['上','中','下'][i]+'面的桥板'
  hit.style.width=(w+32)/16+'%';hit.style.top=(912-y)/9+'%'
  $('pieces').append(hit)
  hit.onclick=()=>trip.tap(i)
  return {w,deck,top,ripple,glow,hit,at:null}
})

let now=0,previous=0,phase,start
let audio
function playVoice(id,release){
  // 每句绑定自己的结束事件，避免旧资源的 error 触发下一句的回调。
  if(audio){
    audio.onended=audio.onerror=null
    audio.pause()
  }
  audio=new Audio(SPEECH[id])
  audio.onended=audio.onerror=release
  audio.play().catch(release)
}
const stampButtons=Array.from($('stamps').children)
function updateUI(state){
  const reset=state.raised.every(at=>at===null)
  phase=state.phase;start=state.start
  canvas.dataset.phase=phase
  $('pieces').hidden=phase!=='build'
  $('stamps').hidden=phase!=='choose'
  $('sign').hidden=phase!=='read'
  $('again').hidden=phase!=='done'
  $('bubble').hidden=!state.caption
  $('bubble').textContent=state.caption
  planks.forEach((p,i)=>{
    p.at=state.raised[i]
    p.hit.disabled=p.at!==null
  })
  if(reset){
    if(letter.parent!==body)body.add(letter)
    letter.rotation.set(0,0,0);letter.position.set(0,111,103);letter.scale.setScalar(1)
    letter.visible=true;stamp.visible=false;receipt.visible=false
    for(const star of stars)star.visible=false
  }
  if(phase==='choose')stampButtons.forEach((b,i)=>{b.textContent=state.order[i]})
  if(phase==='cross')stamp.visible=true
}
const trip=new Trip(playVoice,updateUI)
stampButtons.forEach((b,i)=>{b.onclick=()=>trip.choose(i)})
$('reset').onclick=$('again').onclick=()=>trip.reset()
$('speak').onclick=()=>trip.repeat()

const route=[[235,61,.935],[553,77,.84],[790,297,.68],[810,441,.61],[800,585,.54],[865,665,.47]]
function updateActor(t){
  const crossing=phase==='cross'||phase==='done'
  const step=phase==='done'?5:crossing?clamp((t-.45)/3.75)*5:0
  const k=Math.min(4,Math.floor(step)),a=route[k],b=route[k+1]
  const frac=step-k,jump=Math.sin(pi*frac),u=smooth(frac)
  const x=lerp(a[0],b[0],u),y=lerp(a[1],b[1],u),scale=lerp(a[2],b[2],u)
  fairy.position.set(x,y+jump*74,500);fairy.scale.setScalar(scale)
  ground.position.set(x+14,y,245);ground.scale.setScalar(scale*(1-.32*jump))
  body.position.y=Math.sin(now*3)*4
  head.rotation.z=.05*Math.sin(now*2)
  cap.rotation.z=.034*Math.sin(now*2-.44)+.13*Math.sin(frac*pi*2)*jump
  body.rotation.y=.28+.12*Math.sin(now*1.8)+.44*jump
  feet.forEach((foot,i)=>foot.position.y=25+(i===k%2?20:4)*jump)
  for(const eye of eyes)eye.scale.y=Math.max(.06,Math.min(1,Math.abs(now%3.7-3.48)*13))
  if(step===5&&phase==='cross'){
    const fly=clamp((t-4.2)/.68)
    if(letter.parent===body){scene.attach(letter);letter.rotation.set(0,0,0)}
    letter.position.set(880+fly*150,716+fly*79+64*Math.sin(pi*fly),645)
    letter.scale.setScalar(.47*(1-fly))
    if(fly===1){
      letter.visible=false;receipt.visible=true
      trip.arrive()
    }
  }
  if(phase==='done'){
    const age=now-start
    receipt.position.y=774+Math.sin(age*3)*9
    stars.forEach((s,i)=>{
      const f=clamp(age/1.6-i*.025)
      s.visible=f>0&&f<1
      s.position.set(1030+Math.cos(i*2.4)*235*f,770+Math.sin(i*2.4)*125*f-110*f*f,540)
      s.scale.setScalar(17*Math.sin(f*pi))
    })
  }
}
function frame(ms){
  now+=Math.min(.1,(ms-previous)/1000);previous=ms
  trip.tick(now)
  const first=planks.findIndex(p=>p.at===null)
  planks.forEach((p,i)=>{
    const active=p.at!==null
    const age=active?now-p.at:0
    const f=active?clamp(age/.45):0
    const pulse=(1+Math.sin(now*4-i))*.5
    p.deck.position.y=lerp(-24,0,smooth(f))+Math.sin(pi*f)*18+(active?0:pulse*5)
    p.deck.rotation.x=.73+.24*Math.sin(f*pi)
    p.top.material.color.set(active?0xf98a22:0xffd579)
    p.glow.visible=i===first||(active&&age<.6)
    p.glow.scale.set(9+6*pulse,16+9*pulse,8)
    const wave=active?clamp(age/.9):pulse*.32
    p.ripple.scale.set(p.w*.535+wave*52,50+wave*35,1)
    p.ripple.material.opacity=.4*(1-wave)
    const shrink=phase==='choose'?1-smooth(clamp((now-start)/.42)):phase==='cross'?smooth(clamp((now-start)/.36)):1
    p.deck.parent.scale.setScalar(Math.max(.001,shrink))
  })
  updateActor(now-start)
  renderer.render(scene,camera)
  requestAnimationFrame(frame)
}
requestAnimationFrame(frame)
