// @ts-nocheck
/* Farm Rush: idle "pick up, carry, sell" game in the style of the farm-stand ads.
   Every level is a different business (veggie farm, deli, burger diner) with its own layout,
   products and a time limit. Grow production AND the shop until every upgrade is bought. */
import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
import { MeshoptDecoder } from 'three/examples/jsm/libs/meshopt_decoder.module.js'
import * as SkeletonUtils from 'three/examples/jsm/utils/SkeletonUtils.js'
import { sfx } from '../audio'
import { feel, haptic, makeShaker, useShaker } from '../feel'
import { effectiveQuality } from '../meta'
import { store } from '../storage'
import { floatText, confetti } from '../classic/engine'
import { bakeMeshes } from './crowd3d'

const RM = matchMedia('(prefers-reduced-motion: reduce)').matches
let assetsP = null
function loadAssets() {
  if (assetsP) return assetsP
  const l = new GLTFLoader().setMeshoptDecoder(MeshoptDecoder), base = import.meta.env.BASE_URL + 'models/kk/'
  const get = (f) => new Promise((res, rej) => l.load(base + f + '?v=2', res, undefined, rej))
  assetsP = Promise.all([get('farmer.glb'), get('farm.glb')]).then(([farmer, farm]) => ({ farmer, farm }))
  assetsP.catch(() => (assetsP = null))
  return assetsP
}
// farm.glb scene order
const S = {
  crateT: 0, crateC: 1, crateP: 2, tomato: 3, carrot: 4, potato: 5, table: 6, crate: 7, windmill: 8, market: 9, well: 10, trees: 11, tree: 12, treesB: 13,
  crateCheese: 14, crateHam: 15, crateSteak: 16, fridgeA: 17, fridgeB: 18, oven: 19, stoveMulti: 20, stoveSingle: 21, plate: 22, burger: 23, stew: 24, dinner: 25, pot: 26, counter: 27,
}
const HIDE = /Knife|Crossbow|Throwable/

/* ---- businesses: each level cycles through these, each with its own layout ---- */
const ROW = (x) => [[x[0], -6.3], [x[1], -6.3], [x[2], -6.3]]
const THEMES = [
  {
    id: 'farm', name: 'Veggie Farm', floor: 'dirt', time: 360, goal: 70, speedLabel: 'Grow faster', helperIcon: '🧑‍🌾',
    products: [
      { id: 'tomato', label: 'Tomatoes', icon: '🍅', price: 5, grow: 1.5, item: [S.crateT], crop: S.tomato },
      { id: 'carrot', label: 'Carrots', icon: '🥕', price: 7, grow: 2.0, item: [S.crateC], crop: S.carrot },
      { id: 'potato', label: 'Potatoes', icon: '🥔', price: 10, grow: 2.6, item: [S.crateP], crop: S.potato },
    ],
    prod: ROW([-4.3, 0, 4.3]), pile: [[-4.3, -3.6], [0, -3.6], [4.3, -3.6]], ry: 0,
    spots: [[-5.2, -1.3], [-2.9, -1.3], [-0.6, -1.3], [6.3, -1.3], [-5.2, 0.9], [6.3, 0.9]], rep: { hire: [1.7, -1.3], shop: [-2.9, 0.9], ads: [4.0, -1.3] }, side: 1,
    decor: [[S.windmill, -10, -4.5, 5.5, 0.6], [S.well, -9.5, 2.5, 3, 0], [S.market, 10.5, 1, 4.5, -1.2]],
  },
  {
    id: 'deli', name: 'Deli Market', floor: 'tiles', time: 390, goal: 80, speedLabel: 'Faster fridges', helperIcon: '🧑‍🍳',
    products: [
      { id: 'cheese', label: 'Cheese', icon: '🧀', price: 6, grow: 1.6, item: [S.crateCheese], machine: S.fridgeA },
      { id: 'ham', label: 'Ham', icon: '🍖', price: 9, grow: 2.1, item: [S.crateHam], machine: S.fridgeB },
      { id: 'steak', label: 'Steaks', icon: '🥩', price: 13, grow: 2.7, item: [S.crateSteak], machine: S.oven },
    ],
    prod: [[-6.1, -7], [-6.1, -3.8], [-6.1, -0.6]], pile: [[-4.2, -7], [-4.2, -3.8], [-4.2, -0.6]], ry: Math.PI / 2,
    spots: [[0.2, -6.6], [2.5, -6.6], [4.8, -6.6], [0.2, -4.3], [2.5, -4.3], [4.8, -4.3]], rep: { hire: [2.5, -2.0], shop: [0.2, -2.0], ads: [4.8, -2.0] }, side: 1,
    decor: [[S.market, -10.5, -3, 4.5, 1.2], [S.well, 10, -5, 3, 0], [S.windmill, 11, 4, 5, -0.6]],
  },
  {
    id: 'diner', name: 'Burger Diner', floor: 'checker', time: 420, goal: 100, speedLabel: 'Faster stoves', helperIcon: '🧑‍🍳',
    products: [
      { id: 'burger', label: 'Burgers', icon: '🍔', price: 8, grow: 1.6, item: [S.burger], machine: S.stoveMulti },
      { id: 'stew', label: 'Stew', icon: '🍲', price: 12, grow: 2.2, item: [S.plate, S.stew], machine: S.stoveSingle },
      { id: 'dinner', label: 'Dinners', icon: '🍽️', price: 17, grow: 2.8, item: [S.dinner], machine: S.oven },
    ],
    prod: [[6.1, -7], [6.1, -3.8], [6.1, -0.6]], pile: [[4.2, -7], [4.2, -3.8], [4.2, -0.6]], ry: -Math.PI / 2,
    spots: [[-0.2, -6.6], [-2.5, -6.6], [-4.8, -6.6], [-0.2, -4.3], [-2.5, -4.3], [-4.8, -4.3]], rep: { hire: [-2.5, -2.0], shop: [-0.2, -2.0], ads: [-4.8, -2.0] }, side: -1,
    decor: [[S.market, 10.5, -3, 4.5, -1.2], [S.windmill, -10.5, -3, 5, 0.6], [S.well, -9.5, 3, 3, 0]],
  },
]

