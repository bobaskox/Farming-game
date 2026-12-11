const {chromium}=require('playwright');
(async()=>{
 const browser=await chromium.launch({channel:'chrome',headless:true,args:['--autoplay-policy=no-user-gesture-required']});
 try{
  const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true});
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.goto('http://127.0.0.1:8765/audio/',{waitUntil:'domcontentloaded'});
  await page.locator('#list .item').first().waitFor({timeout:30000});
  const items=await page.evaluate(async()=>await (await fetch('catalogue.json')).json());
  for(const [id,count] of [['jingles',85],['rpg',51],['interface',100],['quiet-village',null],['ambient-birds',1],['birds-wind',1],['footsteps',8]]){
   if(count===null?!items.some(s=>s.pack===id):items.filter(s=>s.pack===id).length!==count)throw Error('Missing audio '+id);
   await page.selectOption('#pack',id);
   await page.waitForFunction(()=>{const a=document.querySelector('#player');return a.readyState>=1&&Number.isFinite(a.duration)&&a.duration>0;},null,{timeout:30000});
  }
  await page.locator('#repeat').click();await page.locator('#play').click();
  await page.waitForFunction(()=>!document.querySelector('#player').paused);
  await page.locator('#play').click();
  await page.locator('#favorite').click();if(await page.locator('#favCount').innerText()!=='1')throw Error('Favorite');
  await page.reload({waitUntil:'domcontentloaded'});await page.waitForFunction(()=>document.getElementById('favCount').textContent==='1');
  await page.check('#onlyFavorites');if(await page.locator('#list .item').count()!==1)throw Error('Favorite filter');
  await page.uncheck('#onlyFavorites');
  const music=items.find(a=>a.pack==='quiet-village'),ambient=items.find(a=>a.pack==='ambient-birds');
  await page.selectOption('#musicLayer',music.id);await page.selectOption('#ambientLayer',ambient.id);
  await page.locator('#mixPlay').click();await page.waitForFunction(()=>!document.getElementById('musicPlayer').paused&&!document.getElementById('ambientPlayer').paused,null,{timeout:30000});
  await page.locator('#mixStop').click();await page.waitForFunction(()=>document.getElementById('musicPlayer').paused&&document.getElementById('ambientPlayer').paused);
  const download=page.waitForEvent('download');await page.locator('#mixExport').click();const dl=await download;const settings=JSON.parse(require('node:fs').readFileSync(await dl.path(),'utf8'));if(settings.layers[0].assetId!==music.id||settings.layers[1].assetId!==ambient.id)throw Error('Mixer export');
  await page.screenshot({path:'/tmp/farm-browser/cozy-audio-catalogue-portrait.png',fullPage:true});
  if(errors.length)throw Error(errors.join('\n'));console.log('AUDIO_CATALOGUE PASS',items.length);
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exit(1)});
