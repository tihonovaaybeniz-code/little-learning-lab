// 所有运行资源内嵌，方便断网后直接用浏览器打开。
const fs=require('node:fs')
const read=file=>fs.readFileSync(file,'utf8')
const data=(file,type)=>'data:'+type+';base64,'+fs.readFileSync(file).toString('base64')
const script=require('esbuild').buildSync({nodePaths:require.resolve.paths('three'),entryPoints:['game.js'],bundle:true,minify:true,write:false,define:{
  SPEECH:JSON.stringify(Array.from({length:8},(_,i)=>data('voice/'+i+'.mp3','audio/mpeg')))
}}).outputFiles[0].text
fs.mkdirSync('dist',{recursive:true})
fs.writeFileSync('dist/bridge.html',read('index.html')
  .replace('BACKGROUND',data('溪岸.png','image/png'))
  .replace('/*BUNDLE*/',()=>script.replaceAll('</script','<\\/script'))
  +'\n<!-- 心愿桥\n'+read('../LICENSE')+'-->\n<!-- Three.js\n'+read('Three.LICENSE')+'-->')
