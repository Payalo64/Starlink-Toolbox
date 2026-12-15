(function(root){'use strict';
const KEY='toolbox.preferences.v1';
function parse(raw){try{const p=JSON.parse(raw);return {theme:p?.theme==='light'?'light':'dark',compact:p?.compact===true};}catch{return {theme:'dark',compact:false};}}
function serialize(p){return JSON.stringify(parse(JSON.stringify(p)));}
const api={KEY,parse,serialize};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.ToolboxPreferences=api;
})(typeof globalThis!=='undefined'?globalThis:this);
