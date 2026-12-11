const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{const browser=await chromium.launch({channel:'chrome',headless:true,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});try{
const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true,acceptDownloads:true});const errors=[];page.on('pageerror',e=>errors.push(e.message));
await page.goto('http://127.0.0.1:8765/library/');await page.getByRole('link',{name:'Kompozycje',exact:true}).click();
await page.locator('#asset option').first().waitFor({state:'attached',timeout:60000});
await page.locator('#add').click();await page.waitForFunction(()=>document.querySelector('#scene').dataset.count==='1',null,{timeout:60000});
await page.locator('#x').fill('2.5');await page.locator('#x').press('Tab');await page.locator('#rotation').fill('90');await page.locator('#rotation').press('Tab');await page.locator('#scale').fill('1.5');await page.locator('#scale').press('Tab');
await page.locator('#duplicate').click();await page.waitForFunction(()=>document.querySelector('#scene').dataset.count==='2',null,{timeout:60000});
const downloadPromise=page.waitForEvent('download');await page.locator('#export').click();const dl=await downloadPromise;const data=JSON.parse(require('node:fs').readFileSync(await dl.path(),'utf8'));assert.equal(data.objects.length,2);assert.equal(data.objects[0].x,2.5);assert.equal(data.objects[1].x,3.5);assert.equal(data.objects[1].rotation,90);assert.equal(data.objects[1].scale,1.5);
await page.screenshot({path:'/tmp/farm-browser/cozy-composition-portrait.png',fullPage:true});
await page.locator('#remove').click();assert.equal(await page.locator('#scene').getAttribute('data-count'),'1');await page.locator('#clear').click();assert.equal(await page.locator('#scene').getAttribute('data-count'),'0');assert.deepEqual(errors,[]);console.log('COMPOSITION_STUDIO PASS');
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exit(1)});
