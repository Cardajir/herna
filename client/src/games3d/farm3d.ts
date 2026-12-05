// @ts-nocheck
/* Farm Rush: idle "pick up, carry, sell" game in the style of the farm-stand ads.
   Walk with a virtual joystick, crates stack on your back, customers buy at the stall,
   collect the cash and spend it on the pads to unlock new fields, helpers and upgrades. */
import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
import { MeshoptDecoder } from 'three/examples/jsm/libs/meshopt_decoder.module.js'
import * as SkeletonUtils from 'three/examples/jsm/utils/SkeletonUtils.js'
import { sfx } from '../audio'
import { effectiveQuality } from '../meta'
import { store } from '../storage'
import { floatText, confetti } from '../classic/engine'
import { bakeMeshes } from './crowd3d'

const RM = matchMedia('(prefers-reduced-motion: reduce)').matches
let assetsP = null
function loadAssets() {
  if (assetsP) return assetsP
  const l = new GLTFLoader().setMeshoptDecoder(MeshoptDecoder), base = import.meta.env.BASE_URL + 'models/kk/'
  const get = (f) => new Promise((res, rej) => l.load(base + f, res, undefined, rej))
  assetsP = Promise.all([get('farmer.glb'), get('farm.glb')]).then(([farmer, farm]) => ({ farmer, farm }))
  assetsP.catch(() => (assetsP = null))
  return assetsP
}
// farm.glb scene order
const S = { crateT: 0, crateC: 1, crateP: 2, tomato: 3, carrot: 4, potato: 5, table: 6, crate: 7, windmill: 8, market: 9, well: 10, trees: 11, tree: 12, treesB: 13 }
const HIDE = /Knife|Crossbow|Throwable/

const CSS = `
.fr{position:absolute;inset:0;touch-action:none;overflow:hidden;user-select:none;-webkit-user-select:none}
.fr canvas{width:100%;height:100%;display:block;touch-action:none}
.fr .cash{position:absolute;left:50%;top:12px;transform:translateX(-50%);display:flex;align-items:center;gap:8px;padding:5px 16px 5px 6px;border-radius:999px;background:rgba(26,20,64,.55);border:3px solid #fff;pointer-events:none;box-shadow:0 4px 0 rgba(0,0,0,.2)}
.fr .cash i{width:38px;height:24px;border-radius:5px;background:linear-gradient(#7ee35a,#2fae3f);border:2px solid #1d6b2a;position:relative}
.fr .cash i:after{content:"$";position:absolute;inset:0;display:grid;place-items:center;font:400 16px "Lilita One",sans-serif;color:#1d6b2a}
.fr .cash b{font:400 26px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:5px #1a1440;paint-order:stroke fill;min-width:40px}
.fr .cash.bump{animation:frb .3s cubic-bezier(.3,1.7,.5,1)}
@keyframes frb{40%{transform:translateX(-50%) scale(1.15)}}
.fr .joy{position:absolute;width:120px;height:120px;margin:-60px 0 0 -60px;border-radius:50%;background:rgba(255,255,255,.18);border:4px solid rgba(255,255,255,.7);pointer-events:none;display:none}
.fr .joy i{position:absolute;left:50%;top:50%;width:52px;height:52px;margin:-26px 0 0 -26px;border-radius:50%;background:#fff;box-shadow:0 4px 0 rgba(0,0,0,.2)}
.fr .frgo{position:absolute;left:0;right:0;bottom:16%;text-align:center;pointer-events:none;font:400 22px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:6px #1a1440;paint-order:stroke fill;animation:frbo 1.1s ease-in-out infinite}
.fr .frgo b{display:block;font-size:40px;color:#ffd23f}
@keyframes frbo{50%{transform:translateY(-8px) scale(1.05)}}
.fr .max{position:absolute;left:0;top:0;pointer-events:none;font:400 18px/1 "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #b3122e;paint-order:stroke fill;display:none;will-change:transform}
.fr .prog{position:absolute;left:22%;right:22%;top:62px;pointer-events:none;text-align:center}
.fr .prog p{margin:0 0 3px;font:400 14px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill}
.fr .prog div{height:12px;border-radius:99px;background:rgba(26,20,64,.5);border:3px solid #fff;overflow:hidden}
.fr .prog i{display:block;height:100%;width:0;background:linear-gradient(#ffe36b,#ffb300);transition:width .4s}
.fr .goal{position:absolute;left:10px;right:10px;bottom:calc(10px + env(safe-area-inset-bottom));text-align:center;pointer-events:none;font:400 15px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill}
`

