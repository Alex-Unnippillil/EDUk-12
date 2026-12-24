// Smoke-test the public deployment with the same browser inputs a child uses.
// Run with Playwright Core and Chrome installed. No credentials or stored profiles.
const assert = require('node:assert/strict');
const { chromium } = require('playwright-core');
const url = new URL(process.argv[2] || 'https://alex-unnippillil.github.io/EDUk-12/');
const width = 576;
const height = 324;

async function run() {
  const browser = await chromium.launch({
    ...(process.env.CHROME_BIN ? {executablePath: process.env.CHROME_BIN} : {channel:'chrome'}),
    args:['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--disable-dev-shm-usage']
  });
  try {
    const page = await browser.newPage({viewport:{ width, height }, hasTouch:true, isMobile:true});
    const errors = [];
    const requests = new Set();
    page.on('response', resp => {
      if (resp.status() >= 400) errors.push(resp.status()+' '+resp.url());
      if (resp.ok()) requests.add(new URL(resp.url()).pathname.split('/').pop());
    });
    page.on('pageerror', e => errors.push(e.message));
    page.on('console', msg => {
      if (msg.type() === 'error' || msg.text().includes('SCRIPT ERROR')) errors.push(msg.text());
    });
    const tap = (x,y) => page.touchscreen.tap(Math.round(x*width/1280), Math.round(y*height/720));
    async function at(location, stars, outfit) {
      const prefix = location+'. '+stars+' of 35 stars. Outfit '+outfit+'.';
      await page.waitForFunction(prefix => document.querySelector('canvas')?.getAttribute('aria-label')?.startsWith(prefix),prefix,{timeout:75000});
      console.log('Verified '+prefix);
    }
    try {
      url.searchParams.set('build',process.env.GITHUB_SHA || Date.now());
      await page.goto(url.href,{waitUntil:'domcontentloaded',timeout:90000});
      await at('Island map',0,'Pip');
      await page.waitForFunction(()=>!document.getElementById('status'));
      await page.waitForTimeout(1000);
      const shot = await page.screenshot({timeout:60000});
      assert(shot.length>15000, 'Expected the island scene to be rendered');
      await tap(250,587);
      await at('Dress up Pip',0,'Pip');
      await tap(690,401);
      await tap(790,534);
      await tap(925,630);
      await at('Island map',0,'Captain');
      await tap(640,587);
      await at('Welcome',0,'Captain');
      await tap(1112,633);
      await at('Village',0,'Captain');
      await tap(104,75);
      await at('Island map',0,'Captain');
      await tap(936,306);
      await at('Letter Grove',0,'Captain');
      await tap(747,571);
      await at('Letter Grove',1,'Captain');
      await tap(640,65);
      await at('Island map',1,'Captain');
      await tap(1135,338);
      await at('Sound Safari',1,'Captain');
      await tap(886,301);
      await tap(532,571);
      await at('Sound Safari',2,'Captain');
      await tap(640,65);
      await at('Island map',2,'Captain');
      // Give the browser's asynchronous IndexedDB flush a chance to run.
      await page.waitForTimeout(3500);
      await page.reload({waitUntil:'domcontentloaded',timeout:90000});
      await at('Island map',2,'Captain');
      for (const asset of ['index.wasm','index.pck','index.js']) assert(requests.has(asset),asset);
      console.log('Loaded files', [...requests].join(', '));
      assert.deepEqual(errors,[]);
    } catch (error) {
      console.error('Current page', await page.title(), await page.locator('canvas').getAttribute('aria-label',{timeout:3000}).catch(()=>null));
      console.error('Browser errors',errors.slice(0,10));
      throw error;
    }
  } finally {
    await browser.close();
  }
}
run().catch(e=>{ console.error(e); process.exitCode=1; });