const CSS = `
.fr{position:absolute;inset:0;touch-action:none;overflow:hidden;user-select:none;-webkit-user-select:none}
.fr canvas{width:100%;height:100%;display:block;touch-action:none}
.fr .cash{position:absolute;left:50%;top:12px;transform:translateX(-50%);display:flex;align-items:center;gap:8px;padding:5px 16px 5px 6px;border-radius:999px;background:rgba(26,20,64,.55);border:3px solid #fff;pointer-events:none;box-shadow:0 4px 0 rgba(0,0,0,.2)}
.fr .cash i{width:38px;height:24px;border-radius:5px;background:linear-gradient(#7ee35a,#2fae3f);border:2px solid #1d6b2a;position:relative}
.fr .cash i:after{content:"$";position:absolute;inset:0;display:grid;place-items:center;font:400 16px "Lilita One",sans-serif;color:#1d6b2a}
.fr .cash b{font:400 26px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:5px #1a1440;paint-order:stroke fill;min-width:40px}
.fr .cash.bump{animation:frb .3s cubic-bezier(.3,1.7,.5,1)}
@keyframes frb{40%{transform:translateX(-50%) scale(1.15)}}
.fr .clock{position:absolute;right:10px;top:14px;padding:4px 12px;border-radius:999px;background:rgba(26,20,64,.55);border:3px solid #fff;pointer-events:none;font:400 20px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill}
.fr .clock.low{background:linear-gradient(#ff7a92,#c4142f);animation:frc .5s ease-in-out infinite alternate}
@keyframes frc{to{transform:scale(1.1)}}
.fr .prog{position:absolute;left:18%;right:18%;top:62px;pointer-events:none;text-align:center}
.fr .prog p{margin:0 0 3px;font:400 14px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill}
.fr .prog div{height:12px;border-radius:99px;background:rgba(26,20,64,.5);border:3px solid #fff;overflow:hidden}
.fr .prog i{display:block;height:100%;width:0;background:linear-gradient(#ffe36b,#ffb300);transition:width .4s}
.fr .joy{position:absolute;width:120px;height:120px;margin:-60px 0 0 -60px;border-radius:50%;background:rgba(255,255,255,.18);border:4px solid rgba(255,255,255,.7);pointer-events:none;display:none}
.fr .joy i{position:absolute;left:50%;top:50%;width:52px;height:52px;margin:-26px 0 0 -26px;border-radius:50%;background:#fff;box-shadow:0 4px 0 rgba(0,0,0,.2)}
.fr .frgo{position:absolute;left:0;right:0;bottom:16%;text-align:center;pointer-events:none;font:400 22px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:6px #1a1440;paint-order:stroke fill;animation:frbo 1.1s ease-in-out infinite}
.fr .frgo b{display:block;font-size:40px;color:#ffd23f}
@keyframes frbo{50%{transform:translateY(-8px) scale(1.05)}}
.fr .max{position:absolute;left:0;top:0;pointer-events:none;font:400 18px/1 "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #b3122e;paint-order:stroke fill;display:none;will-change:transform}
.fr .goal{position:absolute;left:10px;right:10px;bottom:calc(10px + env(safe-area-inset-bottom));text-align:center;pointer-events:none;font:400 15px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill}
`

