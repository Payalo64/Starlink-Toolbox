const assert=require('node:assert/strict'),p=require('./preferences.js');
const test=(n,f)=>{f();console.log('PASS '+n)};
test('preferences defaults',()=>assert.deepEqual(p.parse(null),{theme:'dark',compact:false}));
test('preferences valid',()=>assert.deepEqual(p.parse('{"theme":"light","compact":true}'),{theme:'light',compact:true}));
test('preferences invalid JSON',()=>assert.deepEqual(p.parse('{'),p.parse(null)));
test('preferences strict types',()=>assert.deepEqual(p.parse('{"theme":"bad","compact":"true"}'),p.parse(null)));
test('preferences whitelist',()=>assert.equal(p.serialize({theme:'light',compact:true,secret:'private'}),'{"theme":"light","compact":true}'));
