// Connect IQ Store upload helper. Author: Ivo Barbosa
//
// Opens Chrome (own profile, so the Garmin login is kept between runs), fills the upload form of each
// watch face from its Store\ folder and ASKS IN THE CONSOLE before every Submit / publish.
//
//   node upload-store.js --faces Serra[,Farol] [--version 1.1.0] [--update] [--beta] [--dry-run]
//   --yes       answer "s" to the Submit questions (only when you have already decided to submit)
//
//   (default)   new app: Store\<Name>.iq, texts from Store\store_description.txt, images from Store\
//   --update    new version of an app that is already in the store (storeAppId in faces.json)
//   --resubmit  edit the details of an app in the store (descriptions, What's New, contact email) and submit
//               them again, e.g. after a rejection; the .iq and the images are not changed
//   --cover     with --resubmit: also replace the cover image (Store\icon_500.png) and the screen image (Store\screenshot.png;
//               Store\screenshot_2.png to screenshot_5.png are sent too when they exist). English versions come first:
//               icon_en_500.png, screenshot_en.png, screenshot_1_en.png to screenshot_5_en.png
//   --hero      with --resubmit: also replace the hero image (Store\hero_1440x720.png in the English tab and,
//               when it exists, Store\hero_pt_1440x720.png in the Portuguese tab)
//   --hero-pt   only the Portuguese hero image (Store\hero_pt_1440x720.png): texts, the other images and the .iq stay as they are
//   --version   version to send; default = first line of RELEASE NOTES in store_description.txt
//   --beta      mark as beta app (new apps only)
//   --dry-run   fill everything, never submit
//
// The password is never handled here: when Garmin asks for a login, log in yourself in the Chrome window.

const fs = require('fs');
const path = require('path');
const readline = require('readline/promises');
const { chromium } = require('playwright-core');

const BASE = 'https://apps-developer.garmin.com';
const ROOT = path.resolve(__dirname, '..', '..');
const FACES_DIR = path.join(ROOT, '01-WatchFaces');
const FIELDS_DIR = path.join(ROOT, '04-DataFields');
const CONFIG_FILE = path.join(__dirname, 'faces.json');
const PROFILE_DIR = path.join(__dirname, '.chrome-profile');

// ---------- arguments ----------
function parseArgs(argv) {
  const a = { faces: [], update: false, resubmit: false, cover: false, hero: false, heroPt: false, status: false, beta: false, dryRun: false, yes: false, version: null };
  for (let i = 0; i < argv.length; i++) {
    const k = argv[i].toLowerCase();
    if (k === '--faces' || k === '-faces') a.faces = (argv[++i] || '').split(',').map(s => s.trim()).filter(Boolean);
    else if (k === '--version' || k === '-version') a.version = argv[++i];
    else if (k === '--update' || k === '-update') a.update = true;
    else if (k === '--resubmit' || k === '-resubmit') a.resubmit = true;
    else if (k === '--cover' || k === '-cover') a.cover = true;
    else if (k === '--hero' || k === '-hero') a.hero = true;
    else if (k === '--hero-pt' || k === '-heropt') { a.heroPt = true; a.resubmit = true; }
    else if (k === '--status' || k === '-status') a.status = true;
    else if (k === '--beta' || k === '-beta') a.beta = true;
    else if (k === '--dry-run' || k === '-dryrun') a.dryRun = true;
    else if (k === '--yes' || k === '-yes') a.yes = true;   // answer "s" to every question (the user already confirmed)
    else throw new Error(`Argumento desconhecido: ${argv[i]}`);
  }
  if (!a.faces.length) throw new Error('Indica os mostradores: --faces Serra,Farol');
  return a;
}

// ---------- local data ----------
// watch faces and data fields (04-DataFields) have the same Store folder
function faceDir(name) {
  for (const base of [FACES_DIR, FIELDS_DIR]) {
    const d = fs.existsSync(base) && fs.readdirSync(base).find(n => n.replace(/^\d+-/, '') === name);
    if (d) return path.join(base, d);
  }
  throw new Error(`Não encontrei a pasta "${name}" em ${FACES_DIR} nem em ${FIELDS_DIR}`);
}

