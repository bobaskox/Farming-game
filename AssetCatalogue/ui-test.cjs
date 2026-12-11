const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{const browser=await chromium.launch({channel:'chrome',headless:true});try{
const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true});const errors=[];page.on('pageerror',e=>errors.push(e.message));
await page.goto('http://127.0.0.1:8765/library/');await page.getByRole('link',{name:'Interfejs i czcionki',exact:true}).click();
const assets=await page.evaluate(async()=>await(await fetch('catalogue.json')).json());assert.equal(new Set(assets.map(a=>a.pack)).size,8);assert.ok(assets.some(a=>a.kind==='font'));
await page.locator('#list button').first().waitFor();await page.selectOption('#kind','image');await page.locator('#list button').first().click();await page.waitForFunction(()=>document.querySelector('#lightIcon').complete&&document.querySelector('#lightIcon').naturalWidth>0);await page.selectOption('#mode','button');assert.ok(await page.locator('#lightButton').isVisible());await page.selectOption('#review','accepted');
await page.selectOption('#kind','font');await page.locator('#list button').first().click();await page.waitForFunction(()=>document.getElementById('message').textContent.startsWith('Czcionka wczytana'));await page.locator('#sampleText').fill('ĄĆĘŁŃÓŚŹŻ 123 G');assert.equal(await page.locator('.fontSample').first().textContent(),'ĄĆĘŁŃÓŚŹŻ 123 G');await page.screenshot({path:'/tmp/farm-browser/cozy-ui-portrait.png',fullPage:true});
await page.goto('http://127.0.0.1:8765/library/');await page.locator('#records .record').first().waitFor();await page.selectOption('#kind','image');await page.selectOption('#statusFilter','accepted');assert.equal(await page.locator('#records .record').count(),1);assert.deepEqual(errors,[]);console.log('UI_CATALOGUE PASS',assets.length);
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exit(1)});
