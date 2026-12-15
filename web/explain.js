(function(root){'use strict';
function explain(r){
 if(!r||r.scope!=='structure-only')throw Error('Invalid structural report');
 const fields=['nodes','keys','depth'];for(const k of fields)if(!Number.isSafeInteger(r[k])||r[k]<0)throw Error('Invalid count');
 const items=[['Вузли',r.nodes],['Ключі',r.keys],['Глибина',r.depth]];
 const notes=['Вузли включають кореневий елемент і всі вкладені значення.','Ключі — кількість властивостей об’єктів; елементи масивів не є ключами.','Глибина кореня дорівнює нулю.'];
 const q=r.quality||{};
 for(const [k,label] of [['emptyObjects','Порожні об’єкти'],['emptyArrays','Порожні масиви'],['emptyStrings','Порожні рядки'],['nonFiniteNumbers','Числа поза діапазоном']]){
  const n=q[k];if(!Number.isSafeInteger(n)||n<0||n>r.nodes)throw Error('Invalid quality count');
  items.push([label,n]);
 }
 if(q.emptyObjects+q.emptyArrays+q.emptyStrings>0)notes.push('Порожні значення можуть бути допустимими: їх наявність не є помилкою сама по собі.');
 if(q.nonFiniteNumbers>0)notes.push('Частина чисел не представлена скінченним числом у цьому середовищі; не використовуйте цей звіт як числове джерело.');
 notes.push('Це пояснення структури файлу, а не оцінка справності обладнання.');
 return {items,notes};
}
function reportText(r){const e=explain(r);return ['STARLINK TOOLBOX — 0.7.0 Alpha','Структурний звіт JSON','',...e.items.map(([label,n])=>`${label}: ${n}`),'',...e.notes].join('\n')+'\n';}
const api={explain,reportText};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.ToolboxExplain=api;
})(typeof globalThis!=='undefined'?globalThis:this);
