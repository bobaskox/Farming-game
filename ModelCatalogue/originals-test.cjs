const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{const browser=await chromium.launch({channel:'chrome',headless:true,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});try{
 const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true});const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto('http://127.0.0.1:8765/library/');await page.locator('#groups').getByRole('link',{name:/Greenhill Originals/}).click();
 await page.locator('#list .item').first().waitFor({timeout:60000});
 const models=await page.evaluate(async()=>await(await fetch('catalogue.json')).json());
 const originals=models.filter(m=>m.pack==='greenhill-originals'),cozy=models.filter(m=>m.pack==='grab3d-cozy-animals');assert.equal(originals.length,13);assert.ok(cozy.length>=30);
 assert.ok(originals.every(m=>m.firstParty&&m.used&&m.license==='Original — Greenhill Farm'));
 assert.ok(cozy.every(m=>m.license==='CC0'&&!m.used));
 for(const m of [originals.find(m=>m.id.endsWith(':ania.glb')),originals.find(m=>m.id.endsWith(':cow.glb')),originals.find(m=>m.id.endsWith(':ewe.glb')),cozy.find(m=>m.id.includes('pig'))]){
  assert.ok(m);await page.goto('http://127.0.0.1:8765/models/?id='+encodeURIComponent(m.id));
  await page.waitForFunction(({name,src})=>{const v=document.querySelector('#viewer');return document.getElementById('modelName').textContent===name&&v.loaded&&v.src===src;},{name:m.name,src:m.src},{timeout:60000});
  if(m.firstParty){assert.ok(await page.locator('#reviewStatus').isDisabled());assert.ok((await page.locator('#assetDetails').textContent()).includes('Original'));}
  if(m.id.endsWith(':ania.glb'))await page.screenshot({path:'/tmp/farm-browser/cozy-original-ania-portrait.png',fullPage:true});
 }
 assert.deepEqual(errors,[]);console.log('GREENHILL_ORIGINALS PASS',originals.length,cozy.length);
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exit(1)});
