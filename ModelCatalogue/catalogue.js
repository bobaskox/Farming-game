import{migrate,update,status,labels}from '../library/reviews.js';
let reviews=migrate();
const $=id=>document.getElementById(id);
const viewer=$('viewer'), pack=$('pack'), category=$('category'), search=$('search'), only=$('onlyFavorites');
const KEY='greenhill-model-favorites-v1';
let models=[], filtered=[], selected=null, limit=80;
let favorites=new Set();
favorites=new Set(Object.keys(reviews).filter(id=>reviews[id]==='favorite'));
function persist(){try{localStorage.setItem(KEY,JSON.stringify([...favorites]));}catch{$('copyStatus').textContent='Pamięć przeglądarki niedostępna. Skopiuj listę przed zamknięciem.';}}
function updateCategories(){
 const current=category.value;
 const values=[...new Set(models.filter(m=>!pack.value||m.pack===pack.value).map(m=>m.category))].sort((a,b)=>a.localeCompare(b,'pl'));
 if(values.some(c=>c.startsWith('Zwierzęta ')))values.unshift('Zwierzęta');
 category.replaceChildren(new Option('Wszystkie kategorie',''),...values.map(c=>new Option(c,c)));
 if(values.includes(current))category.value=current;
}
function matches(m){return (!pack.value||m.pack===pack.value)&&(!category.value||(category.value==='Zwierzęta'?m.category.startsWith('Zwierzęta '):m.category===category.value))&&(!only.checked||favorites.has(m.id))&&m.name.toLowerCase().includes(search.value.trim().toLowerCase());}
function updateButtons(){
 const i=filtered.findIndex(m=>m.id===selected?.id);
 $('prev').disabled=i<=0;$('next').disabled=i<0||i>=filtered.length-1;
 $('favorite').disabled=!selected;$('favorite').setAttribute('aria-pressed',String(!!selected&&favorites.has(selected.id)));
 $('favorite').textContent=selected&&favorites.has(selected.id)?'★ Wybrany':'☆ Zapisz model';
 $('favCount').textContent=favorites.size;$('copy').disabled=!favorites.size;
 const review=$('reviewStatus');review.disabled=!selected||!!selected.used;review.value=selected?status(selected,reviews):'new';$('favorite').disabled=!selected||!!selected.used;$('assetDetails').replaceChildren();if(selected){const a=document.createElement('a');a.href=selected.source;a.textContent=selected.author+' — źródło';const l=document.createElement('a');l.href='assets/'+selected.pack+'/LICENSE.txt';l.textContent=selected.license;$('assetDetails').append(a,' · ',l,selected.used?' · '+selected.used.path:'');if(selected.origin){const origin=document.createElement('span');origin.textContent=' · '+(selected.origin.aiContent?'Model wspomagany AI':selected.origin.method||'');$('assetDetails').append(origin);}if(selected.triangles){$('assetDetails').append(' · '+selected.triangles+' trójkątów');}}
}
function render(){
 $('count').textContent=filtered.length+' z '+models.length;
 const list=$('list');list.replaceChildren();
 if(!filtered.length){const p=document.createElement('p');p.className='empty';p.textContent='Brak modeli pasujących do filtrów.';list.append(p);}
 for(const m of filtered.slice(0,limit)){
  const b=document.createElement('button');b.type='button';b.className='item'+(m.id===selected?.id?' active':'');b.dataset.id=m.id;
  const text=document.createElement('span');text.textContent=m.name;
  const sub=document.createElement('small');sub.textContent=m.packName+' · '+m.category;text.append(sub);
  const star=document.createElement('span');star.className='star';star.textContent=favorites.has(m.id)?'★':'';
  b.append(text,star);b.addEventListener('click',()=>select(m));list.append(b);
 }
 $('more').hidden=filtered.length<=limit;updateButtons();
}
function resetCamera(){viewer.cameraOrbit='35deg 70deg auto';viewer.cameraTarget='auto auto auto';viewer.fieldOfView='auto';if(viewer.loaded)viewer.jumpCameraToGoal();}
function select(m){
 viewer.pause();$('animationPanel').hidden=true;$('animation').replaceChildren();$('animationPlay').textContent='Odtwórz';selected=m||null;
 if(!m){viewer.removeAttribute('src');$('modelName').textContent='Brak modelu';$('modelMeta').textContent='';$('status').textContent='Zmień filtry, aby wyświetlić model.';$('packLabel').textContent='Biblioteka • CC0';render();return;}
 $('modelName').textContent=m.name;$('packLabel').textContent=m.packName+' • '+m.license;
 $('modelMeta').textContent=m.category+' · '+Math.max(1,Math.round(m.bytes/1024))+' kB · GLB';
 $('status').textContent='Ładowanie modelu…';
 viewer.alt='Model 3D '+m.name;resetCamera();viewer.src=m.src;render();
}
function filter(){
 limit=80;filtered=models.filter(matches);
 if(!selected||!filtered.some(m=>m.id===selected.id)) select(filtered[0]);else render();
}
function showAnimations(){
 const clips=viewer.availableAnimations||[];$('animationPanel').hidden=!clips.length;
 $('animation').replaceChildren(...clips.map((name,i)=>new Option(name||'Animacja '+(i+1),name)));
 $('animationCount').textContent=clips.length+' animacji';if(!clips.length)return;
 const preferred=clips.find(n=>/idle|rest|stand/i.test(n))||clips[0];
 $('animation').value=preferred;viewer.animationName=preferred;viewer.timeScale=Number($('animationSpeed').value);viewer.play();$('animationPlay').textContent='Pauza';
}
viewer.addEventListener('load',()=>{$('status').textContent='Model gotowy';showAnimations();});
$('animation').onchange=()=>{viewer.animationName=$('animation').value;viewer.currentTime=0;viewer.play();$('animationPlay').textContent='Pauza';};
$('animationPlay').onclick=()=>{if(viewer.paused){viewer.play();$('animationPlay').textContent='Pauza';}else{viewer.pause();$('animationPlay').textContent='Odtwórz';}};
$('animationReset').onclick=()=>{viewer.currentTime=0;};
$('animationSpeed').onchange=()=>{viewer.timeScale=Number($('animationSpeed').value);};
viewer.addEventListener('error',()=>{$('status').textContent='Nie można wyświetlić modelu. Wybierz inny lub odśwież stronę.';});
pack.addEventListener('change',()=>{updateCategories();filter();});category.addEventListener('change',filter);search.addEventListener('input',filter);only.addEventListener('change',filter);
$('prev').addEventListener('click',()=>select(filtered[filtered.findIndex(m=>m.id===selected?.id)-1]));
$('next').addEventListener('click',()=>select(filtered[filtered.findIndex(m=>m.id===selected?.id)+1]));
$('reset').addEventListener('click',resetCamera);
$('rotate').addEventListener('click',()=>{viewer.autoRotate=!viewer.autoRotate;$('rotate').setAttribute('aria-pressed',String(viewer.autoRotate));});
function setReview(value){if(!selected||selected.used)return;const ok=update(selected,value,reviews);favorites=new Set(models.filter(a=>status(a,reviews)==='favorite').map(a=>a.id));$('copyStatus').textContent=ok?'Ocena zapisana.':'Nie udało się zapisać oceny.';filter();}
$('favorite').onclick=()=>{if(selected)setReview(favorites.has(selected.id)?'new':'favorite');};$('reviewStatus').onchange=()=>setReview($('reviewStatus').value);
$('more').addEventListener('click',()=>{limit+=80;render();});
$('copy').addEventListener('click',async()=>{
 const content=models.filter(m=>favorites.has(m.id)).map(m=>m.packName+' | '+m.category+' | '+m.name+' ['+m.id+']').join('\n');
 try{await navigator.clipboard.writeText(content);$('copyStatus').textContent='Lista skopiowana. Wklej ją do rozmowy z ChatGPT.';}
 catch{const box=document.createElement('textarea');box.value=content;box.readOnly=true;box.rows=5;box.style.width='100%';$('copyStatus').replaceChildren(box);box.select();}
});
try{
 const response=await fetch('catalogue.json');if(!response.ok)throw Error('catalogue');
 models=await response.json();favorites=new Set([...favorites].filter(id=>models.some(m=>m.id===id)));
 const names=new Map(models.map(m=>[m.pack,m.packName]));pack.replaceChildren(new Option('Wszystkie paczki',''),...Array.from(names,([id,name])=>new Option(name,id)));
 const params=new URLSearchParams(location.search);const wanted=models.find(a=>a.id===params.get('id'));if(wanted)pack.value=wanted.pack;else if(params.has('pack'))pack.value=params.get('pack');updateCategories();if(wanted)category.value=wanted.category;else if(params.has('category'))category.value=params.get('category');filter();if(wanted)select(wanted);
}catch{$('status').textContent='Nie udało się wczytać katalogu. Odśwież stronę.';}
