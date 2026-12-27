// 关卡和语音共享一条时间线。计数按顺序播，重开后迟到的回调不再改动新一轮。
export class Trip {
  constructor(play, changed, random=Math.random){
    this.play=play
    this.changed=changed
    this.random=random
    this.request=0
    this.now=0
    this.reset(false)
  }

  stage(phase,text){
    this.phase=phase
    this.start=this.now
    this.caption=text
    this.changed(this)
  }

  voice(id,counting=false){
    const ticket=++this.request
    this.counting=counting
    if(!counting)this.queue.length=0
    if(id===3)this.until=this.now+4.85
    this.prompt=id
    this.play(id,()=>{
      if(ticket!==this.request)return
      this.request++
      this.counting=false
      if(this.queue.length)this.voice(this.queue.shift(),true)
    })
  }

  reset(play=true){
    this.request++
    this.queue=[]
    this.counting=false
    this.until=0
    this.prompt=0
    this.order=[]
    this.raised=[null,null,null]
    this.stage('build','点一点，让三块桥板浮起来')
    if(play)this.voice(0)
  }

  repeat(){
    if(this.phase==='read'){
      this.queue.length=0
      this.start=this.now
      this.voice(3,true)
    }else this.voice(this.phase==='build'?0:this.prompt)
  }

  tap(index){
    if(this.phase!=='build'||this.raised[index]!==null)return
    this.raised[index]=this.now
    const count=this.raised.filter(v=>v!==null).length
    if(this.counting)this.queue.push(count)
    else this.voice(count,true)
    if(count===3)this.stage('read','三块桥板，三条横')
    else this.stage('build',count===1?'还差两块桥板':'还差一块桥板')
  }

  tick(now){
    this.now=now
    if(this.phase!=='read')return
    // 禁止播放或浏览器迟迟不回调时，可以靠字幕继续。
    if((!this.counting&&this.until>0&&now>=this.until)||now-this.start>=15){
      this.order=this.random()<.5?['二','三']:['三','二']
      this.stage('choose','给信贴上“三”的邮票')
      this.voice(4)
    }
  }

  choose(i){
    if(this.phase!=='choose'||!this.order[i])return
    if(this.order[i]==='二'){
      this.stage('choose','二有两横，找找三横的吧')
      this.voice(5)
    }else{
      this.stage('cross','')
      this.voice(6)
    }
  }

  arrive(){
    if(this.phase!=='cross')return
    this.stage('done','三块桥板，一封心愿信！')
    this.voice(7)
  }
}