export function mountFarm3D(stage, api) {
  const lvl = store.get('lvl:farm', 1)
  const TH = THEMES[(lvl - 1) % THEMES.length], cycle = Math.floor((lvl - 1) / THEMES.length)
  const q = effectiveQuality(), hi = q !== 'low'
  document.getElementById('frcss')?.remove()
  { const s = document.createElement('style'); s.id = 'frcss'; s.textContent = CSS; document.head.append(s) }
  const wrap = document.createElement('div'); wrap.className = 'fr'
  wrap.innerHTML = `<canvas></canvas><div class="cash"><i></i><b>0</b></div><div class="clock">0:00</div><div class="prog"><p></p><div><i></i></div></div><div class="joy"><i></i></div><div class="max">MAX</div><div class="max tfull">STALL FULL</div><div class="goal"></div><div class="frgo"><b>LOADING…</b>opening the ${TH.name.toLowerCase()}</div>`
  stage.append(wrap)
  const $ = (s) => wrap.querySelector(s)
  const canvas = $('canvas'), goEl = $('.frgo'), cashEl = $('.cash'), cashB = $('.cash b'), joyEl = $('.joy'), knob = $('.joy i'), maxEl = $('.max'), tfullEl = $('.tfull'), goalEl = $('.goal'), clockEl = $('.clock')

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
  const shaker = makeShaker(0.22, 0.008); useShaker(shaker)

  const geos = [], mats = [], texs = []
  const G = (g) => (geos.push(g), g), M = (m) => (mats.push(m), m), T = (t) => (texs.push(t), t)
  const mm = new THREE.Matrix4(), qq = new THREE.Quaternion(), vv = new THREE.Vector3(), ss = new THREE.Vector3(), ee = new THREE.Euler(), tc = new THREE.Color()

  /* ---- economy ---- */
  const costMul = Math.pow(1.45, lvl - 1), payMul = 1 + (lvl - 1) * 0.45
  const KINDS = TH.products.map((p, i) => ({ ...p, price: Math.round(p.price * payMul), px: TH.prod[i][0], pz: TH.prod[i][1], x: TH.pile[i][0], z: TH.pile[i][1] }))
  // every level asks for more customers per minute: goal grows ~30 %, time only a little
  const TIME = 300 + 30 * Math.min(lvl - 1, 6), GOAL = Math.round(90 * Math.pow(1.3, lvl - 1) / 5) * 5
  const H = TH.helperIcon
  // upgrade tree: production branch and shop branch, each pad needs its parents first
  const DEFS = [
    { id: KINDS[1].id, cost: 20, prod: 1, req: [] },
    { id: 'bag', cost: 35, icon: '🎒', label: 'Carry +5', req: [] },
    { id: 'stall', cost: 100, icon: '🛒', label: '2nd counter', req: [] },
    { id: KINDS[2].id, cost: 150, prod: 2, req: [KINDS[1].id] },
    { id: 'boots', cost: 170, icon: '👟', label: 'Run faster', req: ['bag'] },
    { id: 'cashier', cost: 260, icon: '💰', label: 'Cashier', req: ['stall'] },
  ]
  const TILES = DEFS.map((d) => {
    const t = { ...d, cost: Math.round(d.cost * costMul), slot: -1 }
    if (d.prod != null) { const k = KINDS[d.prod]; Object.assign(t, { icon: k.icon, label: k.label, x: k.x, z: k.z }) }
    return t
  })
  // repeatable pads: always available, every level costs more
  const HIRE_HUES = [25, 330, 190, 95, 260, 55]
  const REPS = [
    { id: 'hire', rep: true, icon: TH.helperIcon, name: 'Helper', max: 6, base: 60, x: TH.rep.hire[0], z: TH.rep.hire[1] },
    { id: 'shop', rep: true, icon: '🏪', name: 'Shop', max: 10, base: 50, x: TH.rep.shop[0], z: TH.rep.shop[1] },
    { id: 'ads', rep: true, icon: '📣', name: 'Customers', max: 10, base: 45, x: TH.rep.ads[0], z: TH.rep.ads[1] },
  ]
  // every production spot levels up too: faster output and a bigger pile
  KINDS.forEach((k, ki) => REPS.push({ id: 'p' + ki, ki, rep: true, icon: k.icon, name: k.label, max: 10, base: 30 + ki * 25, x: k.x + TH.side * 1.95, z: k.z }))
  const R = Object.fromEntries(REPS.map((r) => [r.id, r]))
  const repCost = (r) => Math.round(r.base * costMul * Math.pow(1.65, r.lv))
  const repLabel = (r) => (r.id === 'hire' ? `Hire helper ${r.lv + 1}` : `${r.name} Lv ${r.lv + 2 - (r.ki != null ? 0 : 1)}`)
  const save = store.get('farm:save', null)
  const restored = save && save.lvl === lvl && save.theme === TH.id
  let cash = restored ? save.cash : 0, earned = restored ? save.earned || 0 : 0, tLeft = restored && save.tLeft > 5 ? save.tLeft : TIME
  const bought = new Set(restored ? save.bought : [])
  let served = restored ? save.served || 0 : 0
  for (const r of REPS) { r.lv = restored ? save.rep?.[r.id] || 0 : 0; r.cost = repCost(r); r.left = restored && save.repLeft?.[r.id] ? save.repLeft[r.id] : r.cost; r.label = repLabel(r) }
  const lv = (id) => R[id].lv
  const has = (id) => bought.has(id)
  const cap = () => (has('bag') ? 10 : 5)
  const growMul = (ki) => Math.pow(0.8, R['p' + ki].lv)
  const pileCap = (ki) => 10 + R['p' + ki].lv * 2
  const speed = () => (has('boots') ? 5.6 : 4.3)
  const priceOf = (k) => Math.round(KINDS[k].price * (1 + 0.25 * lv('shop')))
  const lanes = () => (has('stall') ? 2 : 1)
  const tableCap = () => (has('stall') ? 48 : 24)
  const prodOn = (ki) => ki === 0 || has(KINDS[ki].id)

  /* ---- ground ---- */
  function paint(w, h, base, fn) { const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'); g.fillStyle = base; g.fillRect(0, 0, w, h); fn?.(g, w, h); const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4; return t }
  const speckle = (g, w, h, n, a, b) => { for (let i = 0; i < n; i++) { g.fillStyle = Math.random() < 0.5 ? a : b; g.fillRect(Math.random() * w, Math.random() * h, 2 + Math.random() * 2, 2 + Math.random() * 2) } }
  const grassTex = paint(256, 256, '#86c95e', (g, w, h) => { for (let i = 0; i < 60; i++) { const x = Math.random() * w, y = Math.random() * h, r = 20 + Math.random() * 40, gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, Math.random() < 0.5 ? 'rgba(160,220,110,.5)' : 'rgba(90,160,60,.4)'); gr.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = gr; g.fillRect(x - r, y - r, r * 2, r * 2) } speckle(g, w, h, 900, 'rgba(200,240,150,.35)', 'rgba(60,120,40,.25)') })
  grassTex.repeat.set(14, 14)
  const grass = new THREE.Mesh(G(new THREE.PlaneGeometry(120, 120)), M(new THREE.MeshStandardMaterial({ map: grassTex, roughness: 1 })))
  grass.rotation.x = -Math.PI / 2; grass.position.y = -0.02; grass.receiveShadow = true; scene.add(grass)
  const YX = 7.2, YZ0 = -8.8, YZ1 = 4
  let floorTex
  if (TH.floor === 'dirt') { floorTex = paint(256, 256, '#e9c48d', (g, w, h) => speckle(g, w, h, 1400, 'rgba(255,240,210,.45)', 'rgba(170,120,70,.25)')); floorTex.repeat.set(4, 4) }
  else if (TH.floor === 'tiles') { floorTex = paint(256, 256, '#ded6c6', (g, w, h) => { for (let y = 0; y < 4; y++) for (let x = 0; x < 4; x++) { g.fillStyle = (x + y) % 2 ? '#e8e1d3' : '#d6cdbb'; g.fillRect(x * 64 + 2, y * 64 + 2, 60, 60) } speckle(g, w, h, 500, 'rgba(255,255,255,.3)', 'rgba(0,0,0,.06)') }); floorTex.repeat.set(7, 6) }
  else { floorTex = paint(256, 256, '#fff', (g) => { for (let y = 0; y < 4; y++) for (let x = 0; x < 4; x++) { g.fillStyle = (x + y) % 2 ? '#f4ecdc' : '#d9483b'; g.fillRect(x * 64, y * 64, 64, 64) } }); floorTex.repeat.set(7, 6) }
  const yard = new THREE.Mesh(G(new RoundedBoxGeometry(YX * 2, 0.06, YZ1 - YZ0, 3, 0.03)), M(new THREE.MeshStandardMaterial({ map: floorTex, roughness: TH.floor === 'dirt' ? 1 : 0.55 })))
  yard.position.set(0, 0, (YZ0 + YZ1) / 2); yard.receiveShadow = true; scene.add(yard)
  // fence (gap where the counters sit)
  {
    const wood = M(new THREE.MeshStandardMaterial({ color: TH.floor === 'dirt' ? 0x9a5e34 : TH.floor === 'tiles' ? 0x7a8a96 : 0xc8372d, roughness: 0.7 }))
    const posts = [], rails = []
    const addLine = (x0, z0, x1, z1) => { const len = Math.hypot(x1 - x0, z1 - z0), n = Math.max(1, Math.round(len / 1.4)); for (let i = 0; i <= n; i++) posts.push([x0 + ((x1 - x0) * i) / n, z0 + ((z1 - z0) * i) / n]); rails.push([x0, z0, x1, z1, len]) }
    addLine(-YX, YZ0, YX, YZ0); addLine(-YX, YZ0, -YX, YZ1); addLine(YX, YZ0, YX, YZ1); addLine(-YX, YZ1, 0.5, YZ1); addLine(6.6, YZ1, YX, YZ1)
    const pm = new THREE.InstancedMesh(G(new RoundedBoxGeometry(0.2, 0.9, 0.2, 1, 0.05)), wood, posts.length)
    posts.forEach(([x, z], i) => { mm.makeTranslation(x, 0.45, z); pm.setMatrixAt(i, mm) }); pm.castShadow = hi; scene.add(pm)
    const rg = G(new RoundedBoxGeometry(1, 0.13, 0.09, 1, 0.03))
    for (const [x0, z0, x1, z1, len] of rails) for (const y of [0.38, 0.7]) { const r = new THREE.Mesh(rg, wood); r.scale.x = len; r.position.set((x0 + x1) / 2, y, (z0 + z1) / 2); r.rotation.y = -Math.atan2(z1 - z0, x1 - x0); r.castShadow = hi; scene.add(r) }
  }
  // field plots (farm only)
  if (TH.floor === 'dirt') {
    const soilTex = paint(128, 256, '#7a4a2a', (g, w, h) => { for (let y = 0; y < h; y += 32) { g.fillStyle = 'rgba(0,0,0,.18)'; g.fillRect(0, y + 20, w, 10); g.fillStyle = 'rgba(255,220,180,.08)'; g.fillRect(0, y + 4, w, 8) } speckle(g, w, h, 300, 'rgba(255,220,180,.15)', 'rgba(0,0,0,.15)') })
    const soilM = M(new THREE.MeshStandardMaterial({ map: soilTex, roughness: 1 })), plotGeo = G(new RoundedBoxGeometry(3.6, 0.16, 3.6, 2, 0.06))
    for (const k of KINDS) { const p = new THREE.Mesh(plotGeo, soilM); p.position.set(k.px, 0.06, k.pz); p.receiveShadow = true; scene.add(p) }
  }
  // production bars next to every pile
  const barTrack = G(new RoundedBoxGeometry(1.4, 0.08, 0.2, 1, 0.04)), barFillG = G(new THREE.BoxGeometry(1, 0.1, 0.14)); barFillG.translate(0.5, 0, 0)
  const trackM = M(new THREE.MeshBasicMaterial({ color: 0x2a2440 })), fillM = M(new THREE.MeshBasicMaterial({ color: 0x6be35a })), fullM = M(new THREE.MeshBasicMaterial({ color: 0xff5a6e }))
  KINDS.forEach((k) => { const tr = new THREE.Mesh(barTrack, trackM); tr.position.set(k.x, 0.08, k.z + 1.05); scene.add(tr); const f = new THREE.Mesh(barFillG, fillM); f.position.set(k.x - 0.65, 0.1, k.z + 1.05); f.scale.x = 0.001; scene.add(f); k.bar = f; k.track = tr })

  /* ---- pads (purchase tiles) ---- */
  const padGeo = G(new THREE.PlaneGeometry(2.0, 2.0))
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
  for (const t of [...TILES, ...REPS]) {
    if (!t.rep) t.left = restored && save.partial?.[t.id] ? save.partial[t.id] : t.cost
    t.c = document.createElement('canvas'); t.c.width = t.c.height = 256
    t.tex = T(new THREE.CanvasTexture(t.c)); t.tex.colorSpace = THREE.SRGBColorSpace; t.tex.anisotropy = 4
    t.m = new THREE.Mesh(padGeo, M(new THREE.MeshBasicMaterial({ map: t.tex, transparent: true, depthWrite: false })))
    t.m.rotation.x = -Math.PI / 2; t.m.position.set(t.x, 0.07, t.z); t.m.visible = false; t.m.renderOrder = 2; scene.add(t.m)
    drawPad(t)
  }
  const reqOk = (t) => t.req.every(has)
  function visibleTiles() {
    const used = new Set(TILES.filter((t) => t.slot >= 0 && !has(t.id)).map((t) => t.slot)), out = []
    for (const t of TILES) {
      if (has(t.id) || !reqOk(t)) continue
      if (t.prod == null && t.slot < 0) { const f = TH.spots.findIndex((_, i) => !used.has(i)); if (f < 0) continue; t.slot = f; used.add(f); t.x = TH.spots[f][0]; t.z = TH.spots[f][1]; t.m.position.set(t.x, 0.07, t.z) }
      out.push(t)
    }
    return out
  }
  const activePads = () => [...visibleTiles(), ...REPS.filter((r) => r.lv < r.max && (r.ki == null || prodOn(r.ki)))]

  /* ---- instanced pools ---- */
  let itemKinds = null, billMesh = null, STEP = 0.32
  const crates = []
  const BILL_MAX = 140
  const bills = []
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
    return { g: wrapG, mixer, acts, cur: 'idle', x: 0, z: 0, yaw: 0, stack: [], lx: 0, lz: 0, vx: 0, vz: 0, tk: -1 }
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
  const prods = KINDS.map(() => ({ plants: null, items: null, machine: null, grow: 0, pile: [] }))
  const TABLE = { x: 2.2, z: 4.0 }, TABLE2 = { x: 5.05, z: 4.0 }, DROP = { x: 2.2, z: 2.3 }, DROP2 = { x: 5.05, z: 2.3 }, MONEY = { x: -0.6, z: 2.6 }
  let decor = [], placeFn = null, table2 = null, shopB = null, adsB = []
  const tableStack = []
  function buildWorld(farm) {
    const sc = (i) => farm.scenes[i]
    const place = (i, x, z, s, ry = 0) => { const o = sc(i).clone(true); o.traverse((m) => { if (m.isMesh) { m.castShadow = hi; m.receiveShadow = true } }); o.scale.setScalar(s); o.position.set(x, 0, z); o.rotation.y = ry; scene.add(o); return o }
    placeFn = place
    place(S.table, TABLE.x, TABLE.z, 0.95)
    decor = [place(S.crate, 4.4, 4.0, 0.42, 0.3), place(S.crate, 5.3, 4.1, 0.42, -0.2), place(S.crate, 4.8, 3.95, 0.42, 0.1)]; decor[2].position.y = 0.34
    for (const [i, x, z, s, ry] of TH.decor) place(i, x, z, s, ry)
    for (const [x, z, s, i] of [[-11, -12, 4, S.trees], [-4, -13, 4.5, S.treesB], [5, -13, 4, S.trees], [12, -9, 4, S.treesB], [-12, 7, 3.6, S.trees], [12, 9, 4, S.trees], [-9, 11, 3, S.tree], [10.5, -0.5, 2.6, S.tree]]) place(i, x, z, s, Math.random() * 6)
    if (TH.id === 'diner') for (const z of [-8.3]) for (const x of [-4, -2, 0]) place(S.counter, x, z, 0.75, 0)
    // products: bake each item, normalise to a common footprint, stack height STEP
    const baked = KINDS.map((k) => {
      const g = new THREE.Group(); let y = 0
      for (const id of k.item) { const o = sc(id).clone(true); o.position.y = y; g.add(o); const bb = new THREE.Box3().setFromObject(o); y = id === S.plate ? bb.max.y - 0.02 : y }
      const b = bakeMeshes(g); G(b.geo); b.geo.computeBoundingBox()
      const bb = b.geo.boundingBox, foot = Math.max(bb.max.x - bb.min.x, bb.max.z - bb.min.z), hgt = bb.max.y - bb.min.y
      let s = 0.66 / foot; if (hgt * s > 0.42) s = 0.42 / hgt
      b.geo.translate(-(bb.max.x + bb.min.x) / 2, -bb.min.y, -(bb.max.z + bb.min.z) / 2); b.geo.scale(s, s, s)
      return { b, h: hgt * s }
    })
    STEP = Math.max(...baked.map((x) => x.h)) + 0.02
    itemKinds = baked.map(({ b }) => { const m = new THREE.InstancedMesh(b.geo, M(new THREE.MeshStandardMaterial({ map: b.map, roughness: 0.6 })), 120); m.count = 0; m.castShadow = hi; m.frustumCulled = false; m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(m); return { m, n: 0 } })
    // producers
    KINDS.forEach((k, ki) => {
      const p = prods[ki]
      if (k.crop != null) {
        const b = bakeMeshes(sc(k.crop)); G(b.geo)
        p.plants = new THREE.InstancedMesh(b.geo, M(new THREE.MeshStandardMaterial({ map: b.map, roughness: 0.6 })), 36); p.plants.castShadow = hi; scene.add(p.plants)
        p.items = []
        for (let r = 0; r < 6; r++) for (let c = 0; c < 6; c++) p.items.push({ x: k.px - 1.4 + c * 0.56 + (Math.random() - 0.5) * 0.1, z: k.pz - 1.4 + r * 0.56 + (Math.random() - 0.5) * 0.1, ry: Math.random() * 6.3, s: prodOn(ki) ? 1 : 0, ph: Math.random() * 6 })
      } else {
        p.machine = place(k.machine, k.px, k.pz, 0.8, TH.ry); p.ms = prodOn(ki) ? 1 : 0; p.machine.visible = prodOn(ki)
        if (k.machine === S.stoveSingle) { const pot = place(S.pot, 0, 0, 1); pot.position.set(0, 1.21, 0); pot.scale.setScalar(1); p.machine.add(pot) }
      }
    })
    // money bills
    const billTex = paint(128, 64, '#5fcf54', (g, w, h) => { g.strokeStyle = '#2e8a35'; g.lineWidth = 6; g.strokeRect(5, 5, w - 10, h - 10); g.fillStyle = '#2e8a35'; g.beginPath(); g.arc(w / 2, h / 2, 16, 0, 7); g.fill(); g.fillStyle = '#9ef08a'; g.font = '26px "Lilita One",sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('$', w / 2, h / 2 + 1) })
    billTex.wrapS = billTex.wrapT = THREE.ClampToEdgeWrapping
    const side = M(new THREE.MeshStandardMaterial({ color: 0x4fbf46, roughness: 0.6 })), top = M(new THREE.MeshStandardMaterial({ map: billTex, roughness: 0.6 }))
    billMesh = new THREE.InstancedMesh(G(new THREE.BoxGeometry(0.62, 0.07, 0.32)), [side, side, top, side, side, side], BILL_MAX + 60)
    billMesh.count = 0; billMesh.castShadow = hi; billMesh.frustumCulled = false; billMesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(billMesh)
  }

  /* ---- item placement ---- */
  function pileSlot(ki, i) { const k = KINDS[ki], c = i % 4, l = (i / 4) | 0; return new THREE.Vector3(k.x - 0.38 + (c % 2) * 0.76, 0.03 + l * STEP, k.z + 0.38 - ((c / 2) | 0) * 0.76) }
  function backSlot(ch, i) { const fx = Math.sin(ch.yaw), fz = Math.cos(ch.yaw), f = i * i * 0.012; return new THREE.Vector3(ch.x - fx * 0.46 + ch.lx * f, 0.62 + i * STEP, ch.z - fz * 0.46 + ch.lz * f) }
  function tableSlot(i) { const tb = i < 24 ? TABLE : TABLE2; i %= 24; const c = i % 8, l = (i / 8) | 0; return new THREE.Vector3(tb.x - 1.05 + (c % 4) * 0.7, 0.96 + l * STEP, tb.z - 0.35 + ((c / 4) | 0) * 0.7) }
  function moveItem(cr, where) { cr.from = cr.pos.clone(); cr.t = 0; cr.where = where }
  function itemPos(cr) {
    const w = cr.where
    if (w.type === 'pile') return pileSlot(w.ki, w.i)
    if (w.type === 'back') return backSlot(w.ch, w.i)
    if (w.type === 'table') return tableSlot(w.i)
    if (w.type === 'cust') return new THREE.Vector3(w.c.x, 1.4 + w.i * STEP, w.c.z)
    return cr.pos
  }
  const itemYaw = (cr) => (cr.where.type === 'back' ? cr.where.ch.yaw : cr.where.type === 'cust' ? cr.where.c.yaw : 0)

  /* ---- money ---- */
  function showCash() { cashB.textContent = String(Math.floor(cash)); api.right(Math.floor(cash)) }
  function addCash(v) { cash += v; earned += v; showCash(); cashEl.classList.remove('bump'); void cashEl.offsetWidth; cashEl.classList.add('bump') }
  function flyBill(from, to, onDone) { if (bills.length >= BILL_MAX) { onDone?.(); return } bills.push({ from: from.clone(), to, t: 0, done: onDone, r: Math.random() * 6 }) }

  /* ---- state ---- */
  let state = 'loading', time = 0, raf = 0, last = performance.now(), joy = null, jx = 0, jy = 0, spawnT = 1, pickT = 0, dropT = 0, payT = 0, saveT = 0, collectT = 0, finished = false
  const page = (x, y, z) => { const v = new THREE.Vector3(x, y, z).project(camera), r = canvas.getBoundingClientRect(); return [((v.x + 1) / 2) * W + r.left, ((1 - v.y) / 2) * Hh + r.top] }
  function QPOS(i) {
    const L = lanes()
    if (i < L) return [i === 0 ? TABLE.x : TABLE2.x, 5.4]
    const x = (L === 1 ? TABLE.x : TABLE2.x) + (i - L + 1) * 0.85
    return x <= 8.6 ? [x, 5.4] : [8.6, 5.4 + (x - 8.6)]
  }
  function spawnCustomer() {
    const vip = Math.random() < lv('ads') * 0.06
    const want = 1 + ((Math.random() * (1.6 + (has('stall') ? 1 : 0) + lv('ads') * 0.35 + Math.min(2, cycle))) | 0) + (vip ? 2 : 0)
    customers.push({ v: vip ? 2 : [0, 1, 3][(Math.random() * 3) | 0], vip, want, got: 0, held: [], bought: 0, x: 9 + Math.random(), z: 9, yaw: Math.PI, st: 'queue', wait: 0, ph: Math.random() * 8, moving: true })
  }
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
    ch.lx += (-ch.vx * 0.5 - ch.lx) * Math.min(1, dt * 5); ch.lz += (-ch.vz * 0.5 - ch.lz) * Math.min(1, dt * 5)
    ch.g.position.set(ch.x, 0.03, ch.z); ch.g.rotation.y = ch.yaw
  }
  const near = (ch, p, r) => Math.hypot(ch.x - p.x, ch.z - p.z) < r
  function pickFromPiles(ch, max) {
    for (let ki = 0; ki < KINDS.length; ki++) {
      const p = prods[ki]; if (!prodOn(ki) || !p.pile.length || ch.stack.length >= max) continue
      if (!near(ch, KINDS[ki], 1.45)) continue
      const cr = p.pile.pop(); moveItem(cr, { type: 'back', ch, i: ch.stack.length }); ch.stack.push(cr); return true
    }
    return false
  }
  function dropToTable(ch) {
    if (!ch.stack.length || tableStack.length >= tableCap() || !(near(ch, DROP, 1.5) || (has('stall') && near(ch, DROP2, 1.5)))) return false
    const cr = ch.stack.pop(); moveItem(cr, { type: 'table', i: tableStack.length }); tableStack.push(cr); return true
  }
  const fmt = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`

  function step(dt) {
    time += dt
    if (state !== 'play') return
    // clock
    tLeft -= dt
    clockEl.textContent = '⏱ ' + fmt(Math.max(0, tLeft)); clockEl.classList.toggle('low', tLeft < 60)
    if (tLeft <= 0 && !finished) { timeUp(); return }
    // produce
    KINDS.forEach((k, ki) => {
      const p = prods[ki]; if (!prodOn(ki)) return
      const full = p.pile.length >= pileCap(ki)
      k.bar.material = full ? fullM : fillM
      if (full) { k.bar.scale.x = 1.3; return }
      p.grow += dt; k.bar.scale.x = Math.max(0.001, Math.min(1, p.grow / (k.grow * growMul(ki))) * 1.3)
      if (p.grow >= k.grow * growMul(ki)) {
        p.grow = 0
        const cr = { k: ki, pos: new THREE.Vector3(k.px + (Math.random() - 0.5) * 0.6, k.crop != null ? 0.3 : 1.2, k.pz + (k.crop != null ? 1.6 : 0)), t: 0, s: 0 }
        cr.from = cr.pos.clone(); cr.where = { type: 'pile', ki, i: p.pile.length }; p.pile.push(cr); crates.push(cr)
        if (p.machine) p.bump = 1
      }
    })
    // player
    const fwdX = -0.416, fwdZ = -0.909, rgX = -fwdZ, rgZ = fwdX
    const mx = rgX * jx - fwdX * jy, mz = rgZ * jx - fwdZ * jy
    moveChar(player, mx, mz, speed(), dt)
    pickT -= dt; if (pickT <= 0 && pickFromPiles(player, cap())) { pickT = 0.09; sfx.play('pop'); haptic(6) }
    dropT -= dt; if (dropT <= 0 && dropToTable(player)) { dropT = 0.08; sfx.note(520 + (tableStack.length % 24) * 20, 0.08, 0.025) }
    // collect money (cashier sends it straight to you)
    collectT -= dt
    if (pileBills.amount > 0 && (near(player, MONEY, 1.5) || has('cashier')) && collectT <= 0) {
      collectT = 0.05; const take = Math.min(pileBills.amount, Math.max(1, Math.ceil(pileBills.amount / 8)))
      pileBills.amount -= take; pileBills.n = Math.min(40, Math.ceil(pileBills.amount / 3))
      flyBill(new THREE.Vector3(MONEY.x, 0.4, MONEY.z), () => new THREE.Vector3(player.x, 1.2, player.z), () => addCash(take))
      sfx.note(880 + Math.random() * 200, 0.05, 0.02)
    }
    // pay pads
    payT -= dt
    for (const t of activePads()) {
      if (!near(player, t, 0.95) || cash <= 0) continue
      const stp = Math.min(cash, t.left, Math.max(1, Math.ceil((t.cost * dt) / 1.3)))
      cash -= stp; t.left -= stp; showCash()
      if (payT <= 0) { payT = 0.06; flyBill(new THREE.Vector3(player.x, 1.2, player.z), () => new THREE.Vector3(t.x, 0.1, t.z)); sfx.note(600 + (1 - t.left / t.cost) * 500, 0.05, 0.02) }
      drawPad(t)
      if (t.left <= 0) unlock(t)
    }
    // helpers
    for (const h of helpers) {
      if (h.mode === 'collect') {
        const ok = (ki) => ki >= 0 && prodOn(ki) && prods[ki].pile.length > 0
        if (!ok(h.tk)) { h.tk = -1; let bs = -1e9; prods.forEach((p, ki) => { if (!ok(ki)) return; const sc = p.pile.length * 10 - Math.hypot(KINDS[ki].x - h.x, KINDS[ki].z - h.z); if (sc > bs) { bs = sc; h.tk = ki } }) }
        if (h.stack.length >= 4 || (h.tk < 0 && h.stack.length)) { h.mode = 'deliver'; h.tk = -1 }
        else if (h.tk >= 0) {
          const k = KINDS[h.tk], tx = k.x + (k.x < 0 ? 0.75 : -0.75) * (TH.id === 'farm' ? 0 : 1) + (TH.id === 'farm' ? h.off * 0.5 : 0), tz = k.z + (TH.id === 'farm' ? 0.75 : h.off * 0.4)
          const dx = tx - h.x, dz = tz - h.z, d = Math.hypot(dx, dz)
          moveChar(h, d > 0.2 ? dx / d : 0, d > 0.2 ? dz / d : 0, 3.4, dt)
          h.pt -= dt; if (h.pt <= 0 && pickFromPiles(h, 4)) h.pt = 0.15
        } else moveChar(h, 0, 0, 0, dt)
      } else {
        const dp = has('stall') && tableStack.length >= 24 ? DROP2 : DROP, dx = dp.x + h.off * 0.6 - h.x, dz = dp.z - 0.2 - h.z, d = Math.hypot(dx, dz)
        moveChar(h, d > 0.5 ? dx / d : 0, d > 0.5 ? dz / d : 0, 3.4, dt)
        h.pt -= dt; if (h.pt <= 0 && dropToTable(h)) h.pt = 0.12
        if (!h.stack.length || (d < 0.6 && tableStack.length >= tableCap())) h.mode = 'collect'
      }
    }
    // customers
    spawnT -= dt
    const queued = customers.filter((c) => c.st === 'queue')
    const qmax = Math.min(14, 5 + lv('ads') * 2), gap = Math.pow(0.86, lv('ads'))
    if (spawnT <= 0 && queued.length < qmax) { spawnCustomer(); spawnT = (1.0 + Math.random() * 0.6) * gap }
    queued.forEach((c, i) => { const [tx, tz] = QPOS(i); const there = walkTo(c, tx, tz, dt, 3.4); if (there) c.yaw = i < lanes() ? Math.PI : tz > 5.5 ? Math.PI : -Math.PI / 2 })
    for (let li = 0; li < lanes(); li++) {
      const c = queued[li]
      if (!c || c.moving || Math.hypot(c.x - QPOS(li)[0], c.z - QPOS(li)[1]) > 0.1) continue
      c.wait += dt
      if (tableStack.length && c.wait > 0.12) {
        c.wait = 0
        const cr = tableStack.pop(); moveItem(cr, { type: 'cust', c, i: c.held.length }); c.held.push(cr); c.got++
        const v = priceOf(cr.k); c.bought += v; pileBills.amount += v; pileBills.n = Math.min(40, Math.ceil(pileBills.amount / 3)); sfx.note(880 + c.got * 120, 0.07, 0.03)
      }
      if (c.got >= c.want || (c.got > 0 && c.wait > 2.5)) {
        c.st = 'leave'; c.leg = 0; served++; updateGoal()
        if (served >= GOAL && !finished) levelDone()
        const [sx, sy] = page(c.x, 2.4 + c.got * 0.3, c.z); floatText(sx, sy, (c.vip ? '👑 ' : '') + '+$' + c.bought, c.vip ? '#ffd23f' : '#7dff6a', 30 + Math.min(14, c.got * 4))
      }
    }
    for (let i = customers.length - 1; i >= 0; i--) {
      const c = customers[i]; if (c.st !== 'leave') continue
      if (c.leg === 0 && walkTo(c, -1.2, 5.6, dt, 3.2)) c.leg = 1
      else if (c.leg === 1 && walkTo(c, -10, 9, dt, 3.2)) { for (const h of c.held) { const k = crates.indexOf(h); if (k >= 0) crates.splice(k, 1) } customers.splice(i, 1) }
    }
    for (const cr of crates) { if (cr.t < 1) cr.t = Math.min(1, cr.t + dt * 5.5); if (cr.s < 1) cr.s = Math.min(1, cr.s + dt * 4) }
    for (let i = bills.length - 1; i >= 0; i--) { const b = bills[i]; b.t += dt * 3.2; if (b.t >= 1) { b.done?.(); bills.splice(i, 1) } }
    prods.forEach((p, ki) => {
      if (!prodOn(ki)) return
      if (p.items) p.items.forEach((it, i) => { if (it.s < 1) it.s = Math.min(1, it.s + dt * (1.5 + (i % 6) * 0.1)) })
      if (p.machine) { if (p.ms < 1) p.ms = Math.min(1, p.ms + dt * 3); p.bump = Math.max(0, (p.bump || 0) - dt * 5); const s = 0.8 * (p.ms < 1 ? 0.4 + 0.6 * p.ms : 1) * (1 + p.bump * 0.06); p.machine.scale.set(s, s * (1 - p.bump * 0.04), s) }
    })
    saveT -= dt; if (saveT <= 0) { saveT = 3; persist() }
  }
  function persist() { if (finished || state === 'end') return; const partial = {}; TILES.forEach((t) => { if (!has(t.id) && t.left < t.cost) partial[t.id] = t.left }); store.set('farm:save', { lvl, theme: TH.id, cash, earned, bought: [...bought], partial, tLeft, served, rep: Object.fromEntries(REPS.map((r) => [r.id, r.lv])), repLeft: Object.fromEntries(REPS.map((r) => [r.id, r.left < r.cost ? r.left : 0])) }) }
  function timeUp() {
    state = 'end'; store.set('farm:save', null); feel('large', { stop: false, flash: 'rgba(255,0,40,.3)' })
    setTimeout(() => api.over(lvl, `Time's up! You served ${served}/${GOAL} customers. Upgrade faster to keep the queue moving.`), RM ? 200 : 700)
  }

  function addHelper(i) { const h = makeAnimated(HIRE_HUES[i % HIRE_HUES.length]); h.x = R.hire.x; h.z = R.hire.z; h.mode = 'collect'; h.pt = 0; h.off = ((i % 3) - 1) * 0.8; helpers.push(h); return h }
  function unlock(t) {
    if (t.rep) {
      t.lv++; sfx.play('combo'); feel('medium', { stop: false })
      if (t.id === 'hire') { addHelper(t.lv - 1); confetti?.() }
      repVisual(t.id)
      const msg = t.id === 'hire' ? `HELPER #${t.lv}!` : t.id === 'shop' ? `PRICES +${t.lv * 25}%!` : t.ki != null ? `${t.name.toUpperCase()} LV ${t.lv + 1}!` : `MORE CUSTOMERS! LV ${t.lv}`
      const [sx, sy] = page(t.x, 1, t.z); floatText(sx, sy, msg, '#ffd23f', 32)
      t.cost = repCost(t); t.left = t.cost; t.label = repLabel(t); drawPad(t); persist(); return
    }
    bought.add(t.id); t.m.visible = false; sfx.play('combo'); feel('medium', { stop: false })
    if (t.prod != null || /stall|shop/.test(t.id)) confetti?.()
    const [sx, sy] = page(t.x, 1, t.z); floatText(sx, sy, t.label.toUpperCase() + '!', '#ffd23f', 34)
    applyUnlock(t.id, true)
    updateGoal(); persist()
  }
  function levelDone() {
    finished = true; state = 'end'; setAct(player, 'cheer'); confetti?.(); feel('large', { stop: false })
    const used = TIME - tLeft, stars = tLeft > TIME * 0.35 ? 3 : tLeft > TIME * 0.12 ? 2 : 1
    setTimeout(() => { store.set('lvl:farm', lvl + 1); store.set('farm:save', null); api.level(lvl, `${TH.name}: ${GOAL} customers served in ${fmt(used)}! Next: ${THEMES[lvl % THEMES.length].name}.`, () => api.restart(), stars) }, RM ? 300 : 1600)
  }
  function repVisual(id) {
    if (id === 'shop' && lv('shop') >= 1) { if (!shopB) shopB = placeFn(S.market, 3.6, 8.2, 2.6, Math.PI); const s = 2.6 + Math.min(10, lv('shop')) * 0.12; shopB.scale.setScalar(s) }
    if (id === 'ads' && lv('ads') >= 1 && !adsB.length) adsB = [placeFn(S.crate, 9.3, 6.2, 0.5, 0.4), placeFn(S.well, 9.6, 7.8, 2.2, 0)]
  }
  function applyUnlock(id, anim) {
    const ki = KINDS.findIndex((k) => k.id === id)
    if (ki >= 0) { const p = prods[ki]; if (p.items && !anim) p.items.forEach((it) => (it.s = 1)); if (p.machine) { p.machine.visible = true; p.ms = anim ? 0 : 1 } }
    if (id === 'stall' && !table2) { decor.forEach((d) => scene.remove(d)); table2 = placeFn(S.table, TABLE2.x, TABLE2.z, 0.95) }
    if (id === 'cashier' && !cashier) { cashier = makeAnimated(190); cashier.x = MONEY.x - 1.1; cashier.z = MONEY.z - 0.2; cashier.yaw = 0.6; cashier.g.position.set(cashier.x, 0.03, cashier.z); cashier.g.rotation.y = cashier.yaw }
  }
  function updateGoal() {
    goalEl.textContent = 'Stand on a pad to buy upgrades or hire helpers'
    $('.prog p').textContent = `SERVE ${Math.min(served, GOAL)}/${GOAL} CUSTOMERS`
    $('.prog i').style.width = Math.min(100, (served / GOAL) * 100) + '%'
  }

  /* ---- draw ---- */
  function draw() {
    if (!itemKinds) return
    prods.forEach((p, ki) => { if (!p.items) return; const on = prodOn(ki); p.items.forEach((it, i) => { const s = on ? it.s * (0.62 + Math.sin(time * 2 + it.ph) * 0.02) : 0; ee.set(0, it.ry, Math.sin(time * 1.5 + it.ph) * 0.06); qq.setFromEuler(ee); vv.set(it.x, 0.14, it.z); ss.set(s, s, s); mm.compose(vv, qq, ss); p.plants.setMatrixAt(i, mm) }); p.plants.instanceMatrix.needsUpdate = true })
    itemKinds.forEach((c) => (c.n = 0))
    for (const cr of crates) {
      const to = itemPos(cr), e = cr.t < 1 ? 1 - Math.pow(1 - cr.t, 3) : 1
      cr.pos.lerpVectors(cr.from, to, e); if (cr.t < 1) cr.pos.y += Math.sin(cr.t * Math.PI) * 1.2
      const ck = itemKinds[cr.k]; if (ck.n >= 120) continue
      const sc = cr.s < 1 ? 0.3 + cr.s * 0.7 : 1; ee.set(0, itemYaw(cr), 0); qq.setFromEuler(ee); ss.set(sc, sc, sc); mm.compose(cr.pos, qq, ss); ck.m.setMatrixAt(ck.n++, mm)
    }
    itemKinds.forEach((c) => { c.m.count = c.n; c.m.instanceMatrix.needsUpdate = true })
    custKinds.forEach((k) => k.n.fill(0))
    for (const c of customers) {
      const ck = custKinds[c.v], f = c.moving ? Math.floor(time * 10 + c.ph) % 8 : 8, i = ck.n[f]++
      if (i >= 24) continue
      const s = c.vip ? 1.12 : 1
      ee.set(0, c.yaw, 0); qq.setFromEuler(ee); vv.set(c.x, 0, c.z); ss.set(s, s, s); mm.compose(vv, qq, ss); ck.meshes[f].setMatrixAt(i, mm)
    }
    custKinds.forEach((k) => k.meshes.forEach((m, f) => { m.count = Math.min(24, k.n[f]); m.instanceMatrix.needsUpdate = true }))
    let b = 0
    for (let i = 0; i < pileBills.n; i++) { const l = (i / 4) | 0, c = i % 4; ee.set(0, (c * 0.37) % 0.3 - 0.15, 0); qq.setFromEuler(ee); vv.set(MONEY.x - 0.34 + (c % 2) * 0.68, 0.08 + l * 0.075, MONEY.z - 0.2 + ((c / 2) | 0) * 0.4); ss.set(1, 1, 1); mm.compose(vv, qq, ss); billMesh.setMatrixAt(b++, mm) }
    for (const bl of bills) { const to = typeof bl.to === 'function' ? bl.to() : bl.to, e = bl.t; vv.lerpVectors(bl.from, to, e); vv.y += Math.sin(e * Math.PI) * 1.3; ee.set(bl.r + e * 6, bl.r, 0); qq.setFromEuler(ee); ss.set(0.8, 0.8, 0.8); mm.compose(vv, qq, ss); if (b < BILL_MAX + 60) billMesh.setMatrixAt(b++, mm) }
    billMesh.count = b; billMesh.instanceMatrix.needsUpdate = true
    for (const t of TILES) t.m.visible = false
    for (const r of REPS) r.m.visible = false
    if (state === 'play' || state === 'ready') for (const t of activePads()) { t.m.visible = true; const on = player && near(player, t, 0.95); const s = on ? 1.08 + Math.sin(time * 12) * 0.02 : 1 + Math.sin(time * 3) * 0.02; t.m.scale.set(s, s, 1) }
    KINDS.forEach((k, ki) => { const on = prodOn(ki); k.bar.visible = on; k.track.visible = on })
    {
      const tf = tableStack.length >= tableCap() && state === 'play'
      tfullEl.style.display = tf ? 'block' : 'none'
      if (tf) { const [sx, sy] = page(TABLE.x, 2.2 + 2 * STEP, TABLE.z), r = canvas.getBoundingClientRect(); tfullEl.style.transform = `translate(${sx - r.left - 50}px,${sy - r.top}px)` }
    }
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
  let W = 1, Hh = 1
  function layout() { W = wrap.clientWidth || 1; Hh = wrap.clientHeight || 1; renderer.setSize(W, Hh, false); camera.aspect = W / Hh; camera.fov = W / Hh < 0.6 ? 50 : 40; camera.updateProjectionMatrix() }
  const ro = new ResizeObserver(layout); ro.observe(wrap); layout()
  const camT = new THREE.Vector3(0, 0, -1), CAM = new THREE.Vector3(5.16, 13.92, 11.28)
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000); last = now
    step(dt)
    player?.mixer.update(dt); cashier?.mixer.update(dt); helpers.forEach((h) => h.mixer.update(dt))
    draw()
    if (player) camT.lerp(vv.set(Math.max(-3, Math.min(3, player.x)), 0, Math.max(-5, Math.min(1.6, player.z)) + 0.3), Math.min(1, dt * 4))
    const sh = shaker.sample(); camera.position.copy(camT).add(CAM); camera.position.x += sh.x; camera.position.y += sh.y; camera.lookAt(camT); camera.rotation.z += sh.roll
    sun.position.set(camT.x + 7, 16, camT.z + 6); sun.target.position.copy(camT)
    renderer.render(scene, camera)
    raf = requestAnimationFrame(frame)
  }
  raf = requestAnimationFrame(frame)
  api.score(lvl); showCash(); clockEl.textContent = '⏱ ' + fmt(tLeft)

  let alive = true
  loadAssets().then(({ farmer, farm }) => {
    if (!alive) return
    farmerG = farmer
    buildWorld(farm)
    bakeCustomers()
    player = makeAnimated(null); player.x = 0; player.z = -0.5; player.g.position.set(player.x, 0, player.z)
    for (const id of bought) applyUnlock(id, false)
    for (let i = 0; i < lv('hire'); i++) addHelper(i)
    repVisual('shop'); repVisual('ads')
    state = 'ready'; updateGoal()
    goEl.innerHTML = `<b>${TH.name.toUpperCase()}</b>serve ${GOAL} customers in ${fmt(TIME)}`
    if (new URLSearchParams(location.search).has('debug')) window.__fr = { helpers, bought, hire: R.hire, reps: R, vis: visibleTiles, get table() { return tableStack.length }, addCash: (v) => addCash(v), get cash() { return cash }, player, tiles: TILES, setTime: (v) => (tLeft = v), setServed: (v) => (served = v) }
  }).catch((e) => { console.error(e); goEl.innerHTML = '<b>OFFLINE?</b>could not load – tap restart' })

  return {
    key(k) { keys.add(k); keyVec(); begin() },
    stop() {
      useShaker(null); persist(); alive = false; cancelAnimationFrame(raf); ro.disconnect(); window.removeEventListener('keyup', onKeyUp)
      canvas.removeEventListener('pointerdown', onDown); canvas.removeEventListener('pointermove', onMove); canvas.removeEventListener('pointerup', onUp); canvas.removeEventListener('pointercancel', onUp)
      geos.forEach((g) => g.dispose()); mats.forEach((m) => m.dispose()); texs.forEach((t) => t.dispose()); envRT.dispose(); renderer.dispose(); wrap.remove()
    },
  }
}
