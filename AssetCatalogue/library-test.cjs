const {chromium}=require('playwright');
(async()=>{const browser=await chromium.launch({channel:'chrome',headless:true,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});try{
 const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true});const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto('http://127.0.0.1:8765/library/');
 const assets=await page.evaluate(async()=>await(await fetch('catalogue.json')).json());
 const unused=assets.find(a=>!a.used&&a.kind==='model');
 await page.evaluate(id=>{localStorage.removeItem('greenhill-asset-review-v1');localStorage.setItem('greenhill-model-favorites-v1',JSON.stringify([id]));},unused.id);
 await page.reload();await page.locator('#records .record').first().waitFor();
 if(assets.filter(a=>a.used).length!==4||assets.filter(a=>a.kind==='model').length!==696)throw Error('Incorrect catalogue or usage manifest');
 await page.selectOption('#statusFilter','favorite');if(await page.locator('#records .record').count()!==1)throw Error('Legacy favorite migration');
 await page.locator('#records select').first().selectOption('accepted');await page.selectOption('#statusFilter','accepted');
 if(await page.locator('#records .record').count()!==1)throw Error('Review status');
 await page.locator('#records a').first().click();await page.waitForFunction(()=>document.getElementById('reviewStatus')?.value==='accepted');await page.selectOption('#reviewStatus','rejected');
 await page.goto('http://127.0.0.1:8765/library/');await page.locator('#records .record').first().waitFor();await page.selectOption('#statusFilter','rejected');
 if(await page.locator('#records .record').count()!==1)throw Error('Cross-page review persistence');
 await page.selectOption('#statusFilter','used');if(await page.locator('#records .record').count()!==4||await page.locator('#records select').count()!==0)throw Error('Used status editable');
 await page.selectOption('#statusFilter','');const download=page.waitForEvent('download');await page.locator('#export').click();if((await download).suggestedFilename()!=='greenhill-oceny-zasobow.json')throw Error('Export');await page.locator('#importFile').setInputFiles({name:'reviews.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify({schema:1,reviews:{[unused.id]:'accepted'}}))});await page.selectOption('#statusFilter','accepted');await page.waitForFunction(()=>document.querySelectorAll('#records .record').length===1);await page.selectOption('#statusFilter','');await page.screenshot({path:'/tmp/farm-browser/cozy-library-portrait.png',fullPage:true});
 if(errors.length)throw Error(errors.join('\n'));console.log('ASSET_LIBRARY PASS',assets.length);
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exit(1)});
