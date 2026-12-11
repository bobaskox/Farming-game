const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{const browser=await chromium.launch({channel:'chrome',headless:true});try{
 const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true,acceptDownloads:true});const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto('http://127.0.0.1:8765/library/');await page.locator('nav').getByRole('link',{name:'Efekty wizualne',exact:true}).click();
 await page.locator('#useSprite:enabled').waitFor({state:'attached',timeout:30000});
 const assets=await page.evaluate(async()=>await(await fetch('catalogue.json')).json());assert.equal(new Set(assets.map(a=>a.pack)).size,3);
 for(const preset of ['rain','snow','smoke','dust','sparks','fireflies','splash','leaves','hearts','light']){
  await page.selectOption('#preset',preset);await page.waitForFunction(()=>Number(document.querySelector('#preview').dataset.particles)>0);
 }
 await page.selectOption('#preset','snow');await page.locator('#useSprite').check();await page.selectOption('#background','night');await page.selectOption('#review','accepted');
 await page.locator('#pause').click();assert.equal(await page.locator('#pause').getAttribute('aria-pressed'),'true');
 const download=page.waitForEvent('download');await page.locator('#export').click();const dl=await download;const settings=JSON.parse(require('node:fs').readFileSync(await dl.path(),'utf8'));assert.equal(settings.preset,'snow');assert.equal(settings.background,'night');assert.ok(settings.assetId);
 await page.screenshot({path:'/tmp/farm-browser/cozy-vfx-portrait.png',fullPage:true});
 await page.goto('http://127.0.0.1:8765/library/');await page.locator('#records .record').first().waitFor();await page.selectOption('#kind','vfx');await page.selectOption('#statusFilter','accepted');assert.equal(await page.locator('#records .record').count(),1);
 assert.deepEqual(errors,[]);console.log('VFX_CATALOGUE PASS',assets.length);
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exit(1)});
