const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{const browser=await chromium.launch({channel:'chrome',headless:true,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});try{
 const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true,acceptDownloads:true});const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto('http://127.0.0.1:8765/library/');await page.locator('nav').getByRole('link',{name:'Materiały PBR',exact:true}).click();
 const assets=await page.evaluate(async()=>await(await fetch('catalogue.json')).json());assert.equal(assets.length,8);assert.equal(new Set(assets.map(a=>a.pack)).size,2);
 for(const a of assets){await page.locator('#list button').filter({hasText:a.name+' · '+a.packName}).first().click();await page.waitForFunction(id=>document.querySelector('#scene').dataset.material===id,a.id,{timeout:60000});assert.equal(await page.locator('#maps img').count(),3);}
 for(const shape of ['cube','floor','wall','sphere']){await page.selectOption('#shape',shape);assert.equal(await page.locator('#scene').getAttribute('data-shape'),shape);}
 await page.locator('#pbr').uncheck();assert.equal(await page.locator('#scene').getAttribute('data-pbr'),'false');await page.locator('#pbr').check();assert.equal(await page.locator('#scene').getAttribute('data-pbr'),'true');
 await page.selectOption('#light','warm');await page.selectOption('#review','accepted');
 const download=page.waitForEvent('download');await page.locator('#export').click();const dl=await download;const settings=JSON.parse(require('node:fs').readFileSync(await dl.path(),'utf8'));assert.equal(settings.assetId,assets.at(-1).id);assert.equal(settings.light,'warm');assert.equal(settings.pbr,true);
 await page.screenshot({path:'/tmp/farm-browser/cozy-materials-portrait.png',fullPage:true});
 await page.goto('http://127.0.0.1:8765/library/');await page.locator('#records .record').first().waitFor();await page.selectOption('#kind','material');await page.selectOption('#statusFilter','accepted');assert.equal(await page.locator('#records .record').count(),1);assert.deepEqual(errors,[]);console.log('MATERIAL_CATALOGUE PASS',assets.length);
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exit(1)});
