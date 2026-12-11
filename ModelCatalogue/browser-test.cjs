const {chromium}=require('playwright');
(async()=>{
 const browser=await chromium.launch({channel:'chrome',headless:true,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 try{
  const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true});
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.goto('http://127.0.0.1:8765/models/',{waitUntil:'domcontentloaded'});
  await page.locator('#list .item').first().waitFor({timeout:60000});
  const models=await page.evaluate(async()=>await (await fetch('catalogue.json')).json());
  if(models.length<600||!['nature','town','food','quaternius-farm','quaternius-ultimate-animals'].every(id=>models.some(m=>m.pack===id)))throw Error('Incomplete catalogue: '+models.length);
  await page.selectOption('#pack','nature');await page.selectOption('#category','Drzewa');
  await page.waitForFunction(()=>document.querySelector('#viewer').loaded,null,{timeout:60000});
  const unused=models.find(m=>m.pack==='nature'&&m.category==='Drzewa'&&!m.used);
  await page.locator('#list .item').filter({hasText:unused.name}).first().click();
  await page.locator('#favorite').click();
  if(await page.locator('#favCount').innerText()!=='1')throw Error('Favorite not stored');
  await page.selectOption('#category','Krzewy');
  await page.locator('#list .item').first().waitFor();
  await page.waitForFunction(()=>document.querySelector('#viewer').loaded,null,{timeout:60000});
  await page.selectOption('#category','Kwiaty');
  await page.locator('#list .item').first().waitFor();
  await page.waitForFunction(()=>document.querySelector('#viewer').loaded,null,{timeout:60000});
  await page.locator('#rotate').click();
  if(await page.locator('#rotate').getAttribute('aria-pressed')!=='true')throw Error('Rotation toggle');
  await page.locator('#reset').click();
  await page.screenshot({path:'/tmp/farm-browser/cozy-model-catalogue-portrait.png',fullPage:true});
  await page.reload({waitUntil:'domcontentloaded'});
  await page.waitForFunction(()=>document.getElementById('favCount').textContent==='1');
  await page.check('#onlyFavorites');
  if(await page.locator('#list .item').count()!==1)throw Error('Favorite filter failed');
  if(errors.length)throw Error(errors.join('\n'));
  console.log('MODEL_CATALOGUE PASS',models.length);
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exit(1)});
