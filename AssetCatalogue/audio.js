import{migrate,update,status,labels}from '../library/reviews.js';
let reviews=migrate();
const $=id=>document.getElementById(id);
const player=$('player'),pack=$('pack'),category=$('category'),search=$('search'),only=$('onlyFavorites');
const key='greenhill-audio-favorites-v1';let favorites=new Set(),sounds=[],filtered=[],selected=null,limit=80;
favorites=new Set(Object.keys(reviews).filter(id=>reviews[id]==='favorite'));
function persist(){try{localStorage.setItem(key,JSON.stringify([...favorites]));}catch{$('copyStatus').textContent='Pamięć przeglądarki niedostępna. Skopiuj listę.';}}
function categories(){const current=category.value;const names=[...new Set(sounds.filter(s=>!pack.value||s.pack===pack.value).map(s=>s.category))].sort();category.replaceChildren(new Option('Wszystkie kategorie',''),...names.map(n=>new Option(n,n)));if(names.includes(current))category.value=current;}
function render(){
 $('count').textContent=filtered.length+' z '+sounds.length;
 $('favCount').textContent=favorites.size;$('copy').disabled=!favorites.size;
 const i=filtered.findIndex(s=>s.id===selected?.id);
 $('prev').disabled=i<=0;$('next').disabled=i<0||i===filtered.length-1;
 $('favorite').disabled=!selected;$('play').disabled=!selected;
 const marked=!!selected&&favorites.has(selected.id);$('favorite').setAttribute('aria-pressed',String(marked));$('favorite').textContent=marked?'★ Wybrany':'☆ Zapisz dźwięk';
 $('list').replaceChildren();if(!filtered.length){const p=document.createElement('p');p.className='empty';p.textContent='Brak pasujących nagrań.';$('list').append(p);}
 for(const s of filtered.slice(0,limit)){const b=document.createElement('button');b.className='item'+(s.id===selected?.id?' active':'');b.dataset.id=s.id;const label=document.createElement('span');label.textContent=s.name;const meta=document.createElement('small');meta.textContent=s.packName+' · '+s.category;label.append(meta);const star=document.createElement('span');star.className='star';star.textContent=favorites.has(s.id)?'★':'';b.append(label,star);b.onclick=()=>select(s);$('list').append(b);}
 $('more').hidden=filtered.length<=limit;
 const review=$('reviewStatus');review.disabled=!selected||!!selected.used;review.value=selected?status(selected,reviews):'new';$('favorite').disabled=!selected||!!selected.used;$('assetDetails').textContent=selected?selected.author+' · '+selected.license+(selected.used?' · '+selected.used.path:''):'';
}
function select(s){
 player.pause();selected=s||null;
 if(!s){player.removeAttribute('src');player.load();$('soundName').textContent='Brak nagrania';$('soundMeta').textContent='';$('status').textContent='Zmień filtry.';$('source').replaceChildren();$('packLabel').textContent='Biblioteka audio';render();return;}
 $('soundName').textContent=s.name;$('packLabel').textContent=s.packName;$('soundMeta').textContent=s.category+' · '+s.format+' · '+Math.max(1,Math.round(s.bytes/1024))+' kB';$('status').textContent='Wybierz Odsłuchaj';
 const link=document.createElement('a');link.href=s.source;link.textContent=s.author+' — źródło';const license=document.createElement('a');license.href='assets/'+s.pack+'/LICENSE.txt';license.textContent=s.license;$('source').replaceChildren(link,' · ',license);
 player.src=s.src;player.load();render();
}
function filter(){limit=80;filtered=sounds.filter(s=>(!pack.value||s.pack===pack.value)&&(!category.value||s.category===category.value)&&(!only.checked||favorites.has(s.id))&&s.name.toLowerCase().includes(search.value.trim().toLowerCase()));if(!selected||!filtered.some(s=>s.id===selected.id))select(filtered[0]);else render();}
async function toggle(){if(!selected)return;if(!player.paused){player.pause();return;}try{player.currentTime=0;await player.play();}catch{$('status').textContent='Nie można odtworzyć nagrania.';}}
player.addEventListener('play',()=>{$('play').textContent='⏸ Pauza';$('status').textContent='Odtwarzanie';});
player.addEventListener('pause',()=>{$('play').textContent='▶ Odsłuchaj';});
player.addEventListener('ended',()=>{$('play').textContent='▶ Odsłuchaj';$('status').textContent='Odsłuch zakończony';});
player.addEventListener('loadedmetadata',()=>{if(selected&&Number.isFinite(player.duration))$('soundMeta').textContent=selected.category+' · '+selected.format+' · '+player.duration.toFixed(1)+' s';});
player.addEventListener('error',()=>{if(selected)$('status').textContent='Nie można wczytać pliku audio.';});
$('play').onclick=toggle;$('repeat').onclick=()=>{player.loop=!player.loop;$('repeat').setAttribute('aria-pressed',String(player.loop));};
$('prev').onclick=()=>select(filtered[filtered.findIndex(s=>s.id===selected?.id)-1]);$('next').onclick=()=>select(filtered[filtered.findIndex(s=>s.id===selected?.id)+1]);
function setReview(value){if(!selected||selected.used)return;const ok=update(selected,value,reviews);favorites=new Set(sounds.filter(a=>status(a,reviews)==='favorite').map(a=>a.id));$('copyStatus').textContent=ok?'Ocena zapisana.':'Nie udało się zapisać oceny.';filter();}
$('favorite').onclick=()=>{if(selected)setReview(favorites.has(selected.id)?'new':'favorite');};$('reviewStatus').onchange=()=>setReview($('reviewStatus').value);
$('more').onclick=()=>{limit+=80;render();};pack.onchange=()=>{categories();filter();};category.onchange=filter;search.oninput=filter;only.onchange=filter;
$('copy').onclick=async()=>{const text=sounds.filter(s=>favorites.has(s.id)).map(s=>s.packName+' | '+s.name+' ['+s.id+']').join('\n');try{await navigator.clipboard.writeText(text);$('copyStatus').textContent='Lista skopiowana. Wklej ją do rozmowy z ChatGPT.';}catch{const t=document.createElement('textarea');t.value=text;t.readOnly=true;t.rows=5;t.style.width='100%';$('copyStatus').replaceChildren(t);t.select();}};
const layers=[{select:$('musicLayer'),volume:$('musicVolume'),audio:$('musicPlayer'),category:'Motywy muzyczne'},{select:$('ambientLayer'),volume:$('ambientVolume'),audio:$('ambientPlayer'),category:'Odgłosy natury'}];
let mixRevision=0;
function stopMix(){++mixRevision;for(const l of layers){l.audio.pause();l.audio.currentTime=0;}$('mixStop').disabled=true;}
function updateMix(){stopMix();for(const l of layers){const a=sounds.find(s=>s.id===l.select.value);if(a)l.audio.src=a.src;else l.audio.removeAttribute('src');l.audio.volume=Number(l.volume.value);}$('mixPlay').disabled=!layers.some(l=>l.select.value);$('mixExport').disabled=$('mixPlay').disabled;}
function initMix(){for(const l of layers){l.select.replaceChildren(new Option('Brak',''),...sounds.filter(s=>s.category===l.category).map(s=>new Option(s.name+' · '+s.packName,s.id)));l.select.onchange=updateMix;l.volume.oninput=()=>{l.audio.volume=Number(l.volume.value);};}updateMix();}
$('mixPlay').onclick=async()=>{player.pause();stopMix();const token=mixRevision;try{await Promise.all(layers.filter(l=>l.select.value).map(l=>l.audio.play()));if(token!==mixRevision)return;$('mixStop').disabled=false;$('mixStatus').textContent='Odtwarzanie miksu';}catch(e){if(token===mixRevision){stopMix();$('mixStatus').textContent='Nie można odtworzyć miksu: '+e.message;}}};
$('mixStop').onclick=()=>{stopMix();$('mixStatus').textContent='Miks zatrzymany';};
player.addEventListener('play',()=>{stopMix();$('mixStatus').textContent='';});
$('mixExport').onclick=()=>{const settings={version:1,layers:layers.map(l=>({assetId:l.select.value||null,volume:Number(l.volume.value),loop:true}))};const url=URL.createObjectURL(new Blob([JSON.stringify(settings,null,2)],{type:'application/json'}));const a=document.createElement('a');a.href=url;a.download='greenhill-audio-mix.json';a.click();setTimeout(()=>URL.revokeObjectURL(url),2000);};
try{const r=await fetch('catalogue.json');if(!r.ok)throw Error('catalogue');sounds=await r.json();initMix();favorites=new Set([...favorites].filter(id=>sounds.some(s=>s.id===id)));const names=new Map(sounds.map(s=>[s.pack,s.packName]));pack.replaceChildren(new Option('Wszystkie paczki',''),...Array.from(names,([id,name])=>new Option(name,id)));const params=new URLSearchParams(location.search);const wanted=sounds.find(a=>a.id===params.get('id'));if(wanted)pack.value=wanted.pack;else if(params.has('pack'))pack.value=params.get('pack');categories();if(wanted)category.value=wanted.category;else if(params.has('category'))category.value=params.get('category');filter();if(wanted)select(wanted);}catch{$('status').textContent='Nie udało się wczytać katalogu. Odśwież stronę.';}