const HEADERS = ['APP NAME', 'CATEGORY', 'DESCRIPTION (PT)', 'DESCRIPTION (EN)', 'RELEASE NOTES', 'RELEASE NOTES (PT)'];
function parseStoreText(file) {
  const lines = fs.readFileSync(file, 'utf8').replace(/^﻿/, '').split(/\r?\n/);
  const sec = {}; let cur = null;
  for (const l of lines) {
    if (HEADERS.includes(l.trim())) { cur = l.trim(); sec[cur] = []; continue; }
    if (cur) sec[cur].push(l);
  }
  const get = h => (sec[h] || []).join('\n').trim();
  return { name: get('APP NAME'), pt: get('DESCRIPTION (PT)'), en: get('DESCRIPTION (EN)'),
           notesEn: get('RELEASE NOTES'), notesPt: get('RELEASE NOTES (PT)') };
}

function noteFor(notes, version) {
  return notes.split('\n').map(s => s.trim()).find(s => s.startsWith(version + ' ')) || '';
}

// Portuguese texts must have their accents: these words are always a mistake without them (links are ignored).
// "e um mostrador" / "e um campo" in the first line is "é" without the accent.
const NO_ACCENT = /(?<![\p{L}])(?:codigo|informacao|informacoes|relogio|relogios|ecra|ecras|versao|versoes|nao|numero|numeros|frequencia|cardiaca|grafico|graficos|icone|icones|proximo|proxima|ultima|ultimas|ultimo|ultimos|ate|so|ha|portugues|ingles|posicao|posicoes|definicao|definicoes|personalizavel|personalizacao|legivel|legiveis|distancia|distancias|telemovel|rotulo|rotulos|rodape|notificacoes|elevacao|inclinacao|vibracao|vibracoes|agua|tres|nivel|historico|localizacao|permissao|omissao|por do sol|e um mostrador|e um campo)(?![\p{L}])/giu;
function missingAccents(text) {
  return [...new Set((text.replace(/https?:\/\/\S+/g, '').match(NO_ACCENT) || []).map(w => w.toLowerCase()))];
}

function manifestId(dir) {
  const m = fs.readFileSync(path.join(dir, 'Project', 'manifest.xml'), 'utf8').match(/<iq:application[^>]*\sid="([0-9a-f]+)"/i);
  return m ? m[1] : null;
}

// the store shows one icon and one set of screen images in every language: the English ones (*_en*) when they exist
const firstOf = (store, ...names) => { const p = names.map(n => path.join(store, n)); return p.find(x => fs.existsSync(x)) || p[p.length - 1]; };

function loadFace(name, args, config) {
  const dir = faceDir(name);
  const store = path.join(dir, 'Store');
  const t = parseStoreText(path.join(store, 'store_description.txt'));
  const version = args.version || (t.notesEn.match(/^(\d+\.\d+\.\d+)/) || [])[1];
  if (!version) throw new Error(`${name}: sem versão (usa --version ou RELEASE NOTES)`);
  const whatsNewEn = noteFor(t.notesEn, version);
  const whatsNewPt = noteFor(t.notesPt, version) || whatsNewEn;
  if (!whatsNewEn && !args.dryRun && !args.status) throw new Error(`${name}: a versão ${version} não tem linha em RELEASE NOTES`);
  const cfg = (config.faces || {})[name] || {};
  const files = { iq: path.join(store, `${name}.iq`), hero: path.join(store, 'hero_1440x720.png'),
                  cover: firstOf(store, 'icon_en_500.png', 'icon_500.png'), screen: firstOf(store, 'screenshot_1_en.png', 'screenshot_1.png', 'screenshot_en.png', 'screenshot.png') };
  if (args.resubmit && args.cover && !fs.existsSync(files.cover)) throw new Error(`${name}: falta ${files.cover}`);
  if (args.resubmit && args.hero && !fs.existsSync(files.hero)) throw new Error(`${name}: falta ${files.hero}`);
  if (!args.resubmit && !args.status) for (const [k, f] of Object.entries(files)) if (!fs.existsSync(f)) throw new Error(`${name}: falta ${k} (${f})`);
  if (!t.en || !t.pt) throw new Error(`${name}: falta DESCRIPTION (EN) ou (PT) em store_description.txt`);
  const bad = args.status ? [] : missingAccents(t.pt + '\n' + whatsNewPt);
  if (bad.length) throw new Error(`${name}: texto em português sem acentos em store_description.txt: ${bad.join(', ')}`);
  if (t.en.length > 4000 || t.pt.length > 4000) throw new Error(`${name}: descrição com mais de 4000 caracteres`);
  if (!args.update && !args.resubmit && !args.status && !cfg.category) throw new Error(`${name}: falta "category" em faces.json`);
  if ((args.update || args.resubmit || args.status) && !cfg.storeAppId) throw new Error(`${name}: falta "storeAppId" em faces.json`);
  if (!args.update && !args.resubmit && !args.status && cfg.storeAppId && !args.dryRun)
    throw new Error(`${name}: já está na loja (${cfg.storeAppId}); para uma versão nova usa --update`);
  return { name, dir, version, whatsNewEn, whatsNewPt, title: t.name || name, en: t.en, pt: t.pt,
           category: cfg.category, storeAppId: cfg.storeAppId, appId: manifestId(dir), files };
}

