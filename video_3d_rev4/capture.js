// Usage: node capture.js stills t1 t2 ...   -> still_<t>.jpg
//        node capture.js video out.mp4 [fps] -> MP4 via ffmpeg (H.264)
const puppeteer = require('puppeteer-core');
const { spawn } = require('child_process');
const fs = require('fs');
const FFMPEG = '/opt/pyenv/versions/3.12.16/lib/python3.12/site-packages/imageio_ffmpeg/binaries/ffmpeg-linux-x86_64-v9.0.2';
const [mode, ...rest] = process.argv.slice(2);
const W = +(process.env.W || 1920), H = +(process.env.H || 1080);

(async () => {
  const browser = await puppeteer.launch({
    executablePath: '/usr/bin/google-chrome', headless: 'new',
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--no-sandbox', `--window-size=${W},${H}`],
  });
  const page = await browser.newPage();
  page.on('console', m => console.log('[page]', m.text()));
  page.on('pageerror', e => console.log('[pageerror]', e.message));
  await page.setViewport({ width: W, height: H, deviceScaleFactor: 1 });
  await page.goto('http://127.0.0.1:8765/index.html?capture', { waitUntil: 'networkidle0' });
  await page.waitForFunction('window.__ready === true', { timeout: 120000 });
  const total = await page.evaluate('window.__TOTAL');
  console.log('TOTAL', total);
  const shot = async (t) => { await page.evaluate((t) => window.__render(t), t); return page.screenshot({ type: 'jpeg', quality: 93 }); };
  if (mode === 'stills') {
    for (const t of rest.map(Number)) { fs.writeFileSync(`still_${t}.jpg`, await shot(t)); console.log('still', t); }
  } else if (mode === 'frames') {
    // node capture.js frames <worker> <nworkers> [fps]  -> frames/f_00000.jpg (resumable)
    const wi = +rest[0], nw = +rest[1], fps = +(rest[2] || 30), n = Math.ceil(total * fps);
    fs.mkdirSync('frames', { recursive: true });
    const t0 = Date.now(); let done = 0;
    for (let f = wi; f < n; f += nw) {
      const fn = `frames/f_${String(f).padStart(5, '0')}.jpg`;
      if (fs.existsSync(fn)) continue;
      const buf = await shot(f / fps);
      fs.writeFileSync(fn + '.tmp', buf); fs.renameSync(fn + '.tmp', fn);
      if (++done % 50 === 0) console.log(`w${wi} frame ${f}/${n} ${((Date.now() - t0) / 1000).toFixed(0)}s`);
    }
    console.log(`w${wi} finished`);
  } else {
    const out = rest[0] || 'out.mp4', fps = +(rest[1] || 30);
    const n = Math.ceil(total * fps);
    const ff = spawn(FFMPEG, ['-y', '-f', 'image2pipe', '-framerate', String(fps), '-c:v', 'mjpeg', '-i', '-',
      '-c:v', 'libx264', '-preset', 'slow', '-crf', '18', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', out], { stdio: ['pipe', 'inherit', 'inherit'] });
    const t0 = Date.now();
    for (let f = 0; f < n; f++) {
      const buf = await shot(f / fps);
      if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r));
      if (f % 60 === 0) console.log(`frame ${f}/${n}  ${((Date.now() - t0) / 1000).toFixed(0)}s`);
    }
    ff.stdin.end();
    await new Promise(r => ff.on('close', r));
    console.log('done', out);
  }
  await browser.close();
})();
