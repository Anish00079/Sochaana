// Original vector illustrations, rendered locally for Flutter's image pipeline.
import { chromium } from 'playwright-core';
import { readFileSync, writeFileSync, mkdirSync, copyFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
const root = fileURLToPath(new URL('../../', import.meta.url));
const topics = JSON.parse(readFileSync(root + 'backend/content/world-reflections.json')).topics;
const shapes = [
  '<ellipse rx="150" ry="50" transform="rotate(-25)"/><ellipse rx="105" ry="32" transform="rotate(-25)"/><circle r="32" fill="var(--accent)"/><circle cx="-135" cy="-85" r="6"/><path d="M125 -110v25m-12 -12h25M-100 100v22m-11 -11h22"/>',
  '<ellipse rx="145" ry="50"/><ellipse rx="145" ry="50" transform="rotate(60)"/><ellipse rx="145" ry="50" transform="rotate(120)"/><circle r="16" fill="var(--accent)"/><circle cx="145" r="10" fill="var(--accent)"/>',
  '<circle r="112"/><ellipse rx="48" ry="112"/><path d="M-108 -35h216M-108 35h216M-112 0h224"/><path d="M-180 120l50 -70 45 70m180 0 45 -65 45 65"/>',
  '<path d="M-65 -125C95 -65 -95 65 65 125M65 -125C-95 -65 95 65 -65 125"/><path d="M-50 -108h100M-25 -70h50M-35 70h70M-50 108h100M-20 -25h40M-20 25h40"/><circle cx="-130" r="16"/><circle cx="130" r="16"/>',
  '<path d="M0 105V-100C-35 -135 -85 -95 -80 -55C-140 -50 -140 20 -95 38C-110 90 -55 125 0 105C55 125 110 90 95 38C140 20 140 -50 80 -55C85 -95 35 -135 0 -100"/><path d="M-80 -55l45 20 -15 40 50 25M80 -55L35 -35 50 5 0 30M-95 38l35 17m155 -17 -35 17"/>',
  '<path d="M0 90C-190 -25 -65 -150 0 -65C65 -150 190 -25 0 90Z" fill="var(--accent)"/><path d="M-175 0h45m260 0h45M0 -150v25M0 120v25"/>',
  '<path d="M-150 115V-20h75v135M-55 115V-105H35v220M60 115V-50h85v165M-175 115h350"/><path d="M-125 15h25m-25 35h25M-25 -70h30m-30 40h30m-30 40h30M85 -15h30m-30 40h30"/>',
  '<path d="M-120 -95h205v180H-90c-40 0 -45 40 -10 40H115V-65M-120 -95V100"/><path d="M-80 -55H45M-80 -20H55M-80 15H20M-80 50H65"/><circle cx="110" cy="65" r="55" fill="var(--bg)"/><path d="M110 30v38l25 12"/>',
  '<path d="M-145 -45L0 -125 145 -45ZM-140 105h280M-150 130h300M-110 -20v100M-40 -20v100M40 -20v100M110 -20v100"/><circle cy="-66" r="12" fill="var(--accent)"/>',
  '<ellipse cx="-90" cy="80" rx="48" ry="17"/><path d="M-138 80V20m96 60V20"/><ellipse cx="-90" cy="20" rx="48" ry="17"/><ellipse cx="30" cy="80" rx="48" ry="17"/><path d="M-18 80V-35m96 115V-35"/><ellipse cx="30" cy="-35" rx="48" ry="17"/><path d="M-130 -65L-45 -100 30 -85 135 -145m-35 0h35v35"/>',
  '<path d="M0 -125v240M-65 115H65M-120 -60H120M-105 -60l-50 95h100ZM105 -60l-50 95h100Z"/><circle cy="-65" r="14" fill="var(--accent)"/>',
  '<path d="M0 100C-90 90 -125 20 -100 -40C-50 -35 -20 0 0 50C20 0 50 -35 100 -40C125 20 90 90 0 100ZM0 55C-55 -5 -40 -75 0 -115C40 -75 55 -5 0 55Z"/><path d="M-145 110h290"/>',
  '<path d="M-45 -115h90M-30 -115v100l-75 110q-12 25 20 25H85q32 0 20 -25L30 -15v-100M-75 50H75"/><circle cx="-25" cy="80" r="9"/><circle cx="30" cy="95" r="6"/><circle cx="15" cy="-5" r="9"/>',
  '<rect x="-125" y="-90" width="250" height="160" rx="12"/><path d="M-65 115H65M0 70v45M-30 -45l-35 35 35 35M30 -45l35 35 -35 35M10 -50l-20 80"/>',
  '<rect x="-78" y="-78" width="156" height="156" rx="18"/><path d="M-40 -78v-45M0 -78v-45M40 -78v-45M-40 78v45M0 78v45M40 78v45M-78 -40h-45M-78 0h-45M-78 40h-45M78 -40h45M78 0h45M78 40h45"/><circle cx="-28" cy="-20" r="12"/><circle cx="28" cy="-20" r="12"/><path d="M-35 35h70"/>',
  '<path d="M-145 125V-25h60v150M-65 125V-90h65v215M20 125V-55h65v180M105 125V-10h40v135M-170 125h340"/><circle cx="110" cy="-90" r="30" fill="var(--accent)"/><path d="M-150 -75q100 -100 195 -50"/>',
  '<path d="M0 -135C-55 -100 -60 -30 -50 50H50C60 -30 55 -100 0 -135ZM-50 0l-45 60v50l50 -40M50 0l45 60v50 -40L45 70M-25 65v50M0 65v75M25 65v50"/><circle cy="-50" r="22" fill="var(--accent)"/>',
  '<path d="M-70 -120H70M-70 120H70M-55 -120C-55 -45 -15 -25 0 0C15 25 55 45 55 120M55 -120C55 -45 15 -25 0 0C-15 25 -55 45 -55 120M-40 -75h80M-40 90h80"/><path d="M-35 90L0 50 35 90" fill="var(--accent)"/>',
  '<path d="M-140 -90H40q20 0 20 20V35q0 20 -20 20H-60l-50 40V55h-30q-20 0 -20 -20V-70q0 -20 20 -20Z"/><path d="M85 -30h45q20 0 20 20v95q0 20 -20 20h-15v30l-45 -30H0q-20 0 -20 -20M-115 -40H15M-115 0H-25"/>',
  '<path d="M-20 -110C-165 -110 -155 120 -15 120C45 120 5 50 55 50C190 50 130 -110 -20 -110Z"/><circle cx="-70" cy="-45" r="16" fill="var(--accent)"/><circle cx="-90" cy="20" r="16"/><circle cx="-35" cy="65" r="16"/><circle cx="10" cy="-65" r="16"/><circle cx="70" cy="-25" r="16"/>',
  '<path d="M0 -65Q-70 -110 -140 -75V100Q-70 65 0 110Q70 65 140 100V-75Q70 -110 0 -65V110M-110 -35l75 10M-110 0l75 10M-110 35l75 10M110 -35l-75 10M110 0l-75 10M110 35l-75 10"/>',
  '<circle r="72" fill="var(--accent)"/><path d="M-28 -15h1m55 0h1M-30 25q30 35 60 0M0 -115v-25M0 115v25M-115 0h-25M115 0h25M-85 -85l-20 -20M85 -85l20 -20M-85 85l-20 20M85 85l20 20"/>',
  '<path d="M-100 100C-160 -55 -15 -130 120 -95C150 45 40 145 -100 100ZM-100 100L65 -50M-50 55l-15 -75M0 5l65 10"/><path d="M-130 120h270"/>',
  '<circle r="110"/><path d="M0 -110v220M0 0l-80 76M0 0l80 76"/><path d="M145 60q-30 -70 25 -100q40 60 -25 100" fill="var(--accent)"/>',
  '<path d="M-120 -100H120V100H-120ZM-120 -50H120M-120 0H120M-120 50H120M-70 -100V100M0 -100V100M70 -100V100"/><path d="M-70 -50L0 -100 70 -50 0 0ZM-70 50L0 0 70 50 0 100Z" fill="var(--accent)"/>',
];
const palettes = [['#132e3a','#a9d9df','#dfb875'],['#173e34','#b9ddd0','#e3bd76'],['#323554','#cbc9ef','#edbf94'],['#492f38','#e7c9ce','#e9bb7c'],['#223b50','#b9d6ec','#b6d6a3']];
mkdirSync(root+'backend/media/illustrations',{recursive:true});
const browser = await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const page = await browser.newPage({viewport:{width:800,height:450},deviceScaleFactor:1});
const photos=[];
try {
  for (const [i,topic] of topics.entries()) {
    const [bg,fg,accent]=palettes[i%palettes.length];
    const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="800" height="450" viewBox="0 0 800 450" style="--bg:${bg};--accent:${accent}"><rect width="800" height="450" fill="${bg}"/><circle cx="400" cy="225" r="182" fill="${fg}" opacity=".05"/><circle cx="400" cy="225" r="162" fill="none" stroke="${fg}" opacity=".12"/><g fill="${fg}" opacity=".25"><circle cx="95" cy="105" r="5"/><circle cx="700" cy="325" r="5"/><circle cx="675" cy="90" r="3"/><circle cx="130" cy="350" r="3"/></g><g transform="translate(400 225)" fill="none" stroke="${fg}" stroke-width="7" stroke-linecap="round" stroke-linejoin="round">${shapes[i]}</g></svg>`;
    const name=topic.id;
    writeFileSync(root+`backend/media/illustrations/${name}.svg`,svg);
    await page.setContent(`<style>body{margin:0}</style>${svg}`);
    await page.screenshot({path:root+`backend/media/photos/${name}.png`});
    copyFileSync(root+`backend/media/photos/${name}.png`,root+`mobile/assets/photos/${name}.png`);
    photos.push({id:name,title:topic.title,caption:`${topic.title}: original thematic illustration, not a scientific diagram`,author:'SochaaNaa!',license:'CC0 1.0',licenseUrl:'https://creativecommons.org/publicdomain/zero/1.0/',source:'Original artwork created for SochaaNaa!',path:topic.image,fit:'contain',changes:'Original vector artwork rendered as PNG. Decorative, not to scale.'});
  }
} finally {await browser.close();}
for(const folder of ['backend/content','mobile/assets']) writeFileSync(root+folder+'/world-knowledge-photos.json',JSON.stringify(photos,null,2)+'\n');
console.log('Rendered and bundled 25 original topic illustrations.');
