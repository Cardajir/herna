// @ts-nocheck
/* Zombie Road: run down a highway, auto-fire at the undead, shoot gates to make them better,
   smash ice blocks for weapon upgrades and take down the boss. Real KayKit models. */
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
const HALF = 4.2
let assetsP = null
function loadAssets() {
  if (assetsP) return assetsP
  const l = new GLTFLoader().setMeshoptDecoder(MeshoptDecoder), base = import.meta.env.BASE_URL + 'models/kk/'
  const get = (f) => new Promise((res, rej) => l.load(base + f, res, undefined, rej))
  assetsP = Promise.all([get('hero.glb'), get('zombie.glb'), get('boss.glb')]).then(([hero, zombie, boss]) => ({ hero, zombie, boss }))
  assetsP.catch(() => (assetsP = null))
  return assetsP
}
const UPPER = /spine|chest|neck|head|shoulder|arm|hand|wrist|handslot|clavicle/i
const part = (clip, upper) => { const c = clip.clone(); c.tracks = c.tracks.filter((t) => UPPER.test(t.name.split('.')[0]) === upper); return c }

const CSS = `
.zr{position:absolute;inset:0;touch-action:none;overflow:hidden}
.zr canvas{width:100%;height:100%;display:block;touch-action:none}
.zr .hp{position:absolute;left:12px;top:70px;display:flex;gap:4px;pointer-events:none}
.zr .hp i{width:28px;height:26px;transform:scale(.8);background:radial-gradient(circle at 30% 30%,#ff8a9a,#e8183e 60%);clip-path:path('M14 25C6 19 0 14 0 8A7 7 0 0 1 14 5 7 7 0 0 1 28 8C28 14 22 19 14 25Z');filter:drop-shadow(0 2px 0 #1a1440)}
.zr .hp i.off{background:#3a3550}
.zr .lv{position:absolute;left:0;right:0;top:10px;text-align:center;pointer-events:none;font:400 26px "Lilita One",sans-serif;color:#ffd23f;-webkit-text-stroke:6px #1a1440;paint-order:stroke fill}
.zr .bar{position:absolute;left:22%;right:22%;top:46px;height:12px;border-radius:99px;background:rgba(26,20,64,.45);border:3px solid #fff;overflow:hidden;pointer-events:none}
.zr .bar i{display:block;height:100%;width:0;background:linear-gradient(#ffe36b,#ffb300)}
.zr .stats{position:absolute;left:0;right:0;bottom:calc(12px + env(safe-area-inset-bottom));display:flex;justify-content:center;gap:8px;pointer-events:none}
.zr .stats b{font:400 17px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill;background:linear-gradient(#4b4470,#1a1440);border:3px solid #fff;border-radius:14px;padding:4px 10px;box-shadow:0 4px 0 rgba(0,0,0,.3)}
.zr .stats b.up{animation:zrup .45s cubic-bezier(.3,1.7,.5,1)}
@keyframes zrup{40%{transform:scale(1.35);background:linear-gradient(#7ee35a,#2fae3f)}}
.zr .boss{position:absolute;left:12%;right:12%;top:72px;display:none;pointer-events:none}
.zr .boss.on{display:block}
.zr .boss p{margin:0 0 3px;text-align:center;font:400 18px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill}
.zr .boss div{height:16px;border-radius:99px;background:#1a1440;border:3px solid #fff;overflow:hidden}
.zr .boss div i{display:block;height:100%;width:100%;background:linear-gradient(#ff7a92,#c4142f);transition:width .15s}
.zr .zgo{position:absolute;left:0;right:0;bottom:22%;text-align:center;pointer-events:none;font:400 24px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:6px #1a1440;paint-order:stroke fill;animation:zrb 1.1s ease-in-out infinite}
.zr .zgo b{display:block;font-size:44px;color:#ffd23f}
@keyframes zrb{50%{transform:translateY(-8px) scale(1.05)}}
.zr .hurt{position:absolute;inset:0;pointer-events:none;box-shadow:inset 0 0 90px 30px rgba(255,0,40,.0);transition:box-shadow .25s}
.zr .hurt.on{box-shadow:inset 0 0 90px 30px rgba(255,0,40,.55);transition:none}
`

