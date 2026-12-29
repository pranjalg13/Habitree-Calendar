// Makes assets/sounds from sounds.js. Needs Node with Playwright, and Python with soundfile:
//   node tool/sounds/render.js
const { chromium } = require('playwright');
const { spawnSync } = require('child_process');
const path = require('path');
const fs = require('fs');

const out = path.join(__dirname, '../../assets/sounds');
const encode = `
import sys, soundfile, numpy
x = numpy.frombuffer(sys.stdin.buffer.read(), dtype='<i2').reshape(-1, 2)
if sys.argv[2] == 'mono': x = (x.astype('int32').sum(axis=1) // 2).astype('int16')
with soundfile.SoundFile(sys.argv[1], 'w', 44100, 1 if x.ndim == 1 else 2, format='OGG', subtype='VORBIS') as f:
    for i in range(0, len(x), 44100): f.write(x[i:i + 44100])
`;

(async () => {
  fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage();
  await page.addScriptTag({ path: path.join(__dirname, 'sounds.js') });
  for (const name of await page.evaluate('Object.keys(SOUNDS)')) {
    const pcm = Buffer.from(await page.evaluate(`render('${name}')`), 'base64');
    const wide = name === 'birds' || name === 'crickets';
    const r = spawnSync('python3', ['-c', encode, path.join(out, `${name}.ogg`), wide ? 'stereo' : 'mono'], { input: pcm });
    if (r.status !== 0) throw new Error(String(r.stderr));
  }
  await browser.close();
})();
