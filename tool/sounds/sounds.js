// The app's sounds, made from sine waves and filtered noise. Nothing is recorded or sampled.
// render.js plays this in a browser and saves the results to assets/sounds.
let seed = 1;
Math.random = () => {
  // Mulberry32, so that every run gives the same sounds.
  seed = (seed + 0x6d2b79f5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
const rnd = (a, b) => a + Math.random() * (b - a);
const RATE = 44100;

function setup(ctx) {
  const m = ctx.createGain(), up = ctx.createGain(), limit = ctx.createDynamicsCompressor();
  m.gain.value = 0.85;
  up.gain.value = 2.4;
  limit.threshold.value = -8;
  limit.ratio.value = 6;
  m.connect(up).connect(limit).connect(ctx.destination);
  const noise = ctx.createBuffer(1, RATE * 7, RATE), d = noise.getChannelData(0);
  for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  // A small room.
  const echo = ctx.createBuffer(2, RATE * 1.6, RATE);
  for (let c = 0; c < 2; c++) {
    const r = echo.getChannelData(c);
    let low = 0;
    for (let i = 0; i < r.length; i++) {
      low += 0.35 * (Math.random() * 2 - 1 - low);
      r[i] = low * Math.pow(1 - i / r.length, 3.2);
    }
  }
  const room = ctx.createConvolver(), wet = ctx.createGain();
  room.buffer = echo;
  wet.gain.value = 0.35;
  wet.connect(room).connect(m);
  return { ctx, m, wet, noise };
}

function envelope(a, t, g, att, dec) {
  const e = a.ctx.createGain();
  e.gain.setValueAtTime(0, t);
  e.gain.linearRampToValueAtTime(g, t + att);
  e.gain.exponentialRampToValueAtTime(0.0001, t + att + dec);
  return e;
}

function tone(a, f, t, { g = 0.2, dec = 1, att = 0.004, to, glide = 0.06, pan = 0 } = {}) {
  const os = a.ctx.createOscillator(), e = envelope(a, t, g, att, dec), p = a.ctx.createStereoPanner();
  os.frequency.setValueAtTime(f, t);
  if (to) os.frequency.exponentialRampToValueAtTime(to, t + glide);
  p.pan.value = pan;
  os.connect(e).connect(p);
  p.connect(a.m);
  p.connect(a.wet);
  os.start(t);
  os.stop(t + att + dec + 0.05);
}

function hiss(a, t, { g = 0.1, f = 3000, q = 1, att = 0.005, dec = 0.1 } = {}) {
  const s = a.ctx.createBufferSource(), b = a.ctx.createBiquadFilter(), e = envelope(a, t, g, att, dec);
  s.buffer = a.noise;
  b.type = 'bandpass';
  b.frequency.value = f;
  b.Q.value = q;
  s.connect(b).connect(e);
  e.connect(a.m);
  e.connect(a.wet);
  s.start(t, Math.random() * 3);
  s.stop(t + att + dec + 0.05);
}

// G pentatonic, high enough for a phone's speaker.
const NOTES = [392, 440, 493.88, 587.33, 659.26, 783.99, 880, 987.77, 1174.66];

function kalimba(a, f, t, g = 1) {
  tone(a, f, t, { g: 0.3 * g, dec: 1.5 });
  tone(a, f * 2, t, { g: 0.05 * g, dec: 0.7 });
  tone(a, f * 5.4, t, { g: 0.05 * g, dec: 0.12 });
  hiss(a, t, { g: 0.05 * g, f: 1800, dec: 0.03 });
}

function rustle(a, t, g = 1) {
  for (let k = 0; k < 9; k++) {
    hiss(a, t + k * 0.06 + rnd(0, 0.05), {
      g: g * 0.11 * Math.sin(((k + 1) / 10) * Math.PI),
      f: rnd(2600, 6200), q: 0.8, att: 0.025, dec: rnd(0.06, 0.16),
    });
  }
}

function grow(a, t, big) {
  (big ? [0, 2, 3, 5, 7, 8] : [3, 5, 7, 8]).forEach((n, k) => kalimba(a, NOTES[n], t + 0.12 + k * 0.13, 0.85));
  for (const f of big ? [196, 293.66, 493.88] : [196, 293.66]) tone(a, f, t + 0.1, { g: 0.07, att: 0.5, dec: big ? 2.8 : 1.9 });
  rustle(a, t + 0.25, 0.8);
}

function fall(a, t) {
  kalimba(a, NOTES[2], t, 0.45);
  kalimba(a, NOTES[1], t + 0.32, 0.4);
  kalimba(a, NOTES[0], t + 0.7, 0.35);
  rustle(a, t, 0.4);
}

function bird(a, t) {
  const f = rnd(2300, 3600), p = rnd(-0.8, 0.8), n = 2 + Math.floor(Math.random() * 4);
  for (let k = 0; k < n; k++) {
    tone(a, f * rnd(0.92, 1.1), t + k * rnd(0.12, 0.17), { g: 0.035, att: 0.015, dec: 0.09, to: f * rnd(1.15, 1.4), glide: 0.07, pan: p });
  }
}

function cricket(a, t) {
  const f = rnd(4100, 4500), p = rnd(-0.7, 0.7);
  for (let k = 0; k < 3; k++) tone(a, f, t + k * 0.055, { g: 0.014, att: 0.01, dec: 0.05, pan: p });
}

// A soft wind whose swell repeats every ten seconds, so that a loop can end where it began.
function wind(a) {
  const c = a.ctx, s = c.createBufferSource(), b = c.createBiquadFilter(), e = c.createGain(), l = c.createOscillator(), d = c.createGain();
  s.buffer = a.noise;
  s.loop = true;
  b.type = 'bandpass';
  b.frequency.value = 420;
  b.Q.value = 0.6;
  e.gain.value = 0.045;
  l.frequency.value = 0.1;
  d.gain.value = 0.025;
  l.connect(d).connect(e.gain);
  s.connect(b).connect(e).connect(a.m);
  s.start(0);
  l.start(0);
}

const LOOP = 40, OVERLAP = 3;
function scene(a, one, least, most) {
  wind(a);
  for (let t = 1.5; t < LOOP - 1.5; t += rnd(least, most)) one(a, t);
}

const SOUNDS = {
  ...Object.fromEntries(NOTES.map((f, i) => [`tick_${i}`, [2.2, (a) => kalimba(a, f, 0)]])),
  ...Object.fromEntries(NOTES.map((f, i) => [`untick_${i}`, [1.8, (a) => kalimba(a, f / 2, 0, 0.55)]])),
  grow: [3, (a) => grow(a, 0, false)],
  grow_stage: [4.2, (a) => grow(a, 0, true)],
  fall: [2.8, (a) => fall(a, 0)],
  rustle: [1.4, (a) => rustle(a, 0, 1.3)],
  birds: [LOOP + OVERLAP, (a) => scene(a, bird, 0.9, 3.6), true],
  crickets: [LOOP + OVERLAP, (a) => scene(a, cricket, 0.35, 0.9), true],
};

// Returns the samples of one sound as 16-bit numbers in base64, left and right in turn.
async function render(name) {
  const [seconds, play, loops] = SOUNDS[name];
  seed = [...name].reduce((h, c) => (h * 31 + c.charCodeAt(0)) | 0, 7);
  const ctx = new OfflineAudioContext(2, seconds * RATE, RATE);
  play(setup(ctx));
  const out = await ctx.startRendering();
  const sides = [out.getChannelData(0), out.getChannelData(1)];
  let n = out.length;
  if (loops) {
    // Blend what follows the end into the beginning.
    n = LOOP * RATE;
    const m = OVERLAP * RATE;
    for (const s of sides) for (let i = 0; i < m; i++) s[i] = s[i] * Math.sin((i / m) * Math.PI / 2) + s[n + i] * Math.cos((i / m) * Math.PI / 2);
  } else {
    const m = RATE * 0.15;
    for (const s of sides) for (let i = 0; i < m; i++) s[n - 1 - i] *= i / m;
  }
  const pcm = new Int16Array(n * 2);
  for (let i = 0; i < n; i++) for (let c = 0; c < 2; c++) pcm[i * 2 + c] = Math.max(-1, Math.min(1, sides[c][i])) * 32767;
  const bytes = new Uint8Array(pcm.buffer);
  let text = '';
  for (let i = 0; i < bytes.length; i += 32768) text += String.fromCharCode(...bytes.subarray(i, i + 32768));
  return btoa(text);
}
