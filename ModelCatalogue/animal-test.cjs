const {chromium}=require('playwright');
(async()=>{const browser=await chromium.launch({channel:'chrome',headless:true,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});try{
 const page=await browser.newPage({viewport:{width:420,height:800},hasTouch:true});const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto('http://127.0.0.1:8765/models/?category=Zwierzęta');await page.locator('#list .item').first().waitFor({timeout:60000});
 const models=await page.evaluate(async()=>await(await fetch('catalogue.json')).json());
 const animals=models.filter(m=>['quaternius-farm','quaternius-ultimate-animals'].includes(m.pack));
 if(animals.length!==19||animals.filter(a=>a.pack==='quaternius-farm').length!==7||animals.filter(a=>a.pack==='quaternius-ultimate-animals').length!==12)throw Error('Animals count');
 if(animals.some(m=>!m.animations?.length))throw Error('Missing clip list');
 for(const m of animals){
  await page.goto('http://127.0.0.1:8765/models/?id='+encodeURIComponent(m.id));
  await page.waitForFunction(({name,n})=>{const v=document.querySelector('#viewer');return document.getElementById('modelName').textContent===name&&v.loaded&&v.availableAnimations.length===n&&!document.getElementById('animationPanel').hidden;},{name:m.name,n:m.animations.length},{timeout:60000});
  if(m===animals[0]||m===animals.find(a=>a.pack==='quaternius-ultimate-animals')){
   const clip=await page.locator('#animation option').last().getAttribute('value');
   await page.selectOption('#animation',clip);
   await page.waitForFunction(c=>{const v=document.querySelector('#viewer');return v.animationName===c&&!v.paused&&v.currentTime>0;},clip,{timeout:10000});
   await page.locator('#animationPlay').click();if(!await page.locator('#viewer').evaluate(v=>v.paused))throw Error('Pause failed');
   await page.selectOption('#animationSpeed','0.5');if(await page.locator('#viewer').evaluate(v=>v.timeScale)!==0.5)throw Error('Speed failed');
   await page.locator('#animationReset').click();
   await page.screenshot({path:'/tmp/farm-browser/cozy-animal-'+m.pack+'-portrait.png',fullPage:true});
  }
 }
 if(errors.length)throw Error(errors.join('\n'));console.log('ANIMAL_CATALOGUE PASS',animals.length,animals.reduce((n,m)=>n+m.animations.length,0));
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exit(1)});
