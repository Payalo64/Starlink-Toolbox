const a=require('node:assert/strict'), h=require('./history'), {inspect}=require('./core');
let r=inspect('{"secret":"private","nested":[1,2]}');
function test(n,f){f();console.log('PASS '+n)}
test('whitelist only',()=>a.deepEqual(Object.keys(h.summary(r)),['scope','nodes','keys','depth']));
test('no source values or names',()=>a.ok(!/secret|private|nested/.test(JSON.stringify(h.add([],r)))));
test('bounded history',()=>{let x=[];for(let i=0;i<40;i++)x=h.add(x,r);a.equal(x.length,30)});
test('malformed storage',()=>a.deepEqual(h.restore('{'),[]));
test('invalid counts rejected',()=>a.throws(()=>h.summary({...r,nodes:'=formula'})));
test('restore strips extras',()=>a.deepEqual(h.restore(JSON.stringify([{...r,extra:'sensitive'}])),[h.summary(r)]));
test('csv numeric only',()=>a.equal(h.csv([r]),`nodes,keys,depth\r\n${r.nodes},${r.keys},${r.depth}\r\n`));
test('invalid depth',()=>a.throws(()=>h.summary({...r,depth:65})));
test('recover valid rows alongside corrupt ones',()=>a.deepEqual(h.restore(JSON.stringify([r,null,{...r,depth:-1},r])),[h.summary(r),h.summary(r)]));
test('reject oversized stored data',()=>a.deepEqual(h.restore(' '.repeat(17000)+'[]'),[]));
