(function(root){'use strict';
const MAX=30, MAX_STORED=16384, KEY='toolbox.structure.history.v1';
const fields=['nodes','keys','depth'];
function summary(r){if(!r||r.scope!=='structure-only')throw Error('Invalid report');const o={scope:'structure-only'};for(const k of fields){const n=r[k];if(!Number.isSafeInteger(n)||n<0||n>100000||(k==='depth'&&n>64))throw Error('Invalid count');o[k]=n;}if(o.nodes<1||o.keys>=o.nodes||o.depth>=o.nodes)throw Error('Invalid structure');return o;}
function restore(raw){try{if(typeof raw!=='string'||raw.length>MAX_STORED)return [];const x=JSON.parse(raw);if(!Array.isArray(x))return [];const valid=[];for(const row of x.slice(0,MAX)){try{valid.push(summary(row));}catch{}}return valid;}catch{return [];}}
function add(history,report){return [summary(report),...history.map(summary)].slice(0,MAX);}
function csv(history){return 'nodes,keys,depth\r\n'+history.map(r=>{const s=summary(r);return fields.map(k=>s[k]).join(',');}).join('\r\n')+'\r\n';}
const api={MAX,KEY,summary,restore,add,csv};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.ToolboxHistory=api;
})(typeof globalThis!=='undefined'?globalThis:this);