// ---------- browser helpers ----------
const CDP_PORT = 9333;
function chromePath() {
  const c = [process.env.CHROME_PATH,
    path.join(process.env['ProgramFiles'] || 'C:\\Program Files', 'Google\\Chrome\\Application\\chrome.exe'),
    path.join(process.env['ProgramFiles(x86)'] || 'C:\\Program Files (x86)', 'Google\\Chrome\\Application\\chrome.exe'),
    path.join(process.env.LOCALAPPDATA || '', 'Google\\Chrome\\Application\\chrome.exe')].filter(Boolean);
  const p = c.find(f => fs.existsSync(f));
  if (!p) throw new Error('Não encontrei o Google Chrome (podes indicar o caminho em CHROME_PATH)');
  return p;
}

async function startChrome() {
  const { spawn } = require('child_process');
  const chrome = spawn(chromePath(), [`--remote-debugging-port=${CDP_PORT}`, '--remote-debugging-address=127.0.0.1',
    `--user-data-dir=${PROFILE_DIR}`, '--no-first-run', '--no-default-browser-check', '--start-maximized', 'about:blank'],
    { detached: false, stdio: 'ignore' });
  for (let i = 0; i < 60; i++) {
    try {
      const r = await fetch(`http://127.0.0.1:${CDP_PORT}/json/version`);
      if (r.ok) return { browser: await chromium.connectOverCDP(`http://127.0.0.1:${CDP_PORT}`), chrome };
    } catch { /* not ready yet */ }
    await new Promise(r => setTimeout(r, 500));
  }
  chrome.kill();
  throw new Error('O Chrome não arrancou (a porta 9333 está ocupada ou o perfil já está aberto?)');
}
let rl;
let AUTO_YES = false;   // set by --yes
async function ask(q) {
  if (AUTO_YES) { console.log(q + 's (--yes)'); return 's'; }
  try { return (await rl.question(q)).trim().toLowerCase(); } catch { return ''; }   // stdin closed (no console)
}

async function ensureLoggedIn(page) {
  await page.goto(`${BASE}/developer/dashboard`);
  const ok = page.getByRole('heading', { name: 'Developer Dashboard' });
  if (await ok.waitFor({ timeout: 20000 }).then(() => true, () => false)) { console.log('Sessão da Garmin ativa.'); return; }
  console.log('\n>> Faz login na janela do Chrome (a palavra-passe é escrita por ti, não pelo script).');
  console.log('   Fico à espera até aparecer o Developer Dashboard...');
  // after the login Garmin may add a locale to the address (/en-US/developer/dashboard), so wait for the page itself
  await ok.waitFor({ timeout: 15 * 60000 });
}

async function waitVerified(page, expectedId) {
  const main = page.locator('main');
  const t0 = Date.now();
  while (Date.now() - t0 < 5 * 60000) {
    const txt = await main.innerText().catch(() => '');
    if (/Status:\s*Verified/i.test(txt)) {
      const id = (txt.match(/Manifest AppID:\s*([0-9a-f]+)/i) || [])[1];
      if (expectedId && id && id.toLowerCase() !== expectedId.toLowerCase())
        throw new Error(`O .iq tem o AppID ${id}, mas o manifest.xml diz ${expectedId}`);
      return txt;
    }
    if (/(error|invalid|failed|not valid)/i.test(txt) && !/Loading/i.test(txt)) {
      const alert = await page.locator('[role=alert], .alert, .error').allInnerTexts().catch(() => []);
      if (alert.join('').trim()) throw new Error('A Garmin recusou o ficheiro: ' + alert.join(' | '));
    }
    await page.waitForTimeout(1500);
  }
  throw new Error('A verificação do .iq demorou mais de 5 minutos');
}

// Garmin shows field errors in red under the field (e.g. "The manifest app ID is already in use by another app.")
async function fieldErrors(page) {
  return page.evaluate(() => {
    const out = [];
    for (const el of document.querySelectorAll('main *')) {
      if (el.children.length) continue;
      const t = (el.textContent || '').trim();
      if (!t || t.length > 200) continue;
      const c = getComputedStyle(el).color.match(/\d+/g) || [];
      if (+c[0] > 150 && +c[1] < 80 && +c[2] < 80 && el.offsetParent) out.push(t);
    }
    return [...new Set(out)];
  });
}

