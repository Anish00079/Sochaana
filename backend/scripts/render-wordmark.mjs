/** Wordmark adaptation of the supplied SochaaNaa! reference. Uses a local font
 * only while rendering; no system-font file is redistributed with the app. */
import { chromium } from 'playwright-core';
import { readFileSync, mkdirSync, copyFileSync } from 'node:fs';
const browser=await chromium.launch({executablePath:process.env.CHROME_PATH||'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
try {
 const page=await browser.newPage({viewport:{width:1440,height:340},deviceScaleFactor:1});
 const font=readFileSync('C:/Windows/Fonts/ARLRDBD.TTF').toString('base64');
 await page.setContent(`<style>@font-face{font-family:BrandRound;src:url(data:font/ttf;base64,${font})}html,body{margin:0;background:transparent}canvas{display:block}</style><canvas id="mark" width="1440" height="340"></canvas>`);
 await page.evaluate(async()=>{
  await document.fonts.load('230px BrandRound');
  const canvas=document.querySelector('canvas'),ctx=canvas.getContext('2d');
  ctx.font='230px BrandRound';ctx.textBaseline='alphabetic';
  const width=ctx.measureText('SochaaNaa!').width;
  canvas.width=Math.ceil(width+24);canvas.height=280;
  ctx.font='230px BrandRound';ctx.textBaseline='alphabetic';
  const x=12,y=224;
  let cursor=x;
  for(const [index,letter] of [...'SochaaNaa!'].entries()) {
   const colour=index<6?'#17373C':'#EB444E';ctx.fillStyle=colour;ctx.strokeStyle=colour;
   const advance=ctx.measureText(letter).width;
   if(letter==='a') {
    // Single-storey, round-ended a follows the supplied wordmark.
    ctx.lineWidth=27;ctx.lineCap='round';ctx.lineJoin='round';
    ctx.beginPath();ctx.ellipse(cursor+advance*.49,y-62,advance*.345,49,0,0,Math.PI*2);ctx.stroke();
    ctx.beginPath();ctx.moveTo(cursor+advance*.855,y-111);ctx.lineTo(cursor+advance*.855,y-13);ctx.stroke();
   } else {ctx.fillText(letter,cursor,y);}
   cursor+=advance;
  }
  const ox=x+ctx.measureText('S').width+ctx.measureText('o').width/2;
  ctx.fillStyle='#17373C';for(const dx of [-17,17]){ctx.beginPath();ctx.arc(ox+dx,y-78,4.1,0,Math.PI*2);ctx.fill();}
  ctx.strokeStyle='#17373C';ctx.lineWidth=6;ctx.lineCap='round';ctx.beginPath();ctx.moveTo(ox-18,y-61);ctx.quadraticCurveTo(ox,y-39,ox+18,y-61);ctx.stroke();
 });
 mkdirSync('dist',{recursive:true});
 await page.locator('canvas').screenshot({path:'mobile/assets/wordmark.png',omitBackground:true});
 copyFileSync('mobile/assets/wordmark.png','dist/sochaanaa-wordmark.png');
 console.log('Rendered SochaaNaa! wordmark from the supplied reference.');
} finally {await browser.close();}
