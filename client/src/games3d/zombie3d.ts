// @ts-nocheck
/* Zombie Road, Z Route style: lead a squad down a desert highway, every soldier fires glowing
   tracers, grow the squad through gates, blast tyre barricades, grab weapon pads, stop the boss. */
import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js'
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js'
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js'
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
import { MeshoptDecoder } from 'three/examples/jsm/libs/meshopt_decoder.module.js'
import * as SkeletonUtils from 'three/examples/jsm/utils/SkeletonUtils.js'
import { sfx } from '../audio'
import { feel, makeShaker, useShaker, timeScale } from '../feel'
import { effectiveQuality } from '../meta'
import { store } from '../storage'
import { floatText, confetti } from '../classic/engine'
import { bakeMeshes } from './crowd3d'

const RM = matchMedia('(prefers-reduced-motion: reduce)').matches
const HALF = 4.4, MAXS = 60
let assetsP = null
function loadAssets() {
  if (assetsP) return assetsP
  const l = new GLTFLoader().setMeshoptDecoder(MeshoptDecoder), base = import.meta.env.BASE_URL + 'models/kk/'
  const get = (f) => new Promise((res, rej) => l.load(base + f, res, undefined, rej))
  assetsP = Promise.all([get('hero.glb'), get('zombie.glb'), get('boss.glb'), get('city.glb')]).then(([hero, zombie, boss, city]) => ({ hero, zombie, boss, city }))
  assetsP.catch(() => (assetsP = null))
  return assetsP
}
const UPPER = /spine|chest|neck|head|shoulder|arm|hand|wrist|handslot|clavicle/i
const part = (clip, upper) => { const c = clip.clone(); c.tracks = c.tracks.filter((t) => UPPER.test(t.name.split('.')[0]) === upper); return c }

const CSS = `
.zr{position:absolute;inset:0;touch-action:none;overflow:hidden}
.zr canvas{width:100%;height:100%;display:block;touch-action:none}
.zr .lv{position:absolute;left:0;right:0;top:10px;text-align:center;pointer-events:none;font:400 26px "Lilita One",sans-serif;color:#ffd23f;-webkit-text-stroke:6px #1a1440;paint-order:stroke fill}
.zr .bar{position:absolute;left:22%;right:22%;top:46px;height:12px;border-radius:99px;background:rgba(26,20,64,.45);border:3px solid #fff;overflow:hidden;pointer-events:none}
.zr .bar i{display:block;height:100%;width:0;background:linear-gradient(#ffe36b,#ffb300)}
.zr .stats{position:absolute;left:0;right:0;bottom:calc(12px + env(safe-area-inset-bottom));display:flex;justify-content:center;gap:8px;pointer-events:none}
.zr .stats b{font:400 17px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill;background:linear-gradient(#4b4470,#1a1440);border:3px solid #fff;border-radius:14px;padding:4px 10px;box-shadow:0 4px 0 rgba(0,0,0,.3)}
.zr .stats b.up{animation:zrup .45s cubic-bezier(.3,1.7,.5,1)}
@keyframes zrup{40%{transform:scale(1.35);background:linear-gradient(#7ee35a,#2fae3f)}}
.zr .boss{position:absolute;left:12%;right:12%;top:68px;display:none;pointer-events:none}
.zr .boss.on{display:block}
.zr .boss p{margin:0 0 3px;text-align:center;font:400 18px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill}
.zr .boss div{height:16px;border-radius:99px;background:#1a1440;border:3px solid #fff;overflow:hidden}
.zr .boss div i{display:block;height:100%;width:100%;background:linear-gradient(#ff7a92,#c4142f);transition:width .15s}
.zr .zgo{position:absolute;left:0;right:0;bottom:22%;text-align:center;pointer-events:none;font:400 24px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:6px #1a1440;paint-order:stroke fill;animation:zrb 1.1s ease-in-out infinite}
.zr .zgo b{display:block;font-size:44px;color:#ffd23f}
@keyframes zrb{50%{transform:translateY(-8px) scale(1.05)}}
.zr .tag{position:absolute;left:0;top:0;pointer-events:none;font:400 22px/1 "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:5px #1a1440;paint-order:stroke fill;padding:5px 12px 6px;border-radius:999px;border:3px solid #fff;background:linear-gradient(#6aa8ff,#2f6bff);box-shadow:0 4px 0 rgba(0,0,0,.25);white-space:nowrap;will-change:transform}
.zr .hurt{position:absolute;inset:0;pointer-events:none;box-shadow:inset 0 0 90px 30px rgba(255,0,40,0);transition:box-shadow .25s}
.zr .hurt.on{box-shadow:inset 0 0 90px 30px rgba(255,0,40,.5);transition:none}
`