async function afterFile(page, what) {
  await page.waitForTimeout(2500);
  const errs = await fieldErrors(page);
  if (errs.length) throw new Error(`A Garmin recusou ${what}: ${errs.join(' | ')}`);
}

async function previews(page) {
  return page.$$eval('main img[alt=preview]', imgs => imgs.map(i => `${i.naturalWidth}x${i.naturalHeight}`));
}

async function waitPreviews(page, wanted) {
  for (let i = 0; i < 40; i++) {
    const p = await previews(page);
    if (wanted.every(w => p.includes(w))) return p;
    await page.waitForTimeout(500);
  }
  return previews(page);
}

// ---------- new app ----------
async function uploadNew(page, f, args) {
  await page.goto(`${BASE}/developer/upload`);
  await page.locator('#fileInput').waitFor({ state: 'attached' });
  console.log(`\n${f.name}: a carregar ${path.basename(f.files.iq)} (versão ${f.version})...`);
  await page.setInputFiles('#fileInput', f.files.iq);
  await page.getByLabel(/App Version/).fill(f.version);
  if (args.beta) await page.getByLabel('This app is for testing purposes only.').check();
  await afterFile(page, 'o ficheiro .iq');
  await page.getByRole('button', { name: 'Continue', exact: true }).click();
  console.log('  a Garmin está a verificar o ficheiro...');
  await waitVerified(page, f.appId);
  await page.locator('#app-title-en').waitFor();
  console.log('  verificado; a preencher textos, opções e imagens...');

  // English
  await page.fill('#app-title-en', f.title);
  await page.fill('#app-desc-en', f.en);
  await page.fill('#app-whats-new-en', f.whatsNewEn);
  // store settings
  const cats = await page.locator('#app-cat option').allTextContents();
  if (!cats.map(c => c.trim()).includes(f.category)) throw new Error(`${f.name}: a categoria "${f.category}" não existe; opções: ${cats.map(c => c.trim()).filter(Boolean).join(' | ')}`);
  await page.selectOption('#app-cat', { label: f.category });
  for (const id of ['privacy-no', 'antplusprofiles-no', 'regionallimits-no', 'iconsForDevice-no',
                    'review-notification-yes', 'migration-yes', 'merchantPaymentModel-no']) await page.check('#' + id);
  const cfg = JSON.parse(fs.readFileSync(CONFIG_FILE, 'utf8'));
  await page.fill('#email', contactEmail());
  await page.fill('#sourceCode', cfg.sourceCodeUrl);
  // Portuguese (Portugal)
  await page.selectOption('#lang-select', 'pt_PT');
  await page.locator('#lang-select').locator('xpath=following::button[1]').click();
  await page.locator('#app-title-pt_PT').waitFor();
  await page.fill('#app-title-pt_PT', f.title);
  await page.fill('#app-desc-pt_PT', f.pt);
  await page.fill('#app-whats-new-pt_PT', f.whatsNewPt);
  // back to English: the hero image goes in the English tab
  await page.getByRole('button', { name: 'English', exact: true }).click();
  await page.locator('#app-title-en').waitFor();
  // images: with the English tab open the image inputs are hero, cover, screen images
  const imgInputs = page.locator('main input[type=file]:not(#fileInput)');
  await imgInputs.nth(0).setInputFiles(f.files.hero);
  await imgInputs.nth(1).setInputFiles(f.files.cover);
  await imgInputs.nth(2).setInputFiles(f.files.screen);
  const p = await waitPreviews(page, ['1440x720', '500x500', '520x520']);

  // check what the form holds now
  const s = await page.evaluate(() => {
    const v = id => document.getElementById(id)?.value || '';
    return { title: v('app-title-en'), en: v('app-desc-en').length, wn: v('app-whats-new-en'),
             cat: document.getElementById('app-cat')?.selectedOptions[0]?.text,
             radios: [...document.querySelectorAll('main input[type=radio]:checked')].map(r => r.id),
             langs: [...document.querySelectorAll('main button')].map(b => b.textContent.trim()).filter(t => /^(English|Português \(Portugal\))$/.test(t)) };
  });
  const problems = [];
  if (s.title !== f.title) problems.push('título EN');
  if (s.en !== f.en.length) problems.push(`descrição EN (${s.en} vs ${f.en.length})`);
  if (s.cat !== f.category) problems.push('categoria');
  if (!s.langs.includes('Português (Portugal)')) problems.push('idioma PT');
  for (const w of ['1440x720', '500x500', '520x520']) if (!p.includes(w)) problems.push('imagem ' + w);
  console.log(`\n${f.name} ${f.version}${args.beta ? ' (BETA)' : ''}: formulário preenchido`);
  console.log(`  título "${s.title}", categoria ${s.cat}, idiomas ${s.langs.join(' + ')}, imagens ${p.join(' ')}`);
  console.log(`  novidades: "${s.wn}" / "${f.whatsNewPt}"`);
  console.log(`  opções: ${s.radios.join(', ')}`);
  if (problems.length) { console.log('  !! A REVER: ' + problems.join(', ')); }
  if (args.dryRun) { console.log('  --dry-run: não submeto.'); return null; }
  if (await ask(`Submeter ${f.name} ${f.version} na loja? (s/N) `) !== 's') { console.log('  Não submetido.'); return null; }
  await page.getByRole('button', { name: 'Submit', exact: true }).click();
  await page.waitForURL(/\/apps\/[0-9a-f-]{36}/, { timeout: 5 * 60000 });
  const storeId = page.url().match(/\/apps\/([0-9a-f-]{36})/)[1];
  console.log(`  Submetido: ${BASE}/apps/${storeId}`);
  return storeId;
}

