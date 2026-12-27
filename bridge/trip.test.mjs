import test from 'node:test'
import assert from 'node:assert/strict'
import { Trip } from './trip.mjs'

// 只核对状态、计数和回调顺序。测试不访问浏览器、画布和扬声器。
function setup(random=0){
  const events=[],finish=[]
  const game=new Trip((id,done)=>{events.push(id);finish.push(done)},()=>{},()=>random)
  return {game,events,finish}
}

test('乱序快速点板，每块仅计算一次，依次播完三个数字',()=>{
  const {game,events,finish}=setup()
  game.tap(1);game.tap(1);game.tap(2);game.tap(0)
  assert.deepEqual(events,[1])
  assert.equal(game.phase,'read')
  game.tick(1);finish[0]();finish[0]()
  assert.deepEqual(events,[1,2])
  finish[1]();finish[2]()
  game.tick(5);assert.equal(game.phase,'read')
  game.tick(6);assert.equal(game.phase,'choose')
  assert.deepEqual(events,[1,2,3,4])
})

test('重新开始取消上一轮计数，迟到的结束事件不影响新进度',()=>{
  const {game,events,finish}=setup()
  game.tap(0);game.tap(2);game.tap(1)
  game.reset();finish[0]();game.tick(50)
  assert.equal(game.phase,'build')
  assert.deepEqual(game.raised,[null,null,null])
  assert.deepEqual(events,[1,0])
  game.tap(0)
  assert.deepEqual(events,[1,0,1])
})

test('复听三时清除未播完的旧计数，等复听结束再出题',()=>{
  const {game,events,finish}=setup()
  game.tap(2);game.tap(0);game.tap(1)
  game.tick(2);game.repeat();finish[0]()
  game.tick(9);assert.equal(game.phase,'read')
  finish[1]();game.tick(10)
  assert.equal(game.phase,'choose')
  assert.deepEqual(events,[1,3,4])
})

for(const order of [0,1]){
  test('邮票顺序 '+(order+1)+'，无音频仍能过关，选错可再选',()=>{
    const {game,events}=setup(order)
    for(let i=0;i<3;i++)game.tap(i)
    game.tick(16)
    assert.equal(game.phase,'choose')
    game.choose(order)
    assert.equal(game.phase,'choose')
    assert.equal(events.at(-1),5)
    game.choose(1-order);game.choose(order)
    assert.equal(game.phase,'cross')
    game.arrive();game.arrive()
    assert.equal(game.phase,'done')
    assert.deepEqual(events.slice(-3),[5,6,7])
    game.reset();assert.equal(game.phase,'build')
    assert.equal(events.at(-1),0)
  })
}