export function mountZombie3D(stage, api) {
  const lvl = store.get('lvl:zombie', 1)
  const q = effectiveQuality(), hi = q !== 'low'
  if (!document.getElementById('zrcss')) { const s = document.createElement('style'); s.id = 'zrcss'; s.textContent = CSS; document.head.append(s) }
  const wrap = document.createElement('div'); wrap.className = 'zr'
  wrap.innerHTML = `<canvas></canvas><div class="hurt"></div><div class="hp"><i></i><i></i><i></i><i></i><i></i></div><div class="lv">LEVEL ${lvl}</div><div class="bar"><i></i></div><div class="boss"><p>BOSS</p><div><i></i></div></div><div class="stats"><b class="sd">DMG 1</b><b class="sr">RATE 4</b><b class="sg">GUNS 1</b></div><div class="zgo"><b>LOADING…</b>arming the survivor</div>`
  stage.append(wrap)
  const $ = (s) => wrap.querySelector(s)
  const canvas = $('canvas'), goEl = $('.zgo'), barFill = $('.bar i'), bossBox = $('.boss'), bossFill = $('.boss div i'), hurtEl = $('.hurt')

  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' })
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, q === 'high' ? 2 : 1.4))
  renderer.outputColorSpace = THREE.SRGBColorSpace
  renderer.toneMapping = THREE.NeutralToneMapping ?? THREE.ACESFilmicToneMapping
  renderer.toneMappingExposure = 0.95
  renderer.shadowMap.enabled = hi; renderer.shadowMap.type = THREE.PCFSoftShadowMap
  const scene = new THREE.Scene()
  const SKY = new THREE.Color('#b8c6d6'); scene.background = SKY; scene.fog = new THREE.Fog(SKY, 30, 70)
  const pmrem = new THREE.PMREMGenerator(renderer), envRT = pmrem.fromScene(new RoomEnvironment(), 0.04)
  scene.environment = envRT.texture; scene.environmentIntensity = 0.3; pmrem.dispose()
  scene.add(new THREE.HemisphereLight(0xeef4ff, 0x5a6270, 1.0))
  const sun = new THREE.DirectionalLight(0xfff2e0, 2.0)
  sun.castShadow = hi; sun.shadow.mapSize.set(1024, 1024)
  Object.assign(sun.shadow.camera, { left: -10, right: 10, top: 14, bottom: -14, near: 1, far: 60 }); sun.shadow.bias = -0.0006; sun.shadow.radius = 4
  scene.add(sun, sun.target)
  const camera = new THREE.PerspectiveCamera(55, 1, 0.1, 200)

  const geos = [], mats = [], texs = []
  const G = (g) => (geos.push(g), g), M = (m) => (mats.push(m), m), T = (t) => (texs.push(t), t)
  const mm = new THREE.Matrix4(), qq = new THREE.Quaternion(), vv = new THREE.Vector3(), ss = new THREE.Vector3(), ee = new THREE.Euler()

  /* ---- level ---- */
  const ROWS = 6 + Math.min(lvl, 10), GAP = 15, END = 22 + ROWS * GAP + 10
  const stat = { dmg: 1, rate: 4, guns: 1 }
  const gates = [], blocks = [], hordes = []
  const TYPES = ['dmg', 'rate', 'guns']
  for (let i = 0; i < ROWS; i++) {
    const z = 22 + i * GAP
    const sides = [-1, 1].map((sx) => sx * (HALF / 2))
    const kind = i % 3
    if (kind === 0 || kind === 2) {
      // a gate on one side, an ice block (or second gate) on the other
      const t1 = TYPES[(Math.random() * 3) | 0], v1 = -((1 + Math.random() * (1 + lvl / 2)) | 0)
      gates.push({ x: sides[0], z, w: HALF - 0.3, type: t1, v: t1 === 'guns' ? -1 : v1, prog: 0 })
      if (Math.random() < 0.5) blocks.push({ x: sides[1], z, hp: 8 + ((Math.random() * (10 + lvl * 8)) | 0), reward: TYPES[(Math.random() * 3) | 0] })
      else { const t2 = TYPES[(Math.random() * 3) | 0]; gates.push({ x: sides[1], z, w: HALF - 0.3, type: t2, v: t2 === 'guns' ? 0 : 1 + ((Math.random() * 2) | 0), prog: 0 }) }
      if (Math.random() < 0.5) { const g = gates[gates.length - 1]; g.x *= -1; const b = blocks[blocks.length - 1]; if (b && b.z === z) b.x *= -1 }
    }
    if (kind !== 0) hordes.push({ z: z + GAP / 2, n: 3 + Math.min(16, lvl * 2 + (i >> 1)), hp: 1 + Math.floor((lvl - 1 + i) / 4) })
  }
  const bossHp = 70 + lvl * 45

  /* ---- road ---- */
  function paint(w, h, base, fn) { const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'); g.fillStyle = base; g.fillRect(0, 0, w, h); fn(g, w, h); const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4; return t }
  const LEN = END + 40
  const roadTex = paint(256, 512, '#8f99a6', (g, w, h) => {
    for (let i = 0; i < 3000; i++) { g.fillStyle = Math.random() < 0.5 ? 'rgba(255,255,255,.07)' : 'rgba(0,0,0,.08)'; g.fillRect(Math.random() * w, Math.random() * h, 2, 2) }
    for (let i = 0; i < 6; i++) { const x = Math.random() * w, y = Math.random() * h, gr = g.createRadialGradient(x, y, 0, x, y, 50); gr.addColorStop(0, 'rgba(0,0,0,.12)'); gr.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = gr; g.fillRect(x - 50, y - 50, 100, 100) }
    g.fillStyle = 'rgba(255,255,255,.85)'; g.fillRect(w / 2 - 4, 40, 8, 180); g.fillRect(6, 0, 7, h); g.fillRect(w - 13, 0, 7, h)
  })
  roadTex.repeat.set(1, LEN / 10)
  const road = new THREE.Mesh(G(new THREE.PlaneGeometry(HALF * 2 + 0.6, LEN)), M(new THREE.MeshStandardMaterial({ map: roadTex, roughness: 0.85 })))
  road.rotation.x = -Math.PI / 2; road.position.set(0, 0, -LEN / 2 + 12); road.receiveShadow = true; scene.add(road)
  const deck = new THREE.Mesh(G(new THREE.BoxGeometry(HALF * 2 + 2.4, 1.4, LEN)), M(new THREE.MeshStandardMaterial({ color: 0x9aa3ae, roughness: 0.8 })))
  deck.position.set(0, -0.72, -LEN / 2 + 12); scene.add(deck)
  // guard rails
  {
    const n = Math.ceil(LEN / 2.5)
    const post = new THREE.InstancedMesh(G(new THREE.BoxGeometry(0.16, 0.7, 0.16)), M(new THREE.MeshStandardMaterial({ color: 0xd9dee6, metalness: 0.6, roughness: 0.35 })), n * 2)
    for (let i = 0; i < n; i++) for (const sx of [-1, 1]) { mm.makeTranslation(sx * (HALF + 0.55), 0.35, 12 - i * 2.5); post.setMatrixAt(i * 2 + (sx > 0 ? 1 : 0), mm) }
    post.castShadow = hi; scene.add(post)
    const railM = M(new THREE.MeshStandardMaterial({ color: 0xeef2f7, metalness: 0.7, roughness: 0.25 }))
    for (const sx of [-1, 1]) for (const y of [0.45, 0.68]) { const r = new THREE.Mesh(G(new RoundedBoxGeometry(0.12, 0.14, LEN, 1, 0.05)), railM); r.position.set(sx * (HALF + 0.5), y, -LEN / 2 + 12); r.castShadow = hi; scene.add(r) }
  }

  /* ---- text panels ---- */
  const LABEL = { dmg: 'DMG', rate: 'RATE', guns: 'GUNS' }
  function panel(w, h) {
    const c = document.createElement('canvas'); c.width = 512; c.height = Math.round(512 * (h / w)); const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4
    return { c, g: c.getContext('2d'), t }
  }
  function drawGate(gt) {
    const { c, g, t } = gt.pan, W = c.width, H = c.height, good = gt.v > 0
    const gr = g.createLinearGradient(0, 0, 0, H)
    if (good) { gr.addColorStop(0, '#7cc4ff'); gr.addColorStop(0.5, '#2f86ff'); gr.addColorStop(1, '#1c4fd8') } else { gr.addColorStop(0, '#ff9aa5'); gr.addColorStop(0.5, '#ff3b55'); gr.addColorStop(1, '#c4142f') }
    g.fillStyle = gr; g.fillRect(0, 0, W, H)
    g.fillStyle = 'rgba(255,255,255,.5)'; g.fillRect(0, 0, W, H * 0.12)
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'
    g.font = `${H * 0.3}px "Lilita One", sans-serif`; g.lineWidth = H * 0.07; g.strokeStyle = good ? '#14237a' : '#6a0b1e'
    g.strokeText(LABEL[gt.type], W / 2, H * 0.3); g.fillStyle = '#fff'; g.fillText(LABEL[gt.type], W / 2, H * 0.3)
    const txt = (gt.v > 0 ? '+' : '') + gt.v
    g.font = `${H * 0.5}px "Lilita One", sans-serif`; g.lineWidth = H * 0.1; g.strokeText(txt, W / 2, H * 0.7); g.fillText(txt, W / 2, H * 0.7)
    t.needsUpdate = true
  }
  function drawBlock(b) {
    const { c, g, t } = b.pan, W = c.width, H = c.height
    g.clearRect(0, 0, W, H)
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'
    g.font = `${H * 0.22}px "Lilita One", sans-serif`; g.lineWidth = H * 0.05; g.strokeStyle = '#0b3d66'
    const rw = '+' + (b.reward === 'guns' ? '1 GUN' : b.reward === 'dmg' ? '2 DMG' : '2 RATE')
    g.strokeText(rw, W / 2, H * 0.2); g.fillStyle = '#ffe36b'; g.fillText(rw, W / 2, H * 0.2)
    g.font = `${H * 0.5}px "Lilita One", sans-serif`; g.lineWidth = H * 0.1; g.strokeText(String(Math.max(0, Math.ceil(b.hp))), W / 2, H * 0.62); g.fillStyle = '#fff'; g.fillText(String(Math.max(0, Math.ceil(b.hp))), W / 2, H * 0.62)
    t.needsUpdate = true
  }
  const capGeo = G(new RoundedBoxGeometry(0.34, 1.6, 0.5, 2, 0.12)), gatePlane = G(new THREE.PlaneGeometry(1, 1))
  const capM = M(new THREE.MeshPhysicalMaterial({ color: 0x1b2a6b, roughness: 0.3, clearcoat: 1 }))
  for (const gt of gates) {
    gt.pan = panel(gt.w, 1.5)
    const g = new THREE.Group(); g.position.set(gt.x, 0, -gt.z); scene.add(g)
    const m = new THREE.Mesh(gatePlane, M(new THREE.MeshBasicMaterial({ map: gt.pan.t, transparent: true, opacity: 0.92, side: THREE.DoubleSide })))
    m.scale.set(gt.w, 1.5, 1); m.position.y = 0.95; m.rotation.x = -0.25; g.add(m)
    for (const sx of [-1, 1]) { const cp = new THREE.Mesh(capGeo, capM); cp.position.set(sx * (gt.w / 2 + 0.1), 0.8, 0); cp.castShadow = hi; g.add(cp) }
    gt.g = g; gt.face = m; drawGate(gt)
  }
  const iceM = M(new THREE.MeshPhysicalMaterial({ color: 0x9fdcff, roughness: 0.08, metalness: 0, transparent: true, opacity: 0.82, clearcoat: 1, emissive: 0x2a7bbf, emissiveIntensity: 0.25 }))
  const iceGeo = G(new RoundedBoxGeometry(1, 1, 1, 3, 0.12))
  for (const b of blocks) {
    b.max = b.hp; b.w = HALF - 0.5; b.pan = panel(b.w, 1.6)
    const g = new THREE.Group(); g.position.set(b.x, 0, -b.z); scene.add(g)
    const m = new THREE.Mesh(iceGeo, iceM); m.scale.set(b.w, 1.6, 1.4); m.position.y = 0.8; m.castShadow = hi; g.add(m)
    const f = new THREE.Mesh(gatePlane, M(new THREE.MeshBasicMaterial({ map: b.pan.t, transparent: true }))); f.scale.set(b.w, 1.6, 1); f.position.set(0, 0.85, 0.72); g.add(f)
    b.g = g; b.box = m; drawBlock(b)
  }

  /* ---- bullets ---- */
  const MAXB = 260
  const bulletMesh = new THREE.InstancedMesh(G(new THREE.CapsuleGeometry(0.07, 0.45, 3, 6)), M(new THREE.MeshBasicMaterial({ color: 0xffd36b })), MAXB)
  bulletMesh.frustumCulled = false; scene.add(bulletMesh)
  const bullets = []
  /* ---- shards ---- */
  const MAXP = 500
  const shards = new THREE.InstancedMesh(G(new THREE.BoxGeometry(0.15, 0.15, 0.15)), M(new THREE.MeshStandardMaterial({ roughness: 0.4, emissive: 0xffffff, emissiveIntensity: 0.1 })), MAXP)
  shards.frustumCulled = false
  const P = Array.from({ length: MAXP }, () => ({ life: 0 })), tc = new THREE.Color()
  for (let i = 0; i < MAXP; i++) { shards.setColorAt(i, tc.set('#fff')); mm.makeScale(0, 0, 0); shards.setMatrixAt(i, mm) }
  scene.add(shards)
  let pn = 0
  function shatter(x, y, z, color, n = 6, power = 1) {
    if (RM) return
    for (let k = 0; k < n; k++) { const i = pn; pn = (pn + 1) % MAXP; const a = Math.random() * 6.28, s = (1.5 + Math.random() * 3) * power; Object.assign(P[i], { life: 1, max: 0.5 + Math.random() * 0.4, x, y, z, vx: Math.cos(a) * s, vy: 2 + Math.random() * 5 * power, vz: Math.sin(a) * s, r: Math.random() * 6, s: 0.6 + Math.random() * 0.9 }); shards.setColorAt(i, tc.set(color)) }
    shards.instanceColor.needsUpdate = true
  }
  function stepShards(dt) { for (let i = 0; i < MAXP; i++) { const p = P[i]; if (p.life <= 0) continue; p.life -= dt / p.max; p.vy -= 18 * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; p.r += dt * 9; const sc = Math.max(0, p.life) * p.s; ee.set(p.r, p.r * 0.7, 0); qq.setFromEuler(ee); vv.set(p.x, p.y, p.z); ss.set(sc, sc, sc); mm.compose(vv, qq, ss); shards.setMatrixAt(i, mm) } shards.instanceMatrix.needsUpdate = true }

  /* ---- characters ---- */
  let hero = null, heroMixer = null, heroActs = {}, zKind = null, boss = null, bossMixer = null, bossActs = {}
  const zombies = []
  function bakeWalk(gltf, clipName, height) {
    const clip = THREE.AnimationClip.findByName(gltf.animations, clipName) || gltf.animations[0]
    const mixer = new THREE.AnimationMixer(gltf.scene), frames = []
    let map = null
    for (let i = 0; i < 8; i++) { mixer.stopAllAction(); const a = mixer.clipAction(clip); a.reset().play(); a.paused = true; a.time = (i / 8) * clip.duration; mixer.update(0); const b = bakeMeshes(gltf.scene); map = map || b.map; frames.push(b.geo) }
    frames[0].computeBoundingBox(); const bb = frames[0].boundingBox, sc = height / (bb.max.y - bb.min.y), drop = -bb.min.y
    frames.forEach((g) => { g.translate(0, drop, 0); g.scale(sc, sc, sc); G(g) })
    const mat = M(new THREE.MeshStandardMaterial({ map, roughness: 0.65 }))
    const meshes = frames.map((g) => { const m = new THREE.InstancedMesh(g, mat, 140); m.count = 0; m.frustumCulled = false; m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(m); return m })
    for (const m of meshes) for (let i = 0; i < 140; i++) m.setColorAt(i, tc.set('#ffffff'))
    return { meshes, n: new Array(8).fill(0) }
  }
  function setupHero(gltf) {
    hero = gltf.scene
    hero.traverse((o) => { if (o.isMesh) { o.castShadow = hi; if (/Knife|1H_Crossbow|Throwable/.test(o.name)) o.visible = false } })
    const bb = new THREE.Box3().setFromObject(hero), sc = 1.75 / (bb.max.y - bb.min.y); hero.scale.setScalar(sc)
    hero.rotation.y = Math.PI; scene.add(hero)
    heroMixer = new THREE.AnimationMixer(hero)
    const clip = (n) => THREE.AnimationClip.findByName(gltf.animations, n)
    heroActs.legs = heroMixer.clipAction(part(clip('Running_A'), false))
    heroActs.aim = heroMixer.clipAction(part(clip('2H_Ranged_Aiming'), true))
    heroActs.die = heroMixer.clipAction(clip('Death_A')); heroActs.die.setLoop(THREE.LoopOnce, 1); heroActs.die.clampWhenFinished = true
    heroActs.cheer = heroMixer.clipAction(clip('Cheer'))
    heroActs.legs.play(); heroActs.aim.play(); heroActs.legs.paused = true
  }
  function setupBoss(gltf) {
    boss = gltf.scene
    boss.traverse((o) => { if (o.isMesh) o.castShadow = hi })
    const bb = new THREE.Box3().setFromObject(boss), sc = 3.6 / (bb.max.y - bb.min.y); boss.scale.setScalar(sc)
    boss.position.set(0, 0, -END - 2); scene.add(boss)
    bossMixer = new THREE.AnimationMixer(boss)
    const clip = (n) => THREE.AnimationClip.findByName(gltf.animations, n)
    bossActs.walk = bossMixer.clipAction(clip('Walking_D_Skeletons') || clip('Walking_A'))
    bossActs.taunt = bossMixer.clipAction(clip('Taunt')); bossActs.hit = bossMixer.clipAction(clip('Hit_A')); bossActs.hit.setLoop(THREE.LoopOnce, 1)
    bossActs.attack = bossMixer.clipAction(clip('1H_Melee_Attack_Chop'))
    bossActs.die = bossMixer.clipAction(clip('Death_A')); bossActs.die.setLoop(THREE.LoopOnce, 1); bossActs.die.clampWhenFinished = true
    bossActs.taunt.play()
  }

  /* ---- state ---- */
  let state = 'loading', hx = 0, thx = 0, hz = 0, time = 0, hearts = 5, fireT = 0, shake = 0, raf = 0, last = performance.now(), drag = null, bHp = bossHp, bossZ = -END - 2, bossOn = false
  const SPD = 6.2
  function statUI(k) { $('.sd').textContent = 'DMG ' + stat.dmg; $('.sr').textContent = 'RATE ' + stat.rate; $('.sg').textContent = 'GUNS ' + stat.guns; if (k) { const e = $('.s' + k[0]); e.classList.remove('up'); void e.offsetWidth; e.classList.add('up') } }
  function hpUI() { wrap.querySelectorAll('.hp i').forEach((e, i) => e.classList.toggle('off', i >= hearts)) }
  function applyStat(type, v) {
    if (type === 'dmg') stat.dmg = Math.max(1, stat.dmg + v)
    if (type === 'rate') stat.rate = Math.max(2, Math.min(14, stat.rate + v))
    if (type === 'guns') stat.guns = Math.max(1, Math.min(6, stat.guns + v))
    statUI(type)
  }
  function screen(x, y, z) { const v = new THREE.Vector3(x, y, z).project(camera), r = canvas.getBoundingClientRect(); return [r.left + ((v.x + 1) / 2) * r.width, r.top + ((1 - v.y) / 2) * r.height] }
  function hurt() {
    hearts--; hpUI(); shake = 0.35; sfx.play('bad'); hurtEl.classList.add('on'); setTimeout(() => hurtEl.classList.remove('on'), 120)
    if (hearts <= 0) lose('The undead got you.')
  }
  function lose(msg) {
    if (state === 'end') return
    state = 'end'; sfx.play('lose')
    heroActs.aim?.stop(); heroActs.legs?.stop(); heroActs.die?.reset().play()
    setTimeout(() => api.over(lvl, msg), RM ? 300 : 1400)
  }
  function win() {
    if (state === 'end') return
    state = 'end'; sfx.play('win'); confetti()
    bossActs.walk?.stop(); bossActs.attack?.stop(); bossActs.die?.reset().play()
    heroActs.aim?.stop(); heroActs.legs?.stop(); heroActs.cheer?.reset().play()
    store.set('lvl:zombie', lvl + 1)
    const [sx, sy] = screen(0, 4, bossZ); floatText(sx, sy, 'BOSS DOWN!', '#ffd23f', 48)
    setTimeout(() => api.level(lvl, `Boss defeated with ${hearts} heart${hearts === 1 ? '' : 's'} left.`, () => api.restart(), hearts), RM ? 300 : 1800)
  }

  function spawnHorde(h) {
    h.spawned = true
    for (let i = 0; i < h.n; i++) zombies.push({ x: (Math.random() - 0.5) * (HALF * 2 - 1), z: -h.z - Math.random() * 6, hp: h.hp, max: h.hp, ph: Math.random() * 8, flash: 0, sp: 0.7 + Math.random() * 0.4, alive: true })
  }
  function fire() {
    const n = stat.guns, spread = 0.32
    let tx = null, best = 18
    for (const z of zombies) if (z.alive && z.z < hz && hz - z.z < 10) { const dd = hz - z.z + Math.abs(z.x - hx) * 0.5; if (dd < best) { best = dd; tx = z.x } }
    if (tx === null && bossOn) tx = 0
    for (let k = 0; k < n; k++) { if (bullets.length >= MAXB) break; const x0 = hx + (k - (n - 1) / 2) * spread; bullets.push({ x: x0, y: 0.95, z: hz - 0.6, life: 1.1, tx: tx === null ? null : tx + (x0 - hx) * 0.6 }) }
    sfx.play('pop')
  }

  function step(dt) {
    time += dt
    hx += (thx - hx) * Math.min(1, dt * 12)
    if (state !== 'run' && state !== 'boss') return
    if (state === 'run') {
      hz -= SPD * dt
      if (-hz >= END - 16) { state = 'boss'; bossOn = true; bossBox.classList.add('on'); bossActs.taunt?.stop(); bossActs.walk?.reset().play(); heroActs.legs.paused = true; sfx.play('clash') }
    }
    barFill.style.width = Math.min(100, (-hz / (END - 16)) * 100) + '%'
    // shoot
    fireT -= dt
    if (fireT <= 0) { fire(); fireT = 1 / stat.rate }
    // hordes wake up as you approach
    for (const h of hordes) if (!h.spawned && h.z + hz < 34) spawnHorde(h)
    // bullets
    for (let i = bullets.length - 1; i >= 0; i--) {
      const b = bullets[i]; b.z -= 38 * dt; b.life -= dt; if (b.tx !== null) b.x += (b.tx - b.x) * Math.min(1, dt * 7)
      let hit = false
      for (const gt of gates) { if (gt.passed || Math.abs(b.z + gt.z) > 0.35 || Math.abs(b.x - gt.x) > gt.w / 2) continue
        hit = true; gt.prog += 1; const need = gt.type === 'guns' ? 4 : 1
        if (gt.prog >= need) { gt.prog = 0; gt.v += 1; drawGate(gt); gt.face.scale.y = 1.7 } shatter(b.x, 1, b.z, gt.v > 0 ? '#7cc4ff' : '#ff8a9a', 1, 0.5); break }
      if (!hit) for (const bl of blocks) { if (bl.dead || Math.abs(b.z + bl.z) > 0.75 || Math.abs(b.x - bl.x) > bl.w / 2) continue
        hit = true; bl.hp -= stat.dmg; bl.box.scale.x = bl.w * 1.04; shatter(b.x, 1, b.z + 0.7, '#cfeeff', 1, 0.6)
        if (bl.hp <= 0) { bl.dead = true; shatter(bl.x, 1, -bl.z, '#bfe8ff', 30, 1.4); scene.remove(bl.g); applyStat(bl.reward, bl.reward === 'guns' ? 1 : 2); const [sx, sy] = screen(bl.x, 2, -bl.z); floatText(sx, sy, bl.reward === 'guns' ? '+1 GUN!' : bl.reward === 'dmg' ? '+2 DMG!' : '+2 RATE!', '#ffe36b', 34); sfx.play('combo') }
        else if ((time * 20) % 2 < 1) drawBlock(bl)
        break }
      if (!hit) for (const z of zombies) { if (!z.alive || Math.abs(b.z - z.z) > 0.45 || Math.abs(b.x - z.x) > 0.42) continue
        hit = true; z.hp -= stat.dmg; z.flash = 0.12
        if (z.hp <= 0) { z.alive = false; shatter(z.x, 0.8, z.z, '#e8e2d0', 8, 1); shatter(z.x, 0.8, z.z, '#5a5f6a', 4, 1) }
        break }
      if (!hit && boss && bossOn && Math.abs(b.z - bossZ) < 1 && Math.abs(b.x) < 1.6) { hit = true; bHp -= stat.dmg; bossFill.style.width = Math.max(0, (bHp / bossHp) * 100) + '%'; shatter(b.x, 2 + Math.random() * 1.5, bossZ + 0.8, '#ffd36b', 1, 0.6); if (Math.random() < 0.08) bossActs.hit?.reset().play(); if (bHp <= 0) { shatter(0, 2, bossZ, '#e8e2d0', 60, 2); shake = 0.6; win() } }
      if (hit || b.life <= 0) bullets.splice(i, 1)
    }
    // hero passes through gates and runs into blocks
    for (const gt of gates) if (!gt.passed && -gt.z >= hz - 0.2 && -gt.z <= hz + 0.3) { gt.passed = true; if (Math.abs(hx - gt.x) < gt.w / 2 + 0.2) { applyStat(gt.type, gt.v); const [sx, sy] = screen(hx, 2, hz); floatText(sx, sy, `${LABEL[gt.type]} ${gt.v > 0 ? '+' : ''}${gt.v}`, gt.v > 0 ? '#5dff8a' : '#ff5a6e', 38); sfx.play(gt.v > 0 ? 'gate' : 'bad'); gt.g.visible = false; shatter(gt.x, 1, -gt.z, gt.v > 0 ? '#5aa8ff' : '#ff5a6e', 20, 1) } }
    for (const bl of blocks) if (!bl.dead && Math.abs(-bl.z - hz) < 0.9 && Math.abs(hx - bl.x) < bl.w / 2 + 0.3) { bl.dead = true; scene.remove(bl.g); shatter(bl.x, 1, -bl.z, '#bfe8ff', 30, 1.4); hurt() }
    // zombies shamble toward you
    for (const z of zombies) {
      if (!z.alive) continue
      const dz = hz - z.z, dx = hx - z.x, d = Math.hypot(dx, dz)
      if (dz > 0 && d < 30) { z.z += (dz / d) * z.sp * dt * 1.1; z.x += (dx / d) * z.sp * dt * 0.6 }
      z.flash = Math.max(0, z.flash - dt)
      if (d < 0.65) { z.alive = false; shatter(z.x, 0.8, z.z, '#e8e2d0', 8, 1); hurt() }
      if (z.z > hz + 4) z.alive = false
    }
    // boss
    if (bossOn && boss && state === 'boss') {
      bossZ += 1.15 * dt; boss.position.z = bossZ
      if (bossZ > hz - 2.2) { bossActs.walk?.stop(); bossActs.attack?.play(); lose('The boss reached you.') }
    }
  }

  function drawZombies() {
    if (!zKind) return
    zKind.n.fill(0)
    for (const z of zombies) {
      if (!z.alive || Math.abs(z.z - hz) > 45) continue
      const f = Math.floor(time * 8 + z.ph) % 8, m = zKind.meshes[f], i = zKind.n[f]++
      ee.set(0, Math.atan2(hx - z.x, hz - z.z), 0); qq.setFromEuler(ee); vv.set(z.x, 0, z.z); ss.set(1, 1, 1); mm.compose(vv, qq, ss); m.setMatrixAt(i, mm)
      m.setColorAt(i, tc.set(z.flash > 0 ? '#ff4040' : '#ffffff'))
    }
    zKind.meshes.forEach((m, f) => { m.count = zKind.n[f]; m.instanceMatrix.needsUpdate = true; if (m.instanceColor) m.instanceColor.needsUpdate = true })
  }
  function drawBullets() {
    let k = 0
    for (const b of bullets) { vv.set(b.x, b.y, b.z); ee.set(Math.PI / 2, 0, 0); qq.setFromEuler(ee); ss.set(1, 1, 1); mm.compose(vv, qq, ss); bulletMesh.setMatrixAt(k++, mm) }
    bulletMesh.count = k; bulletMesh.instanceMatrix.needsUpdate = true
  }

  /* ---- input ---- */
  function begin() { if (state !== 'ready') return; state = 'run'; goEl.remove(); heroActs.legs.paused = false; sfx.play('whoosh') }
  function onDown(e) { drag = { x: e.clientX, h: thx }; try { canvas.setPointerCapture(e.pointerId) } catch {} begin() }
  function onMove(e) { if (!drag) return; thx = Math.max(-HALF + 0.6, Math.min(HALF - 0.6, drag.h + ((e.clientX - drag.x) / (W * 0.5)) * HALF)) }
  const onUp = () => (drag = null)
  canvas.addEventListener('pointerdown', onDown); canvas.addEventListener('pointermove', onMove); canvas.addEventListener('pointerup', onUp); canvas.addEventListener('pointercancel', onUp)

  /* ---- loop ---- */
  let W = 1, H = 1
  function layout() { W = wrap.clientWidth || 1; H = wrap.clientHeight || 1; renderer.setSize(W, H, false); camera.aspect = W / H; camera.fov = W / H < 0.6 ? 58 : 48; camera.updateProjectionMatrix() }
  const ro = new ResizeObserver(layout); ro.observe(wrap); layout()
  const camPos = new THREE.Vector3(0, 11, 7), look = new THREE.Vector3()
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000); last = now
    step(dt)
    heroMixer?.update(dt); bossMixer?.update(dt)
    if (hero) { hero.position.set(hx, 0, hz); hero.rotation.y = Math.PI + (thx - hx) * -0.25 }
    drawZombies(); drawBullets(); stepShards(dt)
    for (const gt of gates) if (gt.face.scale.y > 1.5) gt.face.scale.y = Math.max(1.5, gt.face.scale.y - dt * 2)
    for (const bl of blocks) if (!bl.dead && bl.box.scale.x > bl.w) bl.box.scale.x = Math.max(bl.w, bl.box.scale.x - dt * 0.5)
    const extra = state === 'boss' || (state === 'end' && bossOn) ? 3 : 0
    camPos.lerp(vv.set(hx * 0.3, 10.5 + extra, hz + 6.5 + extra * 0.6), Math.min(1, dt * 5))
    camera.position.copy(camPos)
    if (shake > 0 && !RM) { shake = Math.max(0, shake - dt); camera.position.x += (Math.random() - 0.5) * shake; camera.position.y += (Math.random() - 0.5) * shake }
    look.set(hx * 0.2, 0, hz - 7 - extra); camera.lookAt(look)
    sun.position.set(hx + 5, 15, hz + 6); sun.target.position.set(hx, 0, hz - 5)
    renderer.render(scene, camera)
    raf = requestAnimationFrame(frame)
  }
  raf = requestAnimationFrame(frame)
  api.score(lvl); hpUI(); statUI()

  let alive = true
  loadAssets().then(({ hero: h, zombie, boss: b }) => {
    if (!alive) return
    setupHero(SkeletonUtils.clone ? { scene: SkeletonUtils.clone(h.scene), animations: h.animations } : h)
    zKind = bakeWalk(zombie, 'Walking_D_Skeletons', 1.45)
    setupBoss({ scene: SkeletonUtils.clone(b.scene), animations: b.animations })
    state = 'ready'
    goEl.innerHTML = '<b>DRAG TO MOVE</b>your gun fires by itself'
  }).catch(() => (goEl.innerHTML = '<b>OFFLINE?</b>could not load – tap restart'))

  return {
    key(k) { if (k === 'ArrowLeft' || k === 'a') thx = Math.max(-HALF + 0.6, thx - 1.4); if (k === 'ArrowRight' || k === 'd') thx = Math.min(HALF - 0.6, thx + 1.4); begin() },
    stop() {
      alive = false; cancelAnimationFrame(raf); ro.disconnect()
      canvas.removeEventListener('pointerdown', onDown); canvas.removeEventListener('pointermove', onMove); canvas.removeEventListener('pointerup', onUp); canvas.removeEventListener('pointercancel', onUp)
      geos.forEach((g) => g.dispose()); mats.forEach((m) => m.dispose()); texs.forEach((t) => t.dispose()); envRT.dispose(); renderer.dispose(); wrap.remove()
    },
  }
}