// ---------- edit the details of an app in the store and submit them again (e.g. after a rejection) ----------
// Updates the EN/PT descriptions, What's New and the contact email; the .iq and the images stay as they are.
// ---------- --status: state of each app in the store (changes nothing) ----------
async function showStatus(page, f) {
  await page.goto(`${BASE}/apps/${f.storeAppId}`);
  await page.getByRole('button', { name: 'Edit Details' }).waitFor().catch(() => {});
  await page.waitForTimeout(2000);
  const t = await page.locator('body').innerText();
  const banner = (t.match(/App (rejected|pending|approved)[^\n]*/i) || [''])[0];
  const ver = (t.match(/\nVersion\s*\n\s*([^\n]+)/) || [, '?'])[1].trim();
  const rel = (t.match(/Latest Release\s*\n\s*([^\n]+)/) || [, '?'])[1].trim();
  const pend = /pending scan|being scanned|pending review/i.test(t) ? ' (versão em análise)' : '';
  console.log(`${f.name}: ${banner || 'sem aviso'}; versão ${ver}; publicada ${rel}${pend}`);
  return null;
}

// replaces the first image under a heading of the Edit Details form and waits for its preview
async function replaceImage(page, heading, file, size, what, height = size) {
  const sel = `//*[self::h2 or self::h3 or self::h4][contains(normalize-space(),"${heading}")]`;
  const prev = page.locator(`xpath=${sel}/following::img[@alt="preview"][1]`);
  const before = await prev.getAttribute("src");
  await page.locator(`xpath=${sel}/following::input[@type="file"][1]`).setInputFiles(file);
  await afterFile(page, what);
  const t0 = Date.now();
  let info = null;
  while (Date.now() - t0 < 30000) {
    info = await prev.evaluate(e => ({ src: e.src, w: e.naturalWidth, h: e.naturalHeight })).catch(() => null);
    if (info && info.src !== before && info.w > 0) break;
    await page.waitForTimeout(500);
  }
  if (!info || info.src === before || info.w !== size || info.h !== height)
    throw new Error(`${what} não foi trocada (pré-visualização: ${info ? info.w + "x" + info.h : "?"})`);
  console.log(`  ${what}: ${path.basename(file)} carregada (${info.w}x${info.h})`);
}

