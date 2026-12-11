import * as THREE from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
const $=id=>document.getElementById(id);
const scene=new THREE.Scene();scene.background=new THREE.Color(0xdce7d3);
const camera=new THREE.PerspectiveCamera(42,1,.05,150);
const renderer=new THREE.WebGLRenderer({antialias:true});renderer.setPixelRatio(Math.min(devicePixelRatio,1.5));renderer.outputColorSpace=THREE.SRGBColorSpace;$('scene').append(renderer.domElement);
const controls=new OrbitControls(camera,renderer.domElement);controls.enableDamping=true;controls.maxDistance=60;controls.minDistance=1;controls.maxPolarAngle=Math.PI/2-.02;
scene.add(new THREE.HemisphereLight(0xfff8ea,0x82926a,2.2));const sun=new THREE.DirectionalLight(0xfff2d8,2);sun.position.set(6,10,5);scene.add(sun,new THREE.GridHelper(60,60,0x7d916c,0xaab99b));
function reset(){camera.position.set(7,6,9);controls.target.set(0,.5,0);controls.update();}reset();
new ResizeObserver(()=>{const w=$('scene').clientWidth,h=$('scene').clientHeight;if(!w||!h)return;camera.aspect=w/h;camera.updateProjectionMatrix();renderer.setSize(w,h,false);}).observe($('scene'));
renderer.setAnimationLoop(()=>{controls.update();renderer.render(scene,camera);});
const loader=new GLTFLoader(), entries=[], fields=['x','z','y','rotation','scale'];let assets=[],selected=null,serial=0,busy=false;
const cache=new Map();
async function load(asset){if(!cache.has(asset.id)){cache.set(asset.id,loader.loadAsync(asset.src).then(g=>g.scene).catch(e=>{cache.delete(asset.id);throw e;}));}return (await cache.get(asset.id)).clone(true);}
function message(t){$('status').textContent=t;}
function renderAssets(){const q=$('search').value.toLowerCase().trim();const old=$('asset').value;const filtered=assets.filter(a=>[a.name,a.category,a.packName].join(' ').toLowerCase().includes(q));$('asset').replaceChildren(...filtered.map(a=>new Option(a.name+' · '+a.packName,a.id)));if(filtered.some(a=>a.id===old))$('asset').value=old;$('asset').disabled=!filtered.length;$('add').disabled=busy||!filtered.length||entries.length>=24;}
function refresh(){const active=entries.find(e=>e.id===selected);$('objects').replaceChildren(...entries.map(e=>new Option('#'+e.id+' '+e.asset.name,String(e.id))));if(active)$('objects').value=String(active.id);$('objects').disabled=!entries.length;for(const f of fields){$(f).disabled=!active;if(active)$(f).value=active.t[f];}$('duplicate').disabled=busy||!active||entries.length>=24;$('remove').disabled=busy||!active;$('clear').disabled=busy||!entries.length;$('export').disabled=!entries.length;renderAssets();$('scene').dataset.count=String(entries.length);}
function apply(e){e.node.position.set(e.t.x,e.t.y,e.t.z);e.node.rotation.y=THREE.MathUtils.degToRad(e.t.rotation);e.node.scale.setScalar(e.t.scale);}
async function add(asset,t){if(!asset||busy||entries.length>=24)return;busy=true;refresh();try{const model=await load(asset);const node=new THREE.Group();node.add(model);const bounds=new THREE.Box3().setFromObject(model);if(!bounds.isEmpty()){const center=bounds.getCenter(new THREE.Vector3());model.position.sub(new THREE.Vector3(center.x,bounds.min.y,center.z));}const entry={id:++serial,asset,node,t:t||{x:entries.length%4*2,z:Math.floor(entries.length/4)*2,y:0,rotation:0,scale:1}};apply(entry);scene.add(node);entries.push(entry);selected=entry.id;message('Dodano '+asset.name);}catch(e){message('Nie udało się wczytać modelu.');}finally{busy=false;refresh();}}
$('search').oninput=renderAssets;$('asset').onchange=renderAssets;$('add').onclick=()=>add(assets.find(a=>a.id===$('asset').value));$('objects').onchange=()=>{selected=Number($('objects').value);refresh();};
for(const f of fields)$(f).onchange=()=>{const e=entries.find(v=>v.id===selected);if(!e)return;const value=$(f).valueAsNumber;if(Number.isFinite(value))e.t[f]=Math.max(Number($(f).min),Math.min(Number($(f).max),value));apply(e);refresh();};
$('duplicate').onclick=()=>{const e=entries.find(v=>v.id===selected);if(e)add(e.asset,{...e.t,x:Math.min(30,e.t.x+1)});};
$('remove').onclick=()=>{const i=entries.findIndex(e=>e.id===selected);if(i<0)return;scene.remove(entries[i].node);entries.splice(i,1);selected=entries.at(-1)?.id??null;refresh();};
$('clear').onclick=()=>{for(const e of entries)scene.remove(e.node);entries.length=0;selected=null;refresh();message('Scena wyczyszczona.');};$('reset').onclick=reset;
$('export').onclick=()=>{const content=JSON.stringify({version:1,objects:entries.map(e=>({assetId:e.asset.id,...e.t}))},null,2);const url=URL.createObjectURL(new Blob([content],{type:'application/json'}));const a=document.createElement('a');a.href=url;a.download='greenhill-composition.json';a.click();setTimeout(()=>URL.revokeObjectURL(url),2000);};
try{const r=await fetch('catalogue.json');if(!r.ok)throw Error('catalogue');assets=(await r.json()).filter(a=>!a.category.startsWith('Zwierzęta ')&&!a.animations?.length);message(assets.length+' modeli dostępnych do kompozycji.');refresh();}catch(e){message('Katalog niedostępny.');}
