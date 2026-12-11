// One preference store shared by all catalogue pages, never by the game.
export const key='greenhill-asset-review-v1';
export const labels={new:'Nowy',favorite:'Ulubiony',accepted:'Zaakceptowany',rejected:'Odrzucony',used:'W grze'};
export function read(){try{const v=JSON.parse(localStorage.getItem(key)||'{}');return v&&typeof v==='object'&&!Array.isArray(v)?Object.fromEntries(Object.entries(v).filter(([id,s])=>typeof id==='string'&&['favorite','accepted','rejected'].includes(s))):{};}catch{return {};}}
export function legacy(){const out={};for(const k of ['greenhill-model-favorites-v1','greenhill-audio-favorites-v1']){try{const arr=JSON.parse(localStorage.getItem(k)||'[]');if(Array.isArray(arr))for(const id of arr)if(typeof id==='string')out[id]='favorite';}catch{}}return out;}
export function migrate(){const data=read();try{if(!localStorage.getItem(key)){Object.assign(data,legacy());write(data);}}catch{}return data;}
export function write(data){try{localStorage.setItem(key,JSON.stringify(data));return true;}catch{return false;}}
export function status(item,data){return item.used?'used':(data[item.id]||'new');}
export function update(item,value,data){if(item.used)return false;if(value==='new')delete data[item.id];else if(['favorite','accepted','rejected'].includes(value))data[item.id]=value;else return false;return write(data);}
export function exported(data){return JSON.stringify({schema:1,reviews:data},null,2);}
export function imported(raw){const v=JSON.parse(raw);if(v?.schema!==1||!v.reviews||typeof v.reviews!=='object'||Array.isArray(v.reviews))throw Error('Nieprawidłowy plik');const entries=Object.entries(v.reviews);if(entries.length>50000||entries.some(([id,s])=>!id.includes(':')||id.length>1024||!['favorite','accepted','rejected'].includes(s)))throw Error('Nieprawidłowe statusy');return Object.fromEntries(entries);}