// optional Store\screenshot_2.png to screenshot_5.png: each changes the image already in that place or is added at the end
// (the store takes 5 screen images at most; the "Add Images" slot goes away with the fifth)
async function extraScreens(page, f) {
  const slots = page.locator('[data-tid="upload-screen-img"]');
  let last = 1;
  for (let i = 2; i <= 5; i++) {
    const file = firstOf(path.dirname(f.files.screen), `screenshot_${i}_en.png`, `screenshot_${i}.png`);
    if (!fs.existsSync(file)) break;
    const n = await slots.count(), slot = slots.nth(i - 1);
    if (n < i) throw new Error(`a loja não tem lugar para ${path.basename(file)}`);
    const prev = slot.locator('img[alt="preview"]');
    const before = await prev.getAttribute('src');
    await slot.locator('input[type="file"]').setInputFiles(file);
    const t0 = Date.now();
    let ok = false;
    while (!ok && Date.now() - t0 < 30000) {
      await page.waitForTimeout(500);
      const info = await prev.evaluate(e => ({ src: e.getAttribute('src'), w: e.naturalWidth, h: e.naturalHeight })).catch(() => null);
      ok = !!info && info.src !== before && info.w === 520 && info.h === 520;
    }
    if (!ok) throw new Error(`${path.basename(file)} não foi carregada`);
    console.log(`  imagem do ecrã ${i}: ${path.basename(file)} carregada`);
    last = i;
  }
  // images left over in the store from an earlier version
  const del = page.locator('[data-tid="upload-screen-img"] button[id^="deleted"]');
  for (let n = await del.count(); n > last; n--) {
    await del.nth(n - 1).click();
    await page.waitForTimeout(1500);
    if (await del.count() !== n - 1) throw new Error(`a imagem do ecrã ${n} não foi retirada`);
    console.log(`  imagem do ecrã ${n}: retirada da loja`);
  }
}

// --hero-pt: change the Portuguese hero image and nothing else
async function heroPtOnly(page, f, args, ptTab, enTab) {
  const file = path.join(path.dirname(f.files.hero), 'hero_pt_1440x720.png');
  if (!fs.existsSync(file)) throw new Error(`${f.name}: falta ${file}`);
  const fields = () => page.evaluate(() => Object.fromEntries([...document.querySelectorAll('main input:not([type=file]), main textarea, main select')]
    .filter(e => e.id).map(e => [e.id, e.type === 'radio' || e.type === 'checkbox' ? e.checked : e.value])));
  const images = () => page.evaluate(() => [...document.querySelectorAll('img[alt="preview"]')].map(e => e.getAttribute('src')));
  await page.waitForTimeout(2500);
  const before = await fields(), imgs = await images();
  if (!before.email || !before['app-desc-en']) throw new Error('o formulário não trouxe os textos que já estão na loja');
  await ptTab.click();
  await page.locator('#app-desc-pt_PT').waitFor();
  await page.waitForTimeout(1500);
  if (!await page.inputValue('#app-desc-pt_PT')) throw new Error('o formulário não trouxe a descrição em português');
  await replaceImage(page, 'Title and Description', file, 1440, 'a imagem hero em português', 720);
  await enTab.click();
  await page.locator('#app-desc-en').waitFor();
  await page.waitForTimeout(1500);
  if (JSON.stringify(await fields()) !== JSON.stringify(before)) throw new Error('outros campos mudaram; não submeto');
  if (JSON.stringify(await images()) !== JSON.stringify(imgs)) throw new Error('outras imagens mudaram; não submeto');
  console.log('  textos e restantes imagens sem alterações');
  if (args.dryRun) { console.log('  --dry-run: não submeto.'); return null; }
  if (await ask(`Submeter o hero em português de ${f.name}? (s/N) `) !== 's') { console.log('  Não submetido.'); return null; }
  await page.locator('main button').filter({ hasText: /^Submit$/ }).last().click();
  await page.waitForURL(/\/apps\/[0-9a-f-]{36}$/, { timeout: 2 * 60000 }).catch(() => {});
  const errs = await fieldErrors(page);
  if (errs.length) throw new Error('a Garmin mostrou erros: ' + errs.join(' | '));
  console.log(`  Submetido: ${page.url()}`);
  return f.storeAppId;
}