export function mountZombie3D(stage, api) {
  const lvl = store.get('lvl:zombie', 1)
  const q = effectiveQuality(), hi = q !== 'low'
  if (!document.getElementById('zrcss2')) { document.getElementById('zrcss')?.remove(); const s = document.createElement('style'); s.id = 'zrcss2'; s.textContent = CSS; document.head.append(s) }
  const wrap = document.createElement('div'); wrap.className = 'zr'
  wrap.innerHTML = `<canvas></canvas><div class="hurt"></div><div class="lv">LEVEL ${lvl}</div><div class="bar"><i></i></div><div class="boss"><p>BOSS</p><div><i></i></div></div><div class="stats"><b class="sd">DMG 1</b><b class="sr">RATE 3</b></div><div class="tag">5</div><div class="zgo"><b>LOADING…</b>rallying the squad</div>`
  stage.append(wrap)
  const $ = (s) => wrap.querySelector(s)
  const canvas = $('canvas'), goEl = $('.zgo'), barFill = $('.bar i'), bossBox = $('.boss'), bossFill = $('.boss div i'), hurtEl = $('.hurt'), tagEl = $('.tag')

  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' })
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, q === 'high' ? 2 : 1.4))
  renderer.outputColorSpace = THREE.SRGBColorSpace
  renderer.toneMapping = THREE.NeutralToneMapping ?? THREE.ACESFilmicToneMapping
  renderer.toneMappingExposure = 0.9
  renderer.shadowMap.enabled = hi; renderer.shadowMap.type = THREE.PCFSoftShadowMap
  const scene = new THREE.Scene()
  const HAZE = new THREE.Color('#d8c3a0'); scene.background = HAZE; scene.fog = new THREE.Fog(HAZE, 26, 66)
  const pmrem = new THREE.PMREMGenerator(renderer), envRT = pmrem.fromScene(new RoomEnvironment(), 0.04)
  scene.environment = envRT.texture; scene.environmentIntensity = 0.25; pmrem.dispose()
  scene.add(new THREE.HemisphereLight(0xfff1dc, 0x8a6a45, 1.0))
  const sun = new THREE.DirectionalLight(0xffe4c0, 2.3)
  sun.castShadow = hi; sun.shadow.mapSize.set(1024, 1024)
  Object.assign(sun.shadow.camera, { left: -11, right: 11, top: 16, bottom: -14, near: 1, far: 60 }); sun.shadow.bias = -0.0006; sun.shadow.radius = 4
  scene.add(sun, sun.target)
  const camera = new THREE.PerspectiveCamera(55, 1, 0.1, 200)
  const shaker = makeShaker(0.45, 0.015); useShaker(shaker)
  const composer = hi ? new EffectComposer(renderer) : null
  let bloom = null
  if (composer) { composer.addPass(new RenderPass(scene, camera)); bloom = new UnrealBloomPass(new THREE.Vector2(256, 256), 0.55, 0.45, 0.82); composer.addPass(bloom); composer.addPass(new OutputPass()) }

  const geos = [], mats = [], texs = []
  const G = (g) => (geos.push(g), g), M = (m) => (mats.push(m), m), T = (t) => (texs.push(t), t)
  const mm = new THREE.Matrix4(), qq = new THREE.Quaternion(), vv = new THREE.Vector3(), ss = new THREE.Vector3(), ee = new THREE.Euler(), tc = new THREE.Color()

  /* ---- level ---- */
  const ROWS = 6 + Math.min(lvl, 10), GAP = 15, END = 24 + ROWS * GAP + 10
  const stat = { dmg: 1, rate: 3 }
  let n = 8
  const gates = [], walls = [], pads = [], hordes = []
  for (let i = 0; i < ROWS; i++) {
    const z = 24 + i * GAP, kind = i % 3, flip = Math.random() < 0.5 ? -1 : 1
    if (kind === 0) {
      const bad = { x: flip * HALF / 2, z, w: HALF - 0.3, op: '+', v: -((2 + Math.random() * (3 + lvl * 2)) | 0) }
      const good = Math.random() < 0.4 ? { x: -flip * HALF / 2, z, w: HALF - 0.3, op: '×', v: 2 } : { x: -flip * HALF / 2, z, w: HALF - 0.3, op: '+', v: 3 + ((Math.random() * (3 + lvl)) | 0) }
      gates.push(bad, good)
    } else if (kind === 1) {
      walls.push({ x: flip * HALF / 2, z, hp: 15 + ((Math.random() * (20 + lvl * 40)) | 0) })
      pads.push({ x: -flip * HALF / 2, z, type: Math.random() < 0.5 ? 'dmg' : 'rate' })
    } else {
      walls.push({ x: -HALF / 2, z, hp: 10 + ((Math.random() * (20 + lvl * 35)) | 0) }, { x: HALF / 2, z, hp: 10 + ((Math.random() * (20 + lvl * 35)) | 0) })
    }
    if (kind !== 0) hordes.push({ z: z + GAP / 2, n: 3 + Math.min(30, lvl * 2 + (i >> 1)), hp: 1 + Math.floor(lvl / 2) + (i >> 3) })
  }
  const bossHp = 250 + lvl * 220

  /* ---- desert highway ---- */
  function paint(w, h, base, fn) { const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'); g.fillStyle = base; g.fillRect(0, 0, w, h); fn?.(g, w, h); const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4; return t }
  const LEN = END + 40
  const sandTex = paint(512, 512, '#d4b07c', (g, w, h) => {
    for (let i = 0; i < 220; i++) { const x = Math.random() * w, y = Math.random() * h, r = 15 + Math.random() * 60, gr = g.createRadialGradient(x, y, 0, x, y, r), c = Math.random() < 0.5 ? '232,200,150' : '180,140,90'; gr.addColorStop(0, `rgba(${c},.35)`); gr.addColorStop(1, `rgba(${c},0)`); g.fillStyle = gr; g.fillRect(x - r, y - r, r * 2, r * 2) }
    for (let i = 0; i < 3000; i++) { g.fillStyle = Math.random() < 0.5 ? 'rgba(255,240,210,.3)' : 'rgba(120,90,50,.2)'; g.fillRect(Math.random() * w, Math.random() * h, 2, 2) }
  })
  sandTex.repeat.set(8, LEN / 12)
  const sand = new THREE.Mesh(G(new THREE.PlaneGeometry(80, LEN)), M(new THREE.MeshStandardMaterial({ map: sandTex, roughness: 1 })))
  sand.rotation.x = -Math.PI / 2; sand.position.set(0, -0.05, -LEN / 2 + 12); sand.receiveShadow = true; scene.add(sand)
  const roadTex = paint(256, 512, '#3c3e44', (g, w, h) => {
    for (let i = 0; i < 4000; i++) { g.fillStyle = Math.random() < 0.5 ? 'rgba(255,255,255,.06)' : 'rgba(0,0,0,.12)'; g.fillRect(Math.random() * w, Math.random() * h, 2, 2) }
    for (let i = 0; i < 8; i++) { const x = Math.random() * w, y = Math.random() * h, gr = g.createRadialGradient(x, y, 0, x, y, 40); gr.addColorStop(0, 'rgba(0,0,0,.2)'); gr.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = gr; g.fillRect(x - 40, y - 40, 80, 80) }
    g.fillStyle = '#e0b33a'; g.fillRect(w / 2 - 5, 30, 10, 200)
    g.fillStyle = 'rgba(235,235,235,.85)'; g.fillRect(8, 0, 7, h); g.fillRect(w - 15, 0, 7, h)
  })
  roadTex.repeat.set(1, LEN / 10)
  const road = new THREE.Mesh(G(new THREE.PlaneGeometry(HALF * 2 + 0.8, LEN)), M(new THREE.MeshStandardMaterial({ map: roadTex, roughness: 0.85 })))
  road.rotation.x = -Math.PI / 2; road.position.set(0, 0.01, -LEN / 2 + 12); road.receiveShadow = true; scene.add(road)
  // rusty guard rails
  {
    const nP = Math.ceil(LEN / 3)
    const post = new THREE.InstancedMesh(G(new THREE.BoxGeometry(0.16, 0.7, 0.16)), M(new THREE.MeshStandardMaterial({ color: 0x8a6a52, metalness: 0.5, roughness: 0.6 })), nP * 2)
    for (let i = 0; i < nP; i++) for (const sx of [-1, 1]) { mm.makeTranslation(sx * (HALF + 0.8), 0.35, 12 - i * 3); post.setMatrixAt(i * 2 + (sx > 0 ? 1 : 0), mm) }
    post.castShadow = hi; scene.add(post)
    const railM = M(new THREE.MeshStandardMaterial({ color: 0xa8a29a, metalness: 0.6, roughness: 0.45 }))
    for (const sx of [-1, 1]) { const r = new THREE.Mesh(G(new RoundedBoxGeometry(0.1, 0.28, LEN, 1, 0.04)), railM); r.position.set(sx * (HALF + 0.72), 0.58, -LEN / 2 + 12); r.castShadow = hi; scene.add(r) }
  }
  // dunes and mesas in the distance
  {
    const duneM = M(new THREE.MeshStandardMaterial({ color: 0xcfa774, roughness: 1, flatShading: true }))
    const dg = G(new THREE.SphereGeometry(1, 10, 6, 0, Math.PI * 2, 0, Math.PI / 2))
    for (let z = 4; z > -LEN; z -= 7) for (const sx of [-1, 1]) { const d = new THREE.Mesh(dg, duneM); d.scale.set(4 + Math.random() * 6, 1 + Math.random() * 2.5, 4 + Math.random() * 5); d.position.set(sx * (HALF + 10 + Math.random() * 14), -0.1, z + Math.random() * 5); scene.add(d) }
    const mesaM = M(new THREE.MeshStandardMaterial({ color: 0xb88a5c, roughness: 1, flatShading: true }))
    const mg = G(new THREE.CylinderGeometry(1, 1.2, 1, 7))
    for (let z = -20; z > -LEN; z -= 24) for (const sx of [-1, 1]) { const m = new THREE.Mesh(mg, mesaM); m.scale.set(5 + Math.random() * 5, 5 + Math.random() * 6, 5 + Math.random() * 4); m.position.set(sx * (HALF + 26 + Math.random() * 10), m.scale.y / 2 - 0.5, z); scene.add(m) }
  }
  // cacti
  {
    const cm = M(new THREE.MeshStandardMaterial({ color: 0x5e8a3e, roughness: 0.8 }))
    const trunk = G(new THREE.CapsuleGeometry(0.22, 1.6, 4, 8)), arm = G(new THREE.CapsuleGeometry(0.14, 0.6, 4, 8))
    for (let z = 6; z > -LEN; z -= 5) for (const sx of [-1, 1]) {
      if (Math.random() < 0.45) continue
      const g = new THREE.Group(), x = sx * (HALF + 2.2 + Math.random() * 8), s = 0.8 + Math.random() * 0.7
      const t = new THREE.Mesh(trunk, cm); t.position.y = 1; g.add(t)
      for (const ax of [-1, 1]) { if (Math.random() < 0.3) continue; const a = new THREE.Mesh(arm, cm); a.position.set(ax * 0.36, 1 + Math.random() * 0.6, 0); g.add(a); const b = new THREE.Mesh(arm, cm); b.rotation.z = Math.PI / 2; b.scale.set(1, 0.4, 1); b.position.set(ax * 0.2, a.position.y - 0.32, 0); g.add(b) }
      g.traverse((o) => o.isMesh && (o.castShadow = hi)); g.scale.setScalar(s); g.position.set(x, 0, z + Math.random() * 4); scene.add(g)
    }
  }

  /* ---- labels ---- */
  function canvasPanel(w, h) { const c = document.createElement('canvas'); c.width = 512; c.height = Math.round(512 * (h / w)); const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; return { c, g: c.getContext('2d'), t } }
  function drawGate(gt) {
    const { c, g, t } = gt.pan, W = c.width, H = c.height, good = gt.op === '×' || gt.v > 0
    const gr = g.createLinearGradient(0, 0, 0, H)
    if (good) { gr.addColorStop(0, 'rgba(120,196,255,.9)'); gr.addColorStop(1, 'rgba(30,90,230,.75)') } else { gr.addColorStop(0, 'rgba(255,150,165,.9)'); gr.addColorStop(1, 'rgba(200,20,47,.75)') }
    g.clearRect(0, 0, W, H); g.fillStyle = gr; g.fillRect(0, 0, W, H)
    g.fillStyle = 'rgba(255,255,255,.55)'; g.fillRect(0, 0, W, H * 0.08)
    const txt = gt.op === '×' ? '×' + gt.v : (gt.v > 0 ? '+' : '') + gt.v
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'; g.font = `${H * 0.62}px "Lilita One", sans-serif`
    g.lineWidth = H * 0.11; g.strokeStyle = good ? '#14237a' : '#6a0b1e'; g.strokeText(txt, W / 2, H * 0.55); g.fillStyle = '#fff'; g.fillText(txt, W / 2, H * 0.55)
    t.needsUpdate = true
  }
  function drawHp(o) {
    const { c, g, t } = o.pan, W = c.width, H = c.height
    g.clearRect(0, 0, W, H); g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'
    g.font = `${H * 0.8}px "Lilita One", sans-serif`; g.lineWidth = H * 0.14; g.strokeStyle = '#7a0b1e'
    const s = String(Math.max(0, Math.ceil(o.hp))); g.strokeText(s, W / 2, H * 0.55); g.fillStyle = '#fff'; g.fillText(s, W / 2, H * 0.55)
    t.needsUpdate = true
  }
  const planeGeo = G(new THREE.PlaneGeometry(1, 1))
  const postM = M(new THREE.MeshPhysicalMaterial({ color: 0x2b2f3a, roughness: 0.35, metalness: 0.5, clearcoat: 1 }))
  const postGeo = G(new RoundedBoxGeometry(0.28, 2.2, 0.28, 2, 0.08))
  for (const gt of gates) {
    gt.pan = canvasPanel(gt.w, 1.7)
    const g = new THREE.Group(); g.position.set(gt.x, 0, -gt.z); scene.add(g)
    const f = new THREE.Mesh(planeGeo, M(new THREE.MeshBasicMaterial({ map: gt.pan.t, transparent: true, depthWrite: false, side: THREE.DoubleSide })))
    f.scale.set(gt.w, 1.7, 1); f.position.y = 1.15; f.rotation.x = -0.3; g.add(f)
    for (const sx of [-1, 1]) { const p = new THREE.Mesh(postGeo, postM); p.position.set(sx * gt.w / 2, 1.1, 0); p.castShadow = hi; g.add(p) }
    gt.g = g; gt.face = f; drawGate(gt)
  }
  // tyre barricades
  const tyreGeo = G(new THREE.TorusGeometry(0.38, 0.2, 10, 18)), tyreM = M(new THREE.MeshStandardMaterial({ color: 0x1d1d20, roughness: 0.85 }))
  for (const w of walls) {
    w.max = w.hp; w.w = HALF - 0.4; w.pan = canvasPanel(2, 1)
    const g = new THREE.Group(); g.position.set(w.x, 0, -w.z); scene.add(g)
    const cols = 4, rows = 3
    for (let r = 0; r < rows; r++) for (let c = 0; c < cols - (r % 2); c++) {
      const t = new THREE.Mesh(tyreGeo, tyreM); t.position.set((c - (cols - 1 - (r % 2)) / 2) * 0.95, 0.42 + r * 0.42, (Math.random() - 0.5) * 0.15); t.rotation.set(Math.PI / 2 + (Math.random() - 0.5) * 0.3, 0, (Math.random() - 0.5) * 0.3); t.scale.z = 1.6; t.castShadow = hi; g.add(t)
    }
    const lab = new THREE.Mesh(planeGeo, M(new THREE.MeshBasicMaterial({ map: w.pan.t, transparent: true, depthWrite: false })))
    lab.scale.set(2.2, 1.1, 1); lab.position.set(0, 1.4, 0.9); lab.rotation.x = -0.5; lab.renderOrder = 4; g.add(lab)
    w.g = g; drawHp(w)
  }
  // weapon pads
  const padGeo = G(new THREE.CylinderGeometry(1.0, 1.1, 0.12, 32)), padM = M(new THREE.MeshPhysicalMaterial({ color: 0xffc93a, metalness: 0.8, roughness: 0.25, emissive: 0xb37a00, emissiveIntensity: 0.6, clearcoat: 1 }))
  const ringGeo = G(new THREE.TorusGeometry(1.05, 0.06, 8, 40)), ringM = M(new THREE.MeshBasicMaterial({ color: 0xfff1a8 }))
  for (const p of pads) {
    const g = new THREE.Group(); g.position.set(p.x, 0, -p.z); scene.add(g)
    const d = new THREE.Mesh(padGeo, padM); d.position.y = 0.06; d.receiveShadow = true; g.add(d)
    const r = new THREE.Mesh(ringGeo, ringM); r.rotation.x = Math.PI / 2; r.position.y = 0.14; g.add(r)
    p.pan = canvasPanel(2, 0.7); const { g: cg, c, t } = p.pan
    cg.textAlign = 'center'; cg.textBaseline = 'middle'; cg.lineJoin = 'round'; cg.font = `${c.height * 0.7}px "Lilita One", sans-serif`; cg.lineWidth = c.height * 0.12; cg.strokeStyle = '#1a1440'
    const txt = p.type === 'dmg' ? 'DMG +1' : 'RATE +1'; cg.strokeText(txt, c.width / 2, c.height * 0.55); cg.fillStyle = '#ffe36b'; cg.fillText(txt, c.width / 2, c.height * 0.55); t.needsUpdate = true
    const lab = new THREE.Mesh(planeGeo, M(new THREE.MeshBasicMaterial({ map: t, transparent: true, depthWrite: false }))); lab.scale.set(2, 0.7, 1); lab.position.set(0, 2.1, 0); lab.rotation.x = -0.5; g.add(lab)
    p.g = g; p.ring = r
  }

  /* ---- tracers & shards ---- */
  const MAXB = 220
  const tracer = new THREE.InstancedMesh(G(new THREE.BoxGeometry(0.09, 0.09, 1.6)), M(new THREE.MeshBasicMaterial({ color: new THREE.Color(2.2, 3.4, 4.0), toneMapped: false })), MAXB)
  tracer.frustumCulled = false; scene.add(tracer)
  const bullets = []
  const MAXP = 600
  const shards = new THREE.InstancedMesh(G(new THREE.BoxGeometry(0.15, 0.15, 0.15)), M(new THREE.MeshStandardMaterial({ roughness: 0.4, emissive: 0xffffff, emissiveIntensity: 0.12 })), MAXP)
  shards.frustumCulled = false
  const P = Array.from({ length: MAXP }, () => ({ life: 0 }))
  for (let i = 0; i < MAXP; i++) { shards.setColorAt(i, tc.set('#fff')); mm.makeScale(0, 0, 0); shards.setMatrixAt(i, mm) }
  scene.add(shards)
  let pn = 0
  function shatter(x, y, z, color, cnt = 6, power = 1) {
    if (RM) return
    for (let k = 0; k < cnt; k++) { const i = pn; pn = (pn + 1) % MAXP; const a = Math.random() * 6.28, s = (1.5 + Math.random() * 3) * power; Object.assign(P[i], { life: 1, max: 0.5 + Math.random() * 0.4, x, y, z, vx: Math.cos(a) * s, vy: 2 + Math.random() * 5 * power, vz: Math.sin(a) * s, r: Math.random() * 6, s: 0.6 + Math.random() * 0.9 }); shards.setColorAt(i, tc.set(color)) }
    shards.instanceColor.needsUpdate = true
  }
  function stepShards(dt) { for (let i = 0; i < MAXP; i++) { const p = P[i]; if (p.life <= 0) continue; p.life -= dt / p.max; p.vy -= 18 * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; p.r += dt * 9; const sc = Math.max(0, p.life) * p.s; ee.set(p.r, p.r * 0.7, 0); qq.setFromEuler(ee); vv.set(p.x, p.y, p.z); ss.set(sc, sc, sc); mm.compose(vv, qq, ss); shards.setMatrixAt(i, mm) } shards.instanceMatrix.needsUpdate = true }
  const flashes = []
  const flashGeo = G(new THREE.SphereGeometry(0.16, 8, 6)), flashM = M(new THREE.MeshBasicMaterial({ color: 0xfff2b0 }))

  /* ---- characters ---- */
  let squadKind = null, zKind = null, boss = null, bossMixer = null, bossActs = {}
  const zombies = [], squad = []
  function makeKind(frames, map, cap) {
    const mat = M(new THREE.MeshStandardMaterial({ map, roughness: 0.65 }))
    const meshes = frames.map((g) => { G(g); const m = new THREE.InstancedMesh(g, mat, cap); m.count = 0; m.frustumCulled = false; m.castShadow = hi; m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(m); return m })
    for (const m of meshes) for (let i = 0; i < cap; i++) m.setColorAt(i, tc.set('#ffffff'))
    return { meshes, n: new Array(frames.length).fill(0) }
  }
  function normalize(frames, height) { frames[0].computeBoundingBox(); const bb = frames[0].boundingBox, sc = height / (bb.max.y - bb.min.y), drop = -bb.min.y; frames.forEach((g) => { g.translate(0, drop, 0); g.scale(sc, sc, sc) }) }
  function bakeSoldier(gltf) {
    const clip = (nm) => THREE.AnimationClip.findByName(gltf.animations, nm)
    const mixer = new THREE.AnimationMixer(gltf.scene), legs = mixer.clipAction(part(clip('Running_A'), false)), aim = mixer.clipAction(part(clip('2H_Ranged_Aiming'), true))
    legs.play(); aim.play(); legs.paused = aim.paused = true
    const keep = (nm) => !/Knife|1H_Crossbow|Throwable/.test(nm), frames = []
    let map = null
    for (let i = 0; i < 8; i++) { legs.time = (i / 8) * legs.getClip().duration; aim.time = 0.4; mixer.update(0); const b = bakeMeshes(gltf.scene, keep); map = map || b.map; frames.push(b.geo) }
    normalize(frames, 1.45)
    return makeKind(frames, map, MAXS + 4)
  }
  function bakeZombie(gltf) {
    const clip = THREE.AnimationClip.findByName(gltf.animations, 'Walking_D_Skeletons') || gltf.animations[0]
    const mixer = new THREE.AnimationMixer(gltf.scene), a = mixer.clipAction(clip); a.play(); a.paused = true
    const frames = []; let map = null
    for (let i = 0; i < 8; i++) { a.time = (i / 8) * clip.duration; mixer.update(0); const b = bakeMeshes(gltf.scene); map = map || b.map; frames.push(b.geo) }
    normalize(frames, 1.45)
    return makeKind(frames, map, 160)
  }
  function setupBoss(gltf) {
    boss = gltf.scene; boss.traverse((o) => { if (o.isMesh) o.castShadow = hi })
    const bb = new THREE.Box3().setFromObject(boss), sc = 4.2 / (bb.max.y - bb.min.y); boss.scale.setScalar(sc)
    boss.position.set(0, 0, -END - 2); scene.add(boss)
    bossMixer = new THREE.AnimationMixer(boss)
    const clip = (nm) => THREE.AnimationClip.findByName(gltf.animations, nm)
    bossActs.walk = bossMixer.clipAction(clip('Walking_D_Skeletons') || clip('Walking_A'))
    bossActs.taunt = bossMixer.clipAction(clip('Taunt')); bossActs.attack = bossMixer.clipAction(clip('1H_Melee_Attack_Chop'))
    bossActs.die = bossMixer.clipAction(clip('Death_A')); bossActs.die.setLoop(THREE.LoopOnce, 1); bossActs.die.clampWhenFinished = true
    bossActs.taunt.play()
  }
  function wrecks(city) {
    // burnt-out cars on the roadside (real KayKit models, darkened)
    const rust = M(new THREE.MeshStandardMaterial({ color: 0x6a5446, roughness: 0.85, metalness: 0.2 }))
    for (let z = -8; z > -LEN + 10; z -= 11) {
      if (Math.random() < 0.35) continue
      const car = city.scenes[(Math.random() * 5) | 0].clone(true), sx = Math.random() < 0.5 ? -1 : 1
      car.traverse((o) => { if (o.isMesh) { o.material = rust; o.castShadow = hi } })
      car.scale.setScalar(2.6); car.position.set(sx * (HALF + 2 + Math.random() * 3), 0, z); car.rotation.set(0, Math.random() * 6.3, (Math.random() - 0.5) * 0.2)
      scene.add(car)
    }
  }

  /* ---- squad formation ---- */
  const PER_ROW = 5, SP = 0.62
  function formation() {
    const m = Math.min(n, MAXS)
    while (squad.length < m) squad.push({ x: 0, z: 0.6, s: 0, ph: Math.random() * 8 })
    while (squad.length > m) { const u = squad.pop(); shatter(hx + u.x, 0.8, hz + u.z, '#3f8f5a', 4, 0.8) }
    squad.forEach((u, i) => { const row = Math.floor(i / PER_ROW), inRow = Math.min(PER_ROW, m - row * PER_ROW), c = i % PER_ROW; u.tx = (c - (inRow - 1) / 2) * SP + (row % 2) * 0.12; u.tz = row * SP })
  }
  const halfW = () => (Math.min(PER_ROW, Math.max(1, Math.min(n, MAXS))) - 1) / 2 * SP + 0.4

  /* ---- state ---- */
  let state = 'loading', hx = 0, thx = 0, hz = 0, time = 0, fireT = 0, shake = 0, raf = 0, last = performance.now(), drag = null, bHp = bossHp, bossZ = -END - 2, bossOn = false
  const SPD = 6.5
  function statUI(k) { $('.sd').textContent = 'DMG ' + stat.dmg; $('.sr').textContent = 'RATE ' + stat.rate; if (k) { const e = $('.s' + k[0]); e.classList.remove('up'); void e.offsetWidth; e.classList.add('up') } }
  function screen(x, y, z) { const v = new THREE.Vector3(x, y, z).project(camera); return [((v.x + 1) / 2) * W, ((1 - v.y) / 2) * H, v.z] }
  const page = (x, y, z) => { const [a, b] = screen(x, y, z), r = canvas.getBoundingClientRect(); return [a + r.left, b + r.top] }
  function loseSoldiers(k) {
    if (k <= 0 || state === 'end') return
    n = Math.max(0, n - k); formation(); feel(k > 2 ? 'medium' : 'small', { stop: false }); hurtEl.classList.add('on'); setTimeout(() => hurtEl.classList.remove('on'), 110); sfx.play('bad')
    if (n <= 0) lose('Your squad was overrun.')
  }
  function lose(msg) { if (state === 'end') return; state = 'end'; sfx.play('lose'); feel('large', { flash: 'rgba(255,0,40,.35)', stop: false }); setTimeout(() => api.over(lvl, msg), RM ? 300 : 1300) }
  function win() {
    if (state === 'end') return
    state = 'end'; sfx.play('win'); confetti()
    bossActs.walk?.stop(); bossActs.attack?.stop(); bossActs.die?.reset().play()
    store.set('lvl:zombie', lvl + 1)
    const [sx, sy] = page(0, 4, bossZ); floatText(sx, sy, 'BOSS DOWN!', '#ffd23f', 48)
    setTimeout(() => api.level(lvl, `Boss defeated with ${n} soldier${n === 1 ? '' : 's'} left.`, () => api.restart(), n >= 20 ? 3 : n >= 8 ? 2 : 1), RM ? 300 : 1800)
  }
  function spawnHorde(h) { h.spawned = true; for (let i = 0; i < h.n; i++) zombies.push({ x: (Math.random() - 0.5) * (HALF * 2 - 1), z: -h.z - Math.random() * 7, hp: h.hp, ph: Math.random() * 8, flash: 0, sp: 0.8 + Math.random() * 0.5, alive: true }) }

  function fire() {
    if (!squad.length) return
    const shooters = Math.min(squad.length, 12), per = (stat.dmg * Math.max(1, n)) / Math.max(1, shooters)
    let tx = null, best = 16
    for (const z of zombies) if (z.alive && z.z < hz && hz - z.z < 13) { const dd = hz - z.z + Math.abs(z.x - hx) * 0.4; if (dd < best) { best = dd; tx = z.x } }
    for (let k = 0; k < shooters; k++) {
      if (bullets.length >= MAXB) break
      const u = squad[(k * 7) % squad.length]
      const x0 = hx + u.x, z0 = hz + u.z - 0.5
      bullets.push({ x: x0, y: 1.0, z: z0, life: 0.9, dmg: per, tx: tx === null ? null : tx + (x0 - hx) * 0.3 })
      if (!RM && k < 4) { const f = new THREE.Mesh(flashGeo, flashM); f.position.set(x0, 1.0, z0 - 0.2); scene.add(f); flashes.push({ m: f, t: 0 }) }
    }
    sfx.play('pop')
  }

  function step(dt) {
    time += dt
    hx += (thx - hx) * Math.min(1, dt * 10)
    squad.forEach((u) => { u.x += (u.tx - u.x) * Math.min(1, dt * 8); u.z += (u.tz - u.z) * Math.min(1, dt * 8); if (u.s < 1) u.s = Math.min(1, u.s + dt * 4) })
    if (state !== 'run' && state !== 'boss') return
    if (state === 'run') { hz -= SPD * dt; if (-hz >= END - 17) { state = 'boss'; bossOn = true; bossBox.classList.add('on'); bossActs.taunt?.stop(); bossActs.walk?.reset().play(); sfx.play('clash') } }
    barFill.style.width = Math.min(100, (-hz / (END - 17)) * 100) + '%'
    fireT -= dt
    if (fireT <= 0) { fire(); fireT = 1 / stat.rate }
    for (const h of hordes) if (!h.spawned && h.z + hz < 36) spawnHorde(h)
    // tracers
    for (let i = bullets.length - 1; i >= 0; i--) {
      const b = bullets[i]; b.z -= 44 * dt; b.life -= dt; if (b.tx !== null) b.x += (b.tx - b.x) * Math.min(1, dt * 6)
      let hit = false
      for (const gt of gates) { if (gt.passed || gt.op === '×' || Math.abs(b.z + gt.z) > 0.5 || Math.abs(b.x - gt.x) > gt.w / 2) continue
        hit = true; gt.prog = (gt.prog || 0) + 1; if (gt.prog >= 2) { gt.prog = 0; gt.v += 1; drawGate(gt); gt.face.scale.y = 2.0 } shatter(b.x, 1.2, b.z, gt.v > 0 ? '#9fd4ff' : '#ff9aa5', 1, 0.4); break }
      if (!hit) for (const w of walls) { if (w.dead || Math.abs(b.z + w.z) > 0.6 || Math.abs(b.x - w.x) > w.w / 2) continue
        hit = true; w.hp -= b.dmg; w.g.position.x = w.x + (Math.random() - 0.5) * 0.08; shatter(b.x, 0.9, b.z + 0.5, '#2a2a2e', 1, 0.6)
        if (w.hp <= 0) { w.dead = true; shatter(w.x, 0.8, -w.z, '#202024', 34, 1.5); scene.remove(w.g); feel('medium'); sfx.play('clear') } else drawHp(w)
        break }
      if (!hit) for (const z of zombies) { if (!z.alive || Math.abs(b.z - z.z) > 0.5 || Math.abs(b.x - z.x) > 0.6) continue
        hit = true; z.hp -= b.dmg; z.flash = 0.1
        if (z.hp <= 0) { z.alive = false; shatter(z.x, 0.8, z.z, '#e8e2d0', 7, 1); shatter(z.x, 0.6, z.z, '#8a2a2a', 4, 0.8) }
        break }
      if (!hit && boss && bossOn && Math.abs(b.z - bossZ) < 1.2 && Math.abs(b.x) < 2) { hit = true; bHp -= b.dmg; bossFill.style.width = Math.max(0, (bHp / bossHp) * 100) + '%'; shatter(b.x, 2 + Math.random() * 2, bossZ + 1, '#ffd36b', 1, 0.6); if (bHp <= 0) { shatter(0, 2, bossZ, '#e8e2d0', 70, 2); feel('large'); win() } }
      if (hit || b.life <= 0) bullets.splice(i, 1)
    }
    if (state === 'end') return
    // run through gates / barricades / pads
    const hw = halfW()
    for (const gt of gates) if (!gt.passed && -gt.z >= hz - 0.2) {
      gt.passed = true
      if (Math.abs(hx - gt.x) < gt.w / 2) {
        const before = n; n = gt.op === '×' ? n * gt.v : Math.max(0, n + gt.v); formation()
        const [sx, sy] = page(hx, 2.4, hz); floatText(sx, sy, (gt.op === '×' ? '×' : gt.v > 0 ? '+' : '') + gt.v, n >= before ? '#5dff8a' : '#ff5a6e', 42)
        sfx.play(n >= before ? 'gate' : 'bad'); feel(n >= before ? 'small' : 'medium', { stop: false }); gt.g.visible = false; shatter(gt.x, 1.2, -gt.z, n >= before ? '#5aa8ff' : '#ff5a6e', 24, 1.1)
        if (n <= 0) lose('Your squad was wiped out by a bad gate.')
      }
    }
    for (const w of walls) if (!w.dead && Math.abs(-w.z - hz) < 0.8 && Math.abs(hx - w.x) < w.w / 2 + hw - 0.2) { w.dead = true; scene.remove(w.g); shatter(w.x, 0.8, -w.z, '#202024', 34, 1.5); loseSoldiers(Math.ceil(w.hp / 15)) }
    for (const p of pads) if (!p.taken && Math.abs(-p.z - hz) < 1 && Math.abs(hx - p.x) < 1.1 + hw * 0.5) { p.taken = true; feel('small'); stat[p.type] += 1; statUI(p.type); const [sx, sy] = page(p.x, 2.5, -p.z); floatText(sx, sy, p.type === 'dmg' ? 'DAMAGE UP!' : 'FIRE RATE UP!', '#ffe36b', 34); sfx.play('combo'); shatter(p.x, 0.5, -p.z, '#ffd23f', 26, 1.2); scene.remove(p.g) }
    // zombies close in
    for (const z of zombies) {
      if (!z.alive) continue
      const dz = hz - z.z, dx = hx - z.x, d = Math.hypot(dx, dz)
      if (dz > -1 && d < 30) { z.z += (dz / Math.max(0.01, d)) * z.sp * dt * 0.9; z.x += (dx / Math.max(0.01, d)) * z.sp * dt * 0.7 }
      z.flash = Math.max(0, z.flash - dt)
      if (Math.abs(dx) < hw - 0.1 && dz > -0.2 && dz < 0.5) { z.alive = false; shatter(z.x, 0.8, z.z, '#e8e2d0', 7, 1); loseSoldiers(1) }
      if (z.z > hz + 5) z.alive = false
    }
    if (bossOn && boss && state === 'boss') { bossZ += 1.1 * dt; boss.position.z = bossZ; if (bossZ > hz - 2.6) { bossActs.walk?.stop(); bossActs.attack?.play(); lose('The boss crushed your squad.') } }
  }

  function draw(dt) {
    if (squadKind) {
      squadKind.n.fill(0)
      squad.forEach((u) => { const f = state === 'ready' ? 0 : Math.floor(time * 13 + u.ph) % 8, m = squadKind.meshes[f], i = squadKind.n[f]++; const sc = u.s < 1 ? (u.s < 0.6 ? u.s * 1.9 : 1.14 - (u.s - 0.6) * 0.35) : 1; ee.set(0, Math.PI, 0); qq.setFromEuler(ee); vv.set(hx + u.x, 0, hz + u.z); ss.set(sc, sc, sc); mm.compose(vv, qq, ss); m.setMatrixAt(i, mm) })
      squadKind.meshes.forEach((m, f) => { m.count = squadKind.n[f]; m.instanceMatrix.needsUpdate = true })
    }
    if (zKind) {
      zKind.n.fill(0)
      for (const z of zombies) {
        if (!z.alive || Math.abs(z.z - hz) > 48) continue
        const f = Math.floor(time * 8 + z.ph) % 8, m = zKind.meshes[f], i = zKind.n[f]++
        if (i >= 160) continue
        ee.set(0, Math.atan2(hx - z.x, hz - z.z), 0); qq.setFromEuler(ee); vv.set(z.x, 0, z.z); ss.set(1, 1, 1); mm.compose(vv, qq, ss); m.setMatrixAt(i, mm); m.setColorAt(i, tc.set(z.flash > 0 ? '#ff4040' : '#ffffff'))
      }
      zKind.meshes.forEach((m, f) => { m.count = Math.min(160, zKind.n[f]); m.instanceMatrix.needsUpdate = true; if (m.instanceColor) m.instanceColor.needsUpdate = true })
    }
    let k = 0
    for (const b of bullets) { vv.set(b.x, b.y, b.z); qq.identity(); ss.set(1, 1, 1 + (0.9 - b.life) * 0.5); mm.compose(vv, qq, ss); tracer.setMatrixAt(k++, mm) }
    tracer.count = k; tracer.instanceMatrix.needsUpdate = true
    for (let i = flashes.length - 1; i >= 0; i--) { const f = flashes[i]; f.t += dt; f.m.scale.setScalar(1 + f.t * 8); if (f.t > 0.06) { scene.remove(f.m); flashes.splice(i, 1) } }
    for (const gt of gates) if (gt.face.scale.y > 1.7) gt.face.scale.y = Math.max(1.7, gt.face.scale.y - dt * 3)
    for (const p of pads) if (!p.taken) p.ring.scale.setScalar(1 + Math.sin(time * 5) * 0.08)
    // squad counter bubble
    const [sx, sy, sz] = screen(hx, 2.3, hz - 0.3)
    if (sz < 1) { tagEl.textContent = String(n); tagEl.style.transform = `translate(${sx - tagEl.offsetWidth / 2}px,${sy - tagEl.offsetHeight}px)` }
  }

  /* ---- input ---- */
  function begin() { if (state !== 'ready') return; state = 'run'; goEl.remove(); sfx.play('whoosh') }
  const lim = () => Math.max(0.3, HALF - halfW() - 0.1)
  function onDown(e) { drag = { x: e.clientX, h: thx }; try { canvas.setPointerCapture(e.pointerId) } catch {} begin() }
  function onMove(e) { if (!drag) return; const L = lim(); thx = Math.max(-L, Math.min(L, drag.h + ((e.clientX - drag.x) / (W * 0.5)) * HALF)) }
  const onUp = () => (drag = null)
  canvas.addEventListener('pointerdown', onDown); canvas.addEventListener('pointermove', onMove); canvas.addEventListener('pointerup', onUp); canvas.addEventListener('pointercancel', onUp)

  /* ---- loop ---- */
  let W = 1, H = 1
  function layout() { W = wrap.clientWidth || 1; H = wrap.clientHeight || 1; renderer.setSize(W, H, false); composer?.setSize(W, H); bloom?.resolution.set(W / 2, H / 2); camera.aspect = W / H; camera.fov = W / H < 0.6 ? 60 : 50; camera.updateProjectionMatrix() }
  const ro = new ResizeObserver(layout); ro.observe(wrap); layout()
  const camPos = new THREE.Vector3(0, 9, 8), look = new THREE.Vector3(), cv = new THREE.Vector3()
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000) * timeScale(); last = now
    step(dt); bossMixer?.update(dt); draw(dt); stepShards(dt)
    const depth = Math.ceil(Math.min(n, MAXS) / PER_ROW) * SP
    const extra = state === 'boss' || (state === 'end' && bossOn) ? 3 : 0
    camPos.lerp(cv.set(hx * 0.3, 8.5 + extra + depth * 0.3, hz + 7.5 + depth * 0.6 + extra * 0.6), Math.min(1, dt * 5))
    camera.position.copy(camPos)
    const sh = shaker.sample(); camera.position.x += sh.x; camera.position.y += sh.y
    look.set(hx * 0.2, 0, hz - 8 - extra); camera.lookAt(look); camera.rotation.z += sh.roll
    sun.position.set(hx + 6, 16, hz + 5); sun.target.position.set(hx, 0, hz - 5)
    if (composer) composer.render(); else renderer.render(scene, camera)
    raf = requestAnimationFrame(frame)
  }
  raf = requestAnimationFrame(frame)
  api.score(lvl); statUI()

  let alive = true
  loadAssets().then(({ hero, zombie, boss: b, city }) => {
    if (!alive) return
    squadKind = bakeSoldier(hero)
    zKind = bakeZombie(zombie)
    setupBoss({ scene: SkeletonUtils.clone(b.scene), animations: b.animations })
    wrecks(city)
    formation(); squad.forEach((u) => { u.x = u.tx; u.z = u.tz })
    state = 'ready'
    goEl.innerHTML = '<b>DRAG TO MOVE</b>your squad fires by itself'
    if (new URLSearchParams(location.search).has('debug')) window.__zr = { get n() { return n }, set n(v) { n = v; formation() }, begin, stat }
  }).catch((e) => { console.error(e); goEl.innerHTML = '<b>OFFLINE?</b>could not load – tap restart' })

  return {
    key(k) { const L = lim(); if (k === 'ArrowLeft' || k === 'a') thx = Math.max(-L, thx - 1.4); if (k === 'ArrowRight' || k === 'd') thx = Math.min(L, thx + 1.4); begin() },
    stop() {
      useShaker(null); alive = false; cancelAnimationFrame(raf); ro.disconnect()
      canvas.removeEventListener('pointerdown', onDown); canvas.removeEventListener('pointermove', onMove); canvas.removeEventListener('pointerup', onUp); canvas.removeEventListener('pointercancel', onUp)
      geos.forEach((g) => g.dispose()); mats.forEach((m) => m.dispose()); texs.forEach((t) => t.dispose()); envRT.dispose(); composer?.dispose(); renderer.dispose(); wrap.remove()
    },
  }
}
