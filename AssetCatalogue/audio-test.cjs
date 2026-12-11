const {chromium}=require('playwright');
(async()=>{
 const browser=await chromium.launch({channel:'chrome',headless:true,args:['--autoplay-policy=no-user-gesture-required']});
 try{
  const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true});
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.goto('http://127.0.0.1:8765/audio/',{waitUntil:'domcontentloaded'});
  await page.locator('#list .item').first().waitFor({timeout:30000});
  const items=await page.evaluate(async()=>await (await fetch('catalogue.json')).json());
  for(const [id,count] of [['jingles',85],['rpg',51],['interface',null]]){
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
  await page.screenshot({path:'/tmp/farm-browser/cozy-audio-catalogue-portrait.png',fullPage:true});
  if(errors.length)throw Error(errors.join('\n'));console.log('AUDIO_CATALOGUE PASS',items.length);
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exit(1)});