async function resubmit(page, f, args) {
  await page.goto(`${BASE}/apps/${f.storeAppId}`);
  await page.waitForTimeout(3000);
  const status = (await page.locator('body').innerText()).match(/App (rejected|pending|approved)/i);
  console.log(`\n${f.name}: estado na loja: ${status ? status[0] : '?'}`);
  await page.getByRole('button', { name: 'Edit Details' }).click();
  await page.locator('#app-desc-en').waitFor();
  // only the open language tab is in the page. The Portuguese (Portugal) tab button comes after the language
  // list (the footer also has a "Português (Portugal)" button that changes the site language)
  const ptTab = page.locator('#lang-select').locator('xpath=following::button[normalize-space()="Português (Portugal)"][1]');
  const enTab = page.locator('#lang-select').locator('xpath=following::button[normalize-space()="English"][1]');
  if (args.heroPt) return heroPtOnly(page, f, args, ptTab, enTab);
  const val = id => page.evaluate(i => document.getElementById(i)?.value || '', id);
  // Portuguese first, then English (and check that the Portuguese text survives the tab change)
  await ptTab.click();
  await page.locator('#app-desc-pt_PT').waitFor();
  await page.fill('#app-desc-pt_PT', f.pt);
  if (await page.locator('#app-whats-new-pt_PT').count()) await page.fill('#app-whats-new-pt_PT', f.whatsNewPt);
  await enTab.click();
  await page.locator('#app-desc-en').waitFor();
  await page.fill('#app-desc-en', f.en);
  await page.fill('#app-whats-new-en', f.whatsNewEn);
  await page.fill('#email', contactEmail());
  await ptTab.click();
  await page.locator('#app-desc-pt_PT').waitFor();
  const pt = await val('app-desc-pt_PT');
  await enTab.click();
  await page.locator('#app-desc-en').waitFor();
  const s = { en: await val('app-desc-en'), wn: await val('app-whats-new-en'), email: await val('email') };
  console.log(`  descrição EN: "${s.en.split('\n')[0].slice(0, 110)}..." (${s.en.length} caracteres)`);
  console.log(`  descrição PT: "${pt.split('\n')[0].slice(0, 110)}..." (${pt.length} caracteres)`);
  console.log(`  novidades: "${s.wn}"; email preenchido: ${s.email ? 'sim' : 'NÃO'}`);
  if (s.en !== f.en || pt !== f.pt || !s.email) throw new Error('o formulário não ficou com os textos esperados; vê a janela do Chrome');
  if (args.cover) {
    // --cover: replace the cover image (store list icon) with Store\icon_500.png and the first screen image with
    // Store\screenshot.png. Each is the first file input after its heading (with the English tab open).
    await replaceImage(page, "Cover Image", f.files.cover, 500, "a imagem de capa");
    await replaceImage(page, "Screen Images", f.files.screen, 520, "a imagem do ecrã");
    await extraScreens(page, f);
  }
  if (args.hero) {
    await replaceImage(page, "Title and Description", f.files.hero, 1440, "a imagem hero", 720);
    const heroPt = path.join(path.dirname(f.files.hero), 'hero_pt_1440x720.png');   // optional: each language has its own hero
    if (fs.existsSync(heroPt)) {
      const heroSrc = () => page.locator('xpath=//h2[contains(normalize-space(),"Title and Description")]/following::img[@alt="preview"][1]').getAttribute('src');
      const en = await heroSrc();
      await ptTab.click();
      await page.locator('#app-desc-pt_PT').waitFor();
      await page.waitForTimeout(1500);
      await replaceImage(page, "Title and Description", heroPt, 1440, "a imagem hero em português", 720);
      await enTab.click();
      await page.locator('#app-desc-en').waitFor();
      await page.waitForTimeout(1500);
      if (await heroSrc() !== en) throw new Error('a imagem hero em inglês mudou ao trocar de idioma');
    }
  }
  if (args.dryRun) { console.log('  --dry-run: formulário preenchido, não submeto.'); return null; }
  if (await ask(`Submeter de novo ${f.name} para revisão? (s/N) `) !== 's') { console.log('  Não submetido.'); return null; }
  await page.locator('main button').filter({ hasText: /^Submit$/ }).last().click();
  await page.waitForURL(/\/apps\/[0-9a-f-]{36}$/, { timeout: 5 * 60000 }).catch(() => {});
  const errs = await fieldErrors(page);
  if (errs.length) throw new Error('a Garmin mostrou erros: ' + errs.join(' | '));
  console.log(`  Submetido: ${page.url()}`);
  return f.storeAppId;
}