export function mountFarm3D(stage, api) {
  const lvl = store.get('lvl:farm', 1)
  const q = effectiveQuality(), hi = q !== 'low'
  if (!document.getElementById('frcss')) { const s = document.createElement('style'); s.id = 'frcss'; s.textContent = CSS; document.head.append(s) }
  const wrap = document.createElement('div'); wrap.className = 'fr'
  wrap.innerHTML = `<canvas></canvas><div class="cash"><i></i><b>0</b></div><div class="joy"><i></i></div><div class="max">MAX</div><div class="goal"></div><div class="prog"><p></p><div><i></i></div></div><div class="frgo"><b>LOADING…</b>opening the farm</div>`
  stage.append(wrap)
  const $ = (s) => wrap.querySelector(s)
  const canvas = $('canvas'), goEl = $('.frgo'), cashEl = $('.cash'), cashB = $('.cash b'), joyEl = $('.joy'), knob = $('.joy i'), maxEl = $('.max'), goalEl = $('.goal')

  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' })
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, q === 'high' ? 2 : 1.4))
  renderer.outputColorSpace = THREE.SRGBColorSpace
  renderer.toneMapping = THREE.NeutralToneMapping ?? THREE.ACESFilmicToneMapping
  renderer.toneMappingExposure = 0.95
  renderer.shadowMap.enabled = hi; renderer.shadowMap.type = THREE.PCFSoftShadowMap
  const scene = new THREE.Scene()
  scene.background = new THREE.Color('#8fcf6a')
  const pmrem = new THREE.PMREMGenerator(renderer), envRT = pmrem.fromScene(new RoomEnvironment(), 0.04)
  scene.environment = envRT.texture; scene.environmentIntensity = 0.3; pmrem.dispose()
  scene.add(new THREE.HemisphereLight(0xfff6e6, 0x6f8a50, 1.1))
  const sun = new THREE.DirectionalLight(0xfff0d8, 2.2)
  sun.castShadow = hi; sun.shadow.mapSize.set(1024, 1024)
  Object.assign(sun.shadow.camera, { left: -14, right: 14, top: 14, bottom: -14, near: 1, far: 60 }); sun.shadow.bias = -0.0005; sun.shadow.radius = 3
  scene.add(sun, sun.target)
  const camera = new THREE.PerspectiveCamera(45, 1, 0.1, 200)

  const geos = [], mats = [], texs = []
  const G = (g) => (geos.push(g), g), M = (m) => (mats.push(m), m), T = (t) => (texs.push(t), t)
  const mm = new THREE.Matrix4(), qq = new THREE.Quaternion(), vv = new THREE.Vector3(), ss = new THREE.Vector3(), ee = new THREE.Euler(), tc = new THREE.Color()

  /* ---- economy ---- */
  const mult = Math.pow(1.6, lvl - 1), pay = 1 + (lvl - 1) * 0.5
  const KINDS = [
    { id: 'tomato', price: Math.round(4 * pay), grow: 1.5, model: S.tomato, crate: S.crateT, x: -4.3 },
    { id: 'carrot', price: Math.round(6 * pay), grow: 2.0, model: S.carrot, crate: S.crateC, x: 0 },
    { id: 'potato', price: Math.round(9 * pay), grow: 2.6, model: S.potato, crate: S.crateP, x: 4.3 },
  ]
  const FIELD_Z = -6.3, PILE_Z = -3.6
  const TILES = [
    { id: 'carrot', cost: 30, icon: '🥕', label: 'Carrots', x: 0, z: PILE_Z },
    { id: 'bag', cost: 50, icon: '🎒', label: 'Carry +5', x: -4.6, z: -0.6 },
    { id: 'stall', cost: 80, icon: '🛒', label: '2nd stall', x: 4.8, z: 1.0 },
    { id: 'speed', cost: 110, icon: '⚡', label: 'Grow faster', x: -4.6, z: 1.8 },
    { id: 'helper', cost: 160, icon: '🧑‍🌾', label: 'Farmhand', x: 4.8, z: -1.0 },
    { id: 'potato', cost: 220, icon: '🥔', label: 'Potatoes', x: 4.3, z: PILE_Z },
    { id: 'cashier', cost: 280, icon: '💰', label: 'Cashier', x: -4.6, z: 1.8 },
    { id: 'ads', cost: 350, icon: '📣', label: 'Advertising', x: 0, z: -0.4 },
    { id: 'helper2', cost: 430, icon: '🧑‍🌾', label: 'Farmhand', x: 4.8, z: 1.0 },
    { id: 'boots', cost: 520, icon: '👟', label: 'Run faster', x: -4.6, z: -0.6 },
    { id: 'premium', cost: 650, icon: '⭐', label: 'Premium x2', x: 0, z: -0.4 },
  ]
  TILES.forEach((t) => (t.cost = Math.round(t.cost * mult)))
  const save = store.get('farm:save', null)
  const restored = save && save.lvl === lvl
  let cash = restored ? save.cash : 0, earned = restored ? save.earned || 0 : 0
  const bought = new Set(restored ? save.bought : [])
  const has = (id) => bought.has(id)
  const cap = () => (has('bag') ? 10 : 5)
  const growMul = () => (has('speed') ? 0.55 : 1)
  const speed = () => (has('boots') ? 5.6 : 4.3)
  const priceOf = (k) => KINDS[k].price * (has('premium') ? 2 : 1)
  const lanes = () => (has('stall') ? 2 : 1)
  const tableCap = () => (has('stall') ? 48 : 24)

  /* ---- ground ---- */
  function paint(w, h, base, fn) { const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'); g.fillStyle = base; g.fillRect(0, 0, w, h); fn?.(g, w, h); const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4; return t }
  const speckle = (g, w, h, n, a, b) => { for (let i = 0; i < n; i++) { g.fillStyle = Math.random() < 0.5 ? a : b; g.fillRect(Math.random() * w, Math.random() * h, 2 + Math.random() * 2, 2 + Math.random() * 2) } }
  const grassTex = paint(256, 256, '#86c95e', (g, w, h) => { for (let i = 0; i < 60; i++) { const x = Math.random() * w, y = Math.random() * h, r = 20 + Math.random() * 40, gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, Math.random() < 0.5 ? 'rgba(160,220,110,.5)' : 'rgba(90,160,60,.4)'); gr.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = gr; g.fillRect(x - r, y - r, r * 2, r * 2) } speckle(g, w, h, 900, 'rgba(200,240,150,.35)', 'rgba(60,120,40,.25)') })
  grassTex.repeat.set(14, 14)
  const grass = new THREE.Mesh(G(new THREE.PlaneGeometry(120, 120)), M(new THREE.MeshStandardMaterial({ map: grassTex, roughness: 1 })))
  grass.rotation.x = -Math.PI / 2; grass.position.y = -0.02; grass.receiveShadow = true; scene.add(grass)
  const YX = 7.2, YZ0 = -8.8, YZ1 = 4
  const dirtTex = paint(256, 256, '#e9c48d', (g, w, h) => speckle(g, w, h, 1400, 'rgba(255,240,210,.45)', 'rgba(170,120,70,.25)'))
  dirtTex.repeat.set(4, 4)
  const yard = new THREE.Mesh(G(new RoundedBoxGeometry(YX * 2, 0.06, YZ1 - YZ0, 3, 0.03)), M(new THREE.MeshStandardMaterial({ map: dirtTex, roughness: 1 })))
  yard.position.set(0, 0, (YZ0 + YZ1) / 2); yard.receiveShadow = true; scene.add(yard)
  // fence (gap where the stall sits)
  {
    const wood = M(new THREE.MeshStandardMaterial({ color: 0x9a5e34, roughness: 0.8 }))
    const posts = [], rails = []
    const addLine = (x0, z0, x1, z1) => { const len = Math.hypot(x1 - x0, z1 - z0), n = Math.max(1, Math.round(len / 1.4)); for (let i = 0; i <= n; i++) posts.push([x0 + ((x1 - x0) * i) / n, z0 + ((z1 - z0) * i) / n]); rails.push([x0, z0, x1, z1, len]) }
    addLine(-YX, YZ0, YX, YZ0); addLine(-YX, YZ0, -YX, YZ1); addLine(YX, YZ0, YX, YZ1); addLine(-YX, YZ1, 0.5, YZ1); addLine(6.6, YZ1, YX, YZ1)
    const pm = new THREE.InstancedMesh(G(new RoundedBoxGeometry(0.2, 0.9, 0.2, 1, 0.05)), wood, posts.length)
    posts.forEach(([x, z], i) => { mm.makeTranslation(x, 0.45, z); pm.setMatrixAt(i, mm) }); pm.castShadow = hi; scene.add(pm)
    const rg = G(new RoundedBoxGeometry(1, 0.13, 0.09, 1, 0.03))
    for (const [x0, z0, x1, z1, len] of rails) for (const y of [0.38, 0.7]) { const r = new THREE.Mesh(rg, wood); r.scale.x = len; r.position.set((x0 + x1) / 2, y, (z0 + z1) / 2); r.rotation.y = -Math.atan2(z1 - z0, x1 - x0); r.castShadow = hi; scene.add(r) }
  }
  // field plots
  const soilTex = paint(128, 256, '#7a4a2a', (g, w, h) => { for (let y = 0; y < h; y += 32) { g.fillStyle = 'rgba(0,0,0,.18)'; g.fillRect(0, y + 20, w, 10); g.fillStyle = 'rgba(255,220,180,.08)'; g.fillRect(0, y + 4, w, 8) } speckle(g, w, h, 300, 'rgba(255,220,180,.15)', 'rgba(0,0,0,.15)') })
  soilTex.repeat.set(1, 1)
  const soilM = M(new THREE.MeshStandardMaterial({ map: soilTex, roughness: 1 }))
  const plotGeo = G(new RoundedBoxGeometry(3.6, 0.16, 3.6, 2, 0.06))
  for (const k of KINDS) { const p = new THREE.Mesh(plotGeo, soilM); p.position.set(k.x, 0.06, FIELD_Z); p.receiveShadow = true; scene.add(p) }

  /* ---- pads (purchase tiles) ---- */
  const padGeo = G(new THREE.PlaneGeometry(2.2, 2.2))
  function drawPad(t) {
    const c = t.c, g = c.getContext('2d'), W = c.width, r = 46
    g.clearRect(0, 0, W, W)
    const rr = (x, y, w, h, rad) => { g.beginPath(); g.roundRect(x, y, w, h, rad) }
    rr(10, 10, W - 20, W - 20, r); g.fillStyle = 'rgba(255,248,230,.95)'; g.fill()
    const f = 1 - t.left / t.cost
    if (f > 0) { g.save(); rr(10, 10, W - 20, W - 20, r); g.clip(); g.fillStyle = 'rgba(94,214,92,.85)'; g.fillRect(10, W - 10 - (W - 20) * f, W - 20, (W - 20) * f); g.restore() }
    g.setLineDash([26, 16]); g.lineWidth = 12; g.strokeStyle = '#fff'; rr(16, 16, W - 32, W - 32, r - 6); g.stroke(); g.setLineDash([])
    g.textAlign = 'center'; g.textBaseline = 'middle'
    g.font = `${W * 0.3}px "Apple Color Emoji","Segoe UI Emoji","Noto Color Emoji",sans-serif`; g.fillText(t.icon, W / 2, W * 0.36)
    g.font = `${W * 0.12}px "Lilita One",sans-serif`; g.lineJoin = 'round'; g.lineWidth = 10; g.strokeStyle = '#5a3a1a'; g.strokeText(t.label, W / 2, W * 0.6); g.fillStyle = '#fff'; g.fillText(t.label, W / 2, W * 0.6)
    g.font = `${W * 0.17}px "Lilita One",sans-serif`; g.lineWidth = 12; g.strokeStyle = '#1d6b2a'; const s = '$' + Math.ceil(t.left); g.strokeText(s, W / 2, W * 0.8); g.fillStyle = '#b6ff8a'; g.fillText(s, W / 2, W * 0.8)
    t.tex.needsUpdate = true
  }
  for (const t of TILES) {
    t.left = restored && save.partial?.[t.id] ? save.partial[t.id] : t.cost
    t.c = document.createElement('canvas'); t.c.width = t.c.height = 256
    t.tex = T(new THREE.CanvasTexture(t.c)); t.tex.colorSpace = THREE.SRGBColorSpace; t.tex.anisotropy = 4
    t.m = new THREE.Mesh(padGeo, M(new THREE.MeshBasicMaterial({ map: t.tex, transparent: true, depthWrite: false })))
    t.m.rotation.x = -Math.PI / 2; t.m.position.set(t.x, 0.06, t.z); t.m.visible = false; t.m.renderOrder = 2; scene.add(t.m)
    drawPad(t)
  }
  const visibleTiles = () => { const out = []; for (const t of TILES) { if (has(t.id)) continue; out.push(t); if (out.length >= 2) break } return out }

  /* ---- instanced pools ---- */
  let crateKinds = null, billMesh = null
  const crates = [] // {k, slot info, pos, from, t}
  const BILL_MAX = 140
  const bills = [] // flying bills
  const pileBills = { n: 0, amount: 0 }

  /* ---- characters ---- */
  let cashier = null, farmerG = null, custKinds = [], player = null, helpers = [], customers = []
  function recolor(map, hue) {
    const img = map.image, w = img.width, h = img.height, c = document.createElement('canvas'); c.width = w; c.height = h
    const g = c.getContext('2d'); g.drawImage(img, 0, 0); const d = g.getImageData(0, 0, w, h), a = d.data
    for (let i = 0; i < a.length; i += 4) {
      const r = a[i] / 255, gg = a[i + 1] / 255, b = a[i + 2] / 255, mx = Math.max(r, gg, b), mn = Math.min(r, gg, b), l = (mx + mn) / 2, dd = mx - mn
      if (dd < 0.08) continue
      const s = dd / (1 - Math.abs(2 * l - 1))
      let hh = mx === r ? ((gg - b) / dd) % 6 : mx === gg ? (b - r) / dd + 2 : (r - gg) / dd + 4; hh *= 60; if (hh < 0) hh += 360
      if (hh < 70 || hh > 175 || s < 0.15) continue
      tc.setHSL(hue / 360, Math.min(1, s * 1.05), l); a[i] = tc.r * 255; a[i + 1] = tc.g * 255; a[i + 2] = tc.b * 255
    }
    g.putImageData(d, 0, 0)
    const t = T(new THREE.CanvasTexture(c)); t.flipY = map.flipY; t.colorSpace = THREE.SRGBColorSpace; t.wrapS = map.wrapS; t.wrapT = map.wrapT; t.magFilter = map.magFilter; t.minFilter = map.minFilter
    return t
  }
  function makeAnimated(hue) {
    const root = SkeletonUtils.clone(farmerG.scene)
    let map = null
    root.traverse((o) => { if (HIDE.test(o.name)) o.visible = false; if (o.isMesh) { o.castShadow = hi; if (hue != null) { map = map || recolor(o.material.map, hue); o.material = M(o.material.clone()); o.material.map = map } } })
    const bb = new THREE.Box3().setFromObject(root); root.scale.setScalar(1.35 / (bb.max.y - bb.min.y))
    const wrapG = new THREE.Group(); wrapG.add(root); scene.add(wrapG)
    const mixer = new THREE.AnimationMixer(root), clip = (n) => THREE.AnimationClip.findByName(farmerG.animations, n)
    const acts = { idle: mixer.clipAction(clip('Idle')), run: mixer.clipAction(clip('Running_A')), cheer: mixer.clipAction(clip('Cheer')) }
    acts.idle.play()
    return { g: wrapG, mixer, acts, cur: 'idle', x: 0, z: 0, yaw: 0, stack: [], lx: 0, lz: 0, vx: 0, vz: 0 }
  }
  function setAct(ch, name) { if (ch.cur === name) return; const a = ch.acts[name], b = ch.acts[ch.cur]; a.reset().play(); a.crossFadeFrom(b, 0.15, false); ch.cur = name }
  function bakeCustomers() {
    const gl = { scene: SkeletonUtils.clone(farmerG.scene), animations: farmerG.animations }
    const clip = (n) => THREE.AnimationClip.findByName(gl.animations, n)
    const mixer = new THREE.AnimationMixer(gl.scene), keep = (n) => !HIDE.test(n)
    const frames = []
    let map = null
    const walk = mixer.clipAction(clip('Walking_A')); walk.play(); walk.paused = true
    for (let i = 0; i < 8; i++) { walk.time = (i / 8) * clip('Walking_A').duration; mixer.update(0); const b = bakeMeshes(gl.scene, keep); map = map || b.map; frames.push(b.geo) }
    walk.stop(); const idle = mixer.clipAction(clip('Idle')); idle.play(); idle.paused = true; idle.time = 0.3; mixer.update(0); frames.push(bakeMeshes(gl.scene, keep).geo)
    frames[0].computeBoundingBox(); const bb = frames[0].boundingBox, sc = 1.3 / (bb.max.y - bb.min.y)
    frames.forEach((g) => { G(g); g.translate(0, -bb.min.y, 0); g.scale(sc, sc, sc) })
    custKinds = [215, 0, 45, 285].map((hue) => {
      const mat = M(new THREE.MeshStandardMaterial({ map: recolor(map, hue), roughness: 0.7 }))
      const meshes = frames.map((g) => { const m = new THREE.InstancedMesh(g, mat, 24); m.count = 0; m.castShadow = hi; m.frustumCulled = false; m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(m); return m })
      return { meshes, n: new Array(frames.length).fill(0) }
    })
  }

  /* ---- world from assets ---- */
  const fields = KINDS.map(() => ({ plants: null, n: 0, grow: 0, pile: [], on: false, pop: 0 }))
  let table = null
  const TABLE = { x: 2.2, z: 4.0 }, TABLE2 = { x: 5.05, z: 4.0 }, DROP = { x: 2.2, z: 2.3 }, DROP2 = { x: 5.05, z: 2.3 }, MONEY = { x: -0.6, z: 2.6 }
  let decor = [], placeFn = null, table2 = null, billboard = null
  const tableStack = []
  function buildWorld(farm) {
    const sc = (i) => farm.scenes[i]
    const place = (i, x, z, s, ry = 0) => { const o = sc(i).clone(true); o.traverse((m) => { if (m.isMesh) { m.castShadow = hi; m.receiveShadow = true } }); o.scale.setScalar(s); o.position.set(x, 0, z); o.rotation.y = ry; scene.add(o); return o }
    placeFn = place
    table = place(S.table, TABLE.x, TABLE.z, 0.95)
    decor = [place(S.crate, 4.4, 4.0, 0.42, 0.3), place(S.crate, 5.3, 4.1, 0.42, -0.2), place(S.crate, 4.8, 3.95, 0.42, 0.1)]; decor[2].position.y = 0.34
    place(S.windmill, -10, -4.5, 5.5, 0.6); place(S.market, 10.5, 1, 4.5, -1.2); place(S.well, -9.5, 2.5, 3)
    for (const [x, z, s, i] of [[-11, -12, 4, S.trees], [-4, -13, 4.5, S.treesB], [5, -13, 4, S.trees], [12, -8, 4, S.treesB], [-12, 6, 3.6, S.trees], [12, 9, 4, S.trees], [-9, 11, 3, S.tree], [10.5, -3, 2.6, S.tree]]) place(i, x, z, s, Math.random() * 6)
    // crates: baked instanced per kind
    crateKinds = KINDS.map((k) => { const b = bakeMeshes(sc(k.crate)); G(b.geo); const m = new THREE.InstancedMesh(b.geo, M(new THREE.MeshStandardMaterial({ map: b.map, roughness: 0.7 })), 120); m.count = 0; m.castShadow = hi; m.frustumCulled = false; m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(m); return { m, n: 0 } })
    // crops
    KINDS.forEach((k, ki) => {
      const b = bakeMeshes(sc(k.model)); G(b.geo)
      const m = new THREE.InstancedMesh(b.geo, M(new THREE.MeshStandardMaterial({ map: b.map, roughness: 0.6 })), 36); m.castShadow = hi; scene.add(m)
      const f = fields[ki]; f.plants = m; f.items = []
      for (let r = 0; r < 6; r++) for (let c = 0; c < 6; c++) f.items.push({ x: k.x - 1.4 + c * 0.56 + (Math.random() - 0.5) * 0.1, z: FIELD_Z - 1.4 + r * 0.56 + (Math.random() - 0.5) * 0.1, ry: Math.random() * 6.3, s: 0, ph: Math.random() * 6 })
      f.on = ki === 0 || has(k.id); if (f.on) f.items.forEach((it) => (it.s = 1))
    })
    // money bills
    const billTex = paint(128, 64, '#5fcf54', (g, w, h) => { g.strokeStyle = '#2e8a35'; g.lineWidth = 6; g.strokeRect(5, 5, w - 10, h - 10); g.fillStyle = '#2e8a35'; g.beginPath(); g.arc(w / 2, h / 2, 16, 0, 7); g.fill(); g.fillStyle = '#9ef08a'; g.font = '26px "Lilita One",sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('$', w / 2, h / 2 + 1) })
    billTex.wrapS = billTex.wrapT = THREE.ClampToEdgeWrapping
    const bm = [M(new THREE.MeshStandardMaterial({ color: 0x4fbf46, roughness: 0.6 }))]
    const top = M(new THREE.MeshStandardMaterial({ map: billTex, roughness: 0.6 }))
    billMesh = new THREE.InstancedMesh(G(new THREE.BoxGeometry(0.62, 0.07, 0.32)), [bm[0], bm[0], top, bm[0], bm[0], bm[0]], BILL_MAX + 60)
    billMesh.count = 0; billMesh.castShadow = hi; billMesh.frustumCulled = false; billMesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(billMesh)
  }

  /* ---- crate placement ---- */
  function pileSlot(ki, i) { const k = KINDS[ki], c = i % 4, l = (i / 4) | 0; return vv.set(k.x - 0.38 + (c % 2) * 0.76, 0.03 + l * 0.33, PILE_Z + 0.2 - ((c / 2) | 0) * 0.76).clone() }
  function backSlot(ch, i) { const fx = Math.sin(ch.yaw), fz = Math.cos(ch.yaw), f = i * i * 0.012; return new THREE.Vector3(ch.x - fx * 0.46 + ch.lx * f, 0.62 + i * 0.32, ch.z - fz * 0.46 + ch.lz * f) }
  function tableSlot(i) { const tb = i < 24 ? TABLE : TABLE2; i %= 24; const c = i % 8, l = (i / 8) | 0; return new THREE.Vector3(tb.x - 1.05 + (c % 4) * 0.7, 0.96 + l * 0.32, tb.z - 0.35 + ((c / 4) | 0) * 0.7) }
  function moveCrate(cr, where) { cr.from = cr.pos.clone(); cr.t = 0; cr.where = where }
  function cratePos(cr) {
    const w = cr.where
    if (w.type === 'pile') return pileSlot(w.ki, w.i)
    if (w.type === 'back') return backSlot(w.ch, w.i)
    if (w.type === 'table') return tableSlot(w.i)
    if (w.type === 'cust') return new THREE.Vector3(w.c.x, 1.4 + w.i * 0.32, w.c.z)
    return cr.pos
  }
  const crateYaw = (cr) => (cr.where.type === 'back' ? cr.where.ch.yaw : cr.where.type === 'cust' ? cr.where.c.yaw : 0)

  /* ---- money ---- */
  function addCash(v, x, z) {
    cash += v; earned += v; cashB.textContent = String(Math.floor(cash)); api.right(Math.floor(cash))
    cashEl.classList.remove('bump'); void cashEl.offsetWidth; cashEl.classList.add('bump')
  }
  function flyBill(from, to, onDone) { if (bills.length >= BILL_MAX) { onDone?.(); return } bills.push({ from: from.clone(), to, t: 0, done: onDone, r: Math.random() * 6 }) }

  /* ---- state ---- */
  let state = 'loading', time = 0, raf = 0, last = performance.now(), joy = null, jx = 0, jy = 0, spawnT = 1, pickT = 0, dropT = 0, payT = 0, saveT = 0, collectT = 0, finished = false
  const page = (x, y, z) => { const v = new THREE.Vector3(x, y, z).project(camera), r = canvas.getBoundingClientRect(); return [((v.x + 1) / 2) * W + r.left, ((1 - v.y) / 2) * H + r.top] }
  function QPOS(i) {
    const L = lanes()
    if (i < L) return [i === 0 ? TABLE.x : TABLE2.x, 5.4]
    const x = (L === 1 ? TABLE.x : TABLE2.x) + (i - L + 1) * 0.85
    return x <= 8.6 ? [x, 5.4] : [8.6, 5.4 + (x - 8.6)]
  }
  function spawnCustomer() { const v = (Math.random() * 4) | 0; const want = 1 + ((Math.random() * (1 + (has('stall') ? 1 : 0) + (has('ads') ? 2 : 0) + Math.min(2, lvl - 1))) | 0)
    customers.push({ v, want, got: 0, held: [], bought: 0, x: 9 + Math.random(), z: 9, yaw: Math.PI, q: customers.filter((c) => c.st !== 'leave').length, st: 'queue', wait: 0, ph: Math.random() * 8, moving: true }) }
  function walkTo(c, tx, tz, dt, sp = 2.4) { const dx = tx - c.x, dz = tz - c.z, d = Math.hypot(dx, dz); if (d < 0.05) { c.moving = false; return true } const s = Math.min(d, sp * dt); c.x += (dx / d) * s; c.z += (dz / d) * s; c.yaw = Math.atan2(dx, dz); c.moving = true; return false }

  function moveChar(ch, mx, mz, sp, dt) {
    const len = Math.hypot(mx, mz)
    if (len > 0.05) {
      ch.x += mx * sp * dt; ch.z += mz * sp * dt
      ch.x = Math.max(-YX + 0.5, Math.min(YX - 0.5, ch.x)); ch.z = Math.max(YZ0 + 0.5, Math.min(DROP.z + 0.25, ch.z))
      const target = Math.atan2(mx, mz); let d = target - ch.yaw; d = Math.atan2(Math.sin(d), Math.cos(d)); ch.yaw += d * Math.min(1, dt * 14)
      setAct(ch, 'run')
    } else setAct(ch, 'idle')
    ch.vx += (mx * sp - ch.vx) * Math.min(1, dt * 6); ch.vz += (mz * sp - ch.vz) * Math.min(1, dt * 6)
    // stack lean: spring towards opposite of velocity
    ch.lx += (-ch.vx * 0.5 - ch.lx) * Math.min(1, dt * 5); ch.lz += (-ch.vz * 0.5 - ch.lz) * Math.min(1, dt * 5)
    ch.g.position.set(ch.x, 0.03, ch.z); ch.g.rotation.y = ch.yaw
  }
  const near = (ch, p, r) => Math.hypot(ch.x - p.x, ch.z - p.z) < r
  function pickFromPiles(ch, max) {
    for (let ki = 0; ki < KINDS.length; ki++) {
      const f = fields[ki]; if (!f.on || !f.pile.length || ch.stack.length >= max) continue
      if (!near(ch, { x: KINDS[ki].x, z: PILE_Z }, 1.45)) continue
      const cr = f.pile.pop(); moveCrate(cr, { type: 'back', ch, i: ch.stack.length }); ch.stack.push(cr); return true
    }
    return false
  }
  function dropToTable(ch) {
    if (!ch.stack.length || tableStack.length >= tableCap() || !(near(ch, DROP, 1.5) || (has('stall') && near(ch, DROP2, 1.5)))) return false
    const cr = ch.stack.pop(); moveCrate(cr, { type: 'table', i: tableStack.length }); tableStack.push(cr); return true
  }

  function step(dt) {
    time += dt
    if (state !== 'play') return
    // grow
    KINDS.forEach((k, ki) => { const f = fields[ki]; if (!f.on) return; if (f.pile.length >= 8) { f.grow = 0; return } f.grow += dt; if (f.grow >= k.grow * growMul()) { f.grow = 0; const cr = { k: ki, pos: new THREE.Vector3(k.x + (Math.random() - 0.5), 0.3, FIELD_Z + 1.6), t: 0, s: 0 }; cr.from = cr.pos.clone(); cr.where = { type: 'pile', ki, i: f.pile.length }; f.pile.push(cr); crates.push(cr) } })
    // player
    const fwdX = -0.416, fwdZ = -0.909, rgX = -fwdZ, rgZ = fwdX
    const mx = rgX * jx - fwdX * jy, mz = rgZ * jx - fwdZ * jy
    moveChar(player, mx, mz, speed(), dt)
    pickT -= dt; if (pickT <= 0 && pickFromPiles(player, cap())) { pickT = 0.09; sfx.play('pop') }
    dropT -= dt; if (dropT <= 0 && dropToTable(player)) { dropT = 0.08; sfx.note(520 + tableStack.length * 20, 0.08, 0.025) }
    // collect money
    collectT -= dt
    if (pileBills.amount > 0 && (near(player, MONEY, 1.5) || has('cashier')) && collectT <= 0) {
      collectT = 0.05; const take = Math.min(pileBills.amount, Math.max(1, Math.ceil(pileBills.amount / 8)))
      pileBills.amount -= take; pileBills.n = Math.min(40, Math.ceil(pileBills.amount / 3))
      flyBill(new THREE.Vector3(MONEY.x, 0.4, MONEY.z), () => new THREE.Vector3(player.x, 1.2, player.z), () => addCash(take))
      sfx.note(880 + Math.random() * 200, 0.05, 0.02)
    }
    // pay pads
    payT -= dt
    for (const t of visibleTiles()) {
      if (!near(player, t, 1.05) || cash <= 0) continue
      const step = Math.min(cash, t.left, Math.max(1, Math.ceil((t.cost * dt) / 1.3)))
      cash -= step; t.left -= step; cashB.textContent = String(Math.floor(cash)); api.right(Math.floor(cash))
      if (payT <= 0) { payT = 0.06; flyBill(new THREE.Vector3(player.x, 1.2, player.z), () => new THREE.Vector3(t.x, 0.1, t.z)); sfx.note(600 + (1 - t.left / t.cost) * 500, 0.05, 0.02) }
      drawPad(t)
      if (t.left <= 0) unlock(t)
    }
    // helpers
    for (const h of helpers) {
      if (h.mode === 'collect') {
        const ok = (ki) => ki >= 0 && fields[ki].on && fields[ki].pile.length > 0
        if (!ok(h.tk)) { h.tk = -1; let bs = -1; fields.forEach((f, ki) => { if (!ok(ki)) return; const sc = f.pile.length * 10 - Math.hypot(KINDS[ki].x - h.x, PILE_Z - h.z); if (sc > bs) { bs = sc; h.tk = ki } }) }
        if (h.stack.length >= 4 || (h.tk < 0 && h.stack.length)) { h.mode = 'deliver'; h.tk = -1 }
        else if (h.tk >= 0) {
          const tx = KINDS[h.tk].x + h.off * 0.5, tz = PILE_Z + 0.75, dx = tx - h.x, dz = tz - h.z, d = Math.hypot(dx, dz)
          moveChar(h, d > 0.2 ? dx / d : 0, d > 0.2 ? dz / d : 0, 3.4, dt)
          h.pt -= dt; if (h.pt <= 0 && pickFromPiles(h, 4)) h.pt = 0.15
        } else moveChar(h, 0, 0, 0, dt)
      } else {
        const dx = DROP.x + h.off - h.x, dz = DROP.z - 0.2 - h.z, d = Math.hypot(dx, dz)
        moveChar(h, d > 0.5 ? dx / d : 0, d > 0.5 ? dz / d : 0, 3.2, dt)
        h.pt -= dt; if (h.pt <= 0 && dropToTable(h)) h.pt = 0.12
        if (!h.stack.length || (d < 0.6 && tableStack.length >= tableCap())) h.mode = 'collect'
      }
    }
    // customers
    spawnT -= dt
    const queued = customers.filter((c) => c.st === 'queue')
    const qmax = has('ads') ? 14 : 10
    if (spawnT <= 0 && queued.length < qmax) { spawnCustomer(); spawnT = (has('ads') ? 0.45 : 0.9) + Math.random() * 0.6 }
    queued.forEach((c, i) => { c.q = i; const [tx, tz] = QPOS(i); const there = walkTo(c, tx, tz, dt, 3.4); if (there) c.yaw = i < lanes() ? Math.PI : tz > 5.5 ? Math.PI : -Math.PI / 2 })
    for (let li = 0; li < lanes(); li++) {
      const c = queued[li]
      if (!c || c.moving || Math.hypot(c.x - QPOS(li)[0], c.z - QPOS(li)[1]) > 0.1) continue
      c.wait += dt
      if (tableStack.length && c.wait > 0.12) {
        c.wait = 0
        const cr = tableStack.pop(); moveCrate(cr, { type: 'cust', c, i: c.held.length }); c.held.push(cr); c.got++
        const v = priceOf(cr.k); c.bought += v; pileBills.amount += v; pileBills.n = Math.min(40, Math.ceil(pileBills.amount / 3)); sfx.note(880 + c.got * 120, 0.07, 0.03)
      }
      if (c.got >= c.want || (c.got > 0 && c.wait > 2.5)) {
        c.st = 'leave'; c.leg = 0
        const [sx, sy] = page(c.x, 2.4 + c.got * 0.3, c.z); floatText(sx, sy, '+$' + c.bought, '#7dff6a', 30 + Math.min(14, c.got * 4))
      }
    }
    for (let i = customers.length - 1; i >= 0; i--) {
      const c = customers[i]; if (c.st !== 'leave') continue
      if (c.leg === 0 && walkTo(c, -1.2, 5.6, dt, 3.2)) c.leg = 1
      else if (c.leg === 1 && walkTo(c, -10, 9, dt, 3.2)) { for (const h of c.held) { const k = crates.indexOf(h); if (k >= 0) crates.splice(k, 1) } customers.splice(i, 1) }
    }
    // crates tween
    for (const cr of crates) { if (cr.t < 1) cr.t = Math.min(1, cr.t + dt * 5.5); if (cr.s < 1) cr.s = Math.min(1, cr.s + dt * 4) }
    // bills tween
    for (let i = bills.length - 1; i >= 0; i--) { const b = bills[i]; b.t += dt * 3.2; if (b.t >= 1) { b.done?.(); bills.splice(i, 1) } }
    // fields grow-in after unlock
    fields.forEach((f) => { if (f.on) f.items.forEach((it, i) => { if (it.s < 1) it.s = Math.min(1, it.s + dt * (1.5 + (i % 6) * 0.1)) }) })
    saveT -= dt; if (saveT <= 0) { saveT = 3; persist() }
  }
  function persist() { if (finished) return; const partial = {}; TILES.forEach((t) => { if (!has(t.id) && t.left < t.cost) partial[t.id] = t.left }); store.set('farm:save', { lvl, cash, earned, bought: [...bought], partial }) }

  function unlock(t) {
    bought.add(t.id); t.m.visible = false; sfx.play('combo'); if (/carrot|potato|helper/.test(t.id)) confetti?.()
    const [sx, sy] = page(t.x, 1, t.z); floatText(sx, sy, t.label.toUpperCase() + '!', '#ffd23f', 34)
    applyUnlock(t.id, true)
    updateGoal(); persist()
    if (TILES.every((x) => has(x.id)) && !finished) {
      finished = true; setAct(player, 'cheer')
      setTimeout(() => { store.set('lvl:farm', lvl + 1); store.set('farm:save', null); api.level(lvl, `Farm complete! You earned $${Math.floor(earned)}.`, () => api.restart(), 3) }, RM ? 300 : 1600)
    }
  }
  function applyUnlock(id, anim) {
    const ki = KINDS.findIndex((k) => k.id === id)
    if (ki >= 0) { fields[ki].on = true; if (!anim) fields[ki].items.forEach((it) => (it.s = 1)) }
    if (id === 'stall' && !table2) { decor.forEach((d) => scene.remove(d)); table2 = placeFn(S.table, TABLE2.x, TABLE2.z, 0.95) }
    if (id === 'cashier' && !cashier) { cashier = makeAnimated(190); cashier.x = MONEY.x - 1.1; cashier.z = MONEY.z - 0.2; cashier.yaw = 0.6; cashier.g.position.set(cashier.x, 0.03, cashier.z); cashier.g.rotation.y = cashier.yaw }
    if (id === 'ads' && !billboard) { billboard = placeFn(S.market, 7.8, 7.6, 3.2, -0.9) }
    if (id === 'helper' || id === 'helper2') { const h = makeAnimated(id === 'helper' ? 25 : 330); h.x = id === 'helper' ? 3 : -3; h.z = -1; h.mode = 'collect'; h.pt = 0; h.off = id === 'helper' ? -0.8 : 0.8; helpers.push(h) }
  }
  function updateGoal() {
    const v = visibleTiles(), done = TILES.filter((t) => has(t.id)).length
    goalEl.textContent = v.length ? `Next: ${v[0].label} – stand on the pad to buy` : ''
    $('.prog p').textContent = `FARM ${lvl}: ${done}/${TILES.length} UPGRADES`
    $('.prog i').style.width = (done / TILES.length) * 100 + '%'
  }

  /* ---- draw ---- */
  function draw() {
    if (!crateKinds) return
    // crops
    fields.forEach((f) => { f.items.forEach((it, i) => { const s = f.on ? it.s * (0.62 + Math.sin(time * 2 + it.ph) * 0.02) : 0; ee.set(0, it.ry, Math.sin(time * 1.5 + it.ph) * 0.06); qq.setFromEuler(ee); vv.set(it.x, 0.14, it.z); ss.set(s, s, s); mm.compose(vv, qq, ss); f.plants.setMatrixAt(i, mm) }); f.plants.instanceMatrix.needsUpdate = true })
    // crates
    crateKinds.forEach((c) => (c.n = 0))
    for (const cr of crates) {
      const to = cratePos(cr), e = cr.t < 1 ? 1 - Math.pow(1 - cr.t, 3) : 1
      cr.pos.lerpVectors(cr.from, to, e); if (cr.t < 1) cr.pos.y += Math.sin(cr.t * Math.PI) * 1.2
      const ck = crateKinds[cr.k]; if (ck.n >= 120) continue
      const sc = 0.33 * (cr.s < 1 ? 0.3 + cr.s * 0.7 : 1); ee.set(0, crateYaw(cr), 0); qq.setFromEuler(ee); ss.set(sc, sc, sc); mm.compose(cr.pos, qq, ss); ck.m.setMatrixAt(ck.n++, mm)
    }
    crateKinds.forEach((c) => { c.m.count = c.n; c.m.instanceMatrix.needsUpdate = true })
    // customers
    custKinds.forEach((k) => k.n.fill(0))
    for (const c of customers) {
      const ck = custKinds[c.v], f = c.moving ? Math.floor(time * 10 + c.ph) % 8 : 8, i = ck.n[f]++
      if (i >= 24) continue
      ee.set(0, c.yaw, 0); qq.setFromEuler(ee); vv.set(c.x, 0, c.z); ss.set(1, 1, 1); mm.compose(vv, qq, ss); ck.meshes[f].setMatrixAt(i, mm)
    }
    custKinds.forEach((k) => k.meshes.forEach((m, f) => { m.count = Math.min(24, k.n[f]); m.instanceMatrix.needsUpdate = true }))
    // bills: pile + flying
    let b = 0
    for (let i = 0; i < pileBills.n; i++) { const l = (i / 4) | 0, c = i % 4; ee.set(0, (c * 0.37) % 0.3 - 0.15, 0); qq.setFromEuler(ee); vv.set(MONEY.x - 0.34 + (c % 2) * 0.68, 0.08 + l * 0.075, MONEY.z - 0.2 + ((c / 2) | 0) * 0.4); ss.set(1, 1, 1); mm.compose(vv, qq, ss); billMesh.setMatrixAt(b++, mm) }
    for (const bl of bills) { const to = typeof bl.to === 'function' ? bl.to() : bl.to, e = bl.t; vv.lerpVectors(bl.from, to, e); vv.y += Math.sin(e * Math.PI) * 1.3; ee.set(bl.r + e * 6, bl.r, 0); qq.setFromEuler(ee); ss.set(0.8, 0.8, 0.8); mm.compose(vv, qq, ss); if (b < BILL_MAX + 60) billMesh.setMatrixAt(b++, mm) }
    billMesh.count = b; billMesh.instanceMatrix.needsUpdate = true
    // pads
    for (const t of TILES) t.m.visible = false
    for (const t of visibleTiles()) { t.m.visible = true; const on = player && near(player, t, 1.05); const s = on ? 1.08 + Math.sin(time * 12) * 0.02 : 1 + Math.sin(time * 3) * 0.02; t.m.scale.set(s, s, 1) }
    // max tag
    if (player) {
      const full = player.stack.length >= cap()
      maxEl.style.display = full ? 'block' : 'none'
      if (full) { const top = backSlot(player, player.stack.length), [sx, sy] = page(top.x, top.y + 0.3, top.z), r = canvas.getBoundingClientRect(); maxEl.style.transform = `translate(${sx - r.left - 22}px,${sy - r.top - 20}px)` }
    }
  }

  /* ---- input: floating joystick ---- */
  function begin() { if (state !== 'ready') return; state = 'play'; goEl.remove(); updateGoal() }
  function onDown(e) { begin(); const r = wrap.getBoundingClientRect(); joy = { x: e.clientX - r.left, y: e.clientY - r.top, id: e.pointerId }; joyEl.style.left = joy.x + 'px'; joyEl.style.top = joy.y + 'px'; joyEl.style.display = 'block'; knob.style.transform = ''; try { canvas.setPointerCapture(e.pointerId) } catch {} }
  function onMove(e) { if (!joy || e.pointerId !== joy.id) return; const r = wrap.getBoundingClientRect(); let dx = e.clientX - r.left - joy.x, dy = e.clientY - r.top - joy.y; const d = Math.hypot(dx, dy), R = 50; if (d > R) { dx *= R / d; dy *= R / d } jx = dx / R; jy = dy / R; knob.style.transform = `translate(${dx}px,${dy}px)` }
  function onUp() { joy = null; jx = jy = 0; joyEl.style.display = 'none' }
  canvas.addEventListener('pointerdown', onDown); canvas.addEventListener('pointermove', onMove); canvas.addEventListener('pointerup', onUp); canvas.addEventListener('pointercancel', onUp)
  const keys = new Set()
  function keyVec() { jx = (keys.has('ArrowRight') || keys.has('d') ? 1 : 0) - (keys.has('ArrowLeft') || keys.has('a') ? 1 : 0); jy = (keys.has('ArrowDown') || keys.has('s') ? 1 : 0) - (keys.has('ArrowUp') || keys.has('w') ? 1 : 0) }
  const onKeyUp = (e) => { keys.delete(e.key); keyVec() }
  window.addEventListener('keyup', onKeyUp)

  /* ---- loop ---- */
  let W = 1, H = 1
  function layout() { W = wrap.clientWidth || 1; H = wrap.clientHeight || 1; renderer.setSize(W, H, false); camera.aspect = W / H; camera.fov = W / H < 0.6 ? 50 : 40; camera.updateProjectionMatrix() }
  const ro = new ResizeObserver(layout); ro.observe(wrap); layout()
  const camT = new THREE.Vector3(0, 0, -1), CAM = new THREE.Vector3(4.3, 11.6, 9.4)
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000); last = now
    step(dt)
    player?.mixer.update(dt); cashier?.mixer.update(dt); helpers.forEach((h) => h.mixer.update(dt))
    draw()
    if (player) camT.lerp(vv.set(Math.max(-3, Math.min(3, player.x)), 0, Math.max(-5, Math.min(2.6, player.z)) + 0.3), Math.min(1, dt * 4))
    camera.position.copy(camT).add(CAM); camera.lookAt(camT)
    sun.position.set(camT.x + 7, 16, camT.z + 6); sun.target.position.copy(camT)
    renderer.render(scene, camera)
    raf = requestAnimationFrame(frame)
  }
  raf = requestAnimationFrame(frame)
  api.score(lvl); api.right(Math.floor(cash)); cashB.textContent = String(Math.floor(cash))

  let alive = true
  loadAssets().then(({ farmer, farm }) => {
    if (!alive) return
    farmerG = farmer
    buildWorld(farm)
    bakeCustomers()
    player = makeAnimated(null); player.x = -2; player.z = -1.5; player.g.position.set(player.x, 0, player.z)
    for (const id of bought) applyUnlock(id, false)
    state = 'ready'; updateGoal()
    goEl.innerHTML = '<b>DRAG TO WALK</b>pick up crates, sell them at the stall'
    if (new URLSearchParams(location.search).has('debug')) window.__fr = { helpers, get table() { return tableStack.length }, addCash: (v) => addCash(v), get cash() { return cash }, player, tiles: TILES }
  }).catch((e) => { console.error(e); goEl.innerHTML = '<b>OFFLINE?</b>could not load – tap restart' })

  return {
    key(k) { keys.add(k); keyVec(); begin() },
    stop() {
      persist(); alive = false; cancelAnimationFrame(raf); ro.disconnect(); window.removeEventListener('keyup', onKeyUp)
      canvas.removeEventListener('pointerdown', onDown); canvas.removeEventListener('pointermove', onMove); canvas.removeEventListener('pointerup', onUp); canvas.removeEventListener('pointercancel', onUp)
      geos.forEach((g) => g.dispose()); mats.forEach((m) => m.dispose()); texs.forEach((t) => t.dispose()); envRT.dispose(); renderer.dispose(); wrap.remove()
    },
  }
}