// ---------- new version of an existing app ----------
async function uploadUpdate(page, f, args) {
  await page.goto(`${BASE}/apps/${f.storeAppId}`);
  await page.getByRole('button', { name: 'Upload New Version' }).click();
  await page.locator('#app-version').waitFor();
  const latest = ((await page.locator('main').innerText()).match(/Latest app version:\s*([^\s)]+)/) || [])[1];
  console.log(`\n${f.name}: versão na loja ${latest || '?'} -> nova ${f.version}`);
  if (latest === f.version) throw new Error(`${f.name}: a loja já tem a versão ${f.version}`);
  await page.setInputFiles('#fileInput', f.files.iq);
  await page.fill('#app-version', f.version);
  await afterFile(page, 'o ficheiro ou a versão');
  if (args.dryRun) { console.log('  --dry-run: ficheiro e versão preenchidos, não envio.'); return null; }
  if (await ask(`Enviar e publicar ${f.name} ${f.version} ("Upload and publish")? (s/N) `) !== 's') { console.log('  Não enviado.'); return null; }
  await page.getByRole('button', { name: 'Upload and publish' }).click();
  // Garmin may show a second step (What's New) or go straight back to the app page
  const t0 = Date.now();
  while (Date.now() - t0 < 5 * 60000) {
    if (/\/apps\/[0-9a-f-]{36}$/.test(page.url())) { console.log(`  Enviado: ${page.url()}`); return f.storeAppId; }
    if (await page.locator('#app-whats-new-en').isVisible().catch(() => false)) {
      await page.fill('#app-whats-new-en', f.whatsNewEn);
      if (await page.locator('#app-whats-new-pt_PT').count()) await page.fill('#app-whats-new-pt_PT', f.whatsNewPt);
      const btn = page.locator('main button').filter({ hasText: /^(Submit|Publish|Upload and publish|Save)$/ }).last();
      const label = (await btn.innerText()).trim();
      console.log(`  Passo 2: novidades preenchidas ("${f.whatsNewEn}").`);
      if (await ask(`Carregar em "${label}" para concluir ${f.name} ${f.version}? (s/N) `) !== 's') { console.log('  Não concluído.'); return null; }
      await btn.click();
      await page.waitForURL(/\/apps\/[0-9a-f-]{36}$/, { timeout: 5 * 60000 });
      console.log(`  Enviado: ${page.url()}`);
      return f.storeAppId;
    }
    await page.waitForTimeout(1500);
  }
  throw new Error('Sem resposta da Garmin depois de 5 minutos; vê a janela do Chrome.');
}

// The store contact email (Garmin sends the review result there) lives only on this PC, in contact.local.json
// ({ "contactEmail": "..." }, ignored by git), so it never goes to GitHub.
const LOCAL_FILE = path.join(__dirname, 'contact.local.json');
function contactEmail() {
  const e = fs.existsSync(LOCAL_FILE) ? JSON.parse(fs.readFileSync(LOCAL_FILE, 'utf8')).contactEmail : null;
  if (!e) throw new Error(`Falta o email de contacto em ${LOCAL_FILE} ({ "contactEmail": "..." })`);
  return e;
}

// ---------- main ----------
(async () => {
  let args, config;
  try {
    args = parseArgs(process.argv.slice(2));
    AUTO_YES = args.yes;
    config = JSON.parse(fs.readFileSync(CONFIG_FILE, 'utf8'));
    if (!args.dryRun) contactEmail();   // fail early if the local contact email is missing
  } catch (e) { console.error(e.message); process.exit(2); }
  const faces = [];
  for (const n of args.faces) {
    try { faces.push(loadFace(n, args, config)); } catch (e) { console.error(e.message); process.exit(2); }
  }
  console.log(args.status ? 'Estado na loja: ' + faces.map(f => f.name).join(', ') : 'A enviar: ' + faces.map(f => `${f.name} ${f.version}`).join(', ') + (args.resubmit ? ' (editar e submeter de novo)' : args.update ? ' (nova versão)' : ' (app nova)'));

  rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  // Garmin's login page refuses a browser started in automation mode, so Chrome is started as a normal
  // program (own profile, debugging port on 127.0.0.1) and the script only connects to it.
  const { browser, chrome } = await startChrome();
  const ctx = browser.contexts()[0];
  const page = ctx.pages()[0] || await ctx.newPage();
  page.setDefaultTimeout(60000);
  const results = [];
  try {
    await ensureLoggedIn(page);
    for (const f of faces) {
      try {
        const id = args.status ? await showStatus(page, f) : args.resubmit ? await resubmit(page, f, args) : args.update ? await uploadUpdate(page, f, args) : await uploadNew(page, f, args);
        if (!args.status) results.push(`${f.name}: ${id ? 'enviado' : 'não enviado'}`);
        if (id && !args.update && !args.resubmit) {
          const c = JSON.parse(fs.readFileSync(CONFIG_FILE, 'utf8'));
          c.faces[f.name] = { ...(c.faces[f.name] || {}), storeAppId: id };
          fs.writeFileSync(CONFIG_FILE, JSON.stringify(c, null, 2) + '\n');
        }
      } catch (e) {
        results.push(`${f.name}: ERRO - ${e.message}`);
        console.error(`  ERRO em ${f.name}: ${e.message}`);
      }
    }
  } finally {
    if (results.length) console.log('\nResumo:\n  ' + results.join('\n  '));
    await ask('\nEnter para fechar o Chrome... ');
    rl.close();
    try { const s = await browser.newBrowserCDPSession(); await s.send('Browser.close'); } catch { chrome.kill(); }
  }
})();
