// @ts-nocheck
/* Crowd Run in real 3D, Count Masters style: a floating runway over the sea, a crowd of
   glossy runners, glass gates, crowd-vs-crowd fights and a brick tower that explodes. */
import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js'
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js'
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js'
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js'
import { sfx } from '../audio'
import { effectiveQuality } from '../meta'
import { store } from '../storage'
import { floatText, confetti } from '../classic/engine'

const RM = matchMedia('(prefers-reduced-motion: reduce)').matches
const BLUE = '#2f7bff', RED = '#ff2d55'
const HALF = 3.4, GAP = 17, MAXU = 110, SPACING = 0.42

const CSS = `
.c3{position:absolute;inset:0;touch-action:none;overflow:hidden}
.c3 canvas{width:100%;height:100%;display:block;touch-action:none}
.c3 .tag{position:absolute;left:0;top:0;pointer-events:none;font:400 22px/1 "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:5px #1a1440;paint-order:stroke fill;padding:5px 12px 6px;border-radius:999px;border:3px solid #fff;box-shadow:0 4px 0 rgba(0,0,0,.25);white-space:nowrap;will-change:transform}
.c3 .tag.me{background:linear-gradient(#6aa8ff,#2f6bff)}
.c3 .tag.foe{background:linear-gradient(#ff7a92,#e8183e)}
.c3 .tag.boss{background:linear-gradient(#4b4470,#1a1440);font-size:26px}
.c3 .lv{position:absolute;left:0;right:0;top:3%;text-align:center;pointer-events:none;font:400 30px "Lilita One",sans-serif;color:#ffd23f;-webkit-text-stroke:6px #1a1440;paint-order:stroke fill}
.c3 .bar{position:absolute;left:12%;right:12%;top:calc(3% + 42px);height:14px;border-radius:99px;background:rgba(26,20,64,.45);border:3px solid #fff;overflow:hidden;pointer-events:none}
.c3 .bar i{display:block;height:100%;width:0;background:linear-gradient(#ffe36b,#ffb300);border-radius:99px}
.c3 .cgo{position:absolute;left:0;right:0;bottom:16%;text-align:center;pointer-events:none;font:400 26px "Lilita One",sans-serif;color:#fff;-webkit-text-stroke:6px #1a1440;paint-order:stroke fill;animation:c3b 1.1s ease-in-out infinite}
.c3 .cgo b{display:block;font-size:46px;color:#ffd23f}
@keyframes c3b{50%{transform:translateY(-8px) scale(1.05)}}
.c3 .hand{position:absolute;bottom:26%;left:50%;width:54px;height:54px;margin-left:-27px;pointer-events:none;animation:c3h 1.6s ease-in-out infinite}
@keyframes c3h{0%,100%{transform:translateX(-70px)}50%{transform:translateX(70px)}}
`

export function mountCrowd3D(stage, api) {
  const lvl = store.get('lvl:crowd', 1)
  const q = effectiveQuality()
  const hi = q !== 'low'
  if (!document.getElementById('c3css')) { const s = document.createElement('style'); s.id = 'c3css'; s.textContent = CSS; document.head.append(s) }
  const wrap = document.createElement('div'); wrap.className = 'c3'
  wrap.innerHTML = `<canvas></canvas><div class="lv">LEVEL ${lvl}</div><div class="bar"><i></i></div><div class="cgo"><b>HOLD &amp; DRAG</b>to lead your crowd</div><svg class="hand" viewBox="0 0 54 54"><path d="M20 30V10a4 4 0 0 1 8 0v14l2-1a4 4 0 0 1 5 2l1 1 2-1a4 4 0 0 1 5 3l2 0a4 4 0 0 1 4 4v8c0 7-6 12-13 12h-6c-5 0-8-3-10-6l-7-11a4 4 0 0 1 6-5z" fill="#fff" stroke="#1a1440" stroke-width="3" stroke-linejoin="round"/></svg>`
  stage.append(wrap)
  const canvas = wrap.querySelector('canvas'), barFill = wrap.querySelector('.bar i'), goEl = wrap.querySelector('.cgo'), handEl = wrap.querySelector('.hand')
  const mkTag = (cls) => { const e = document.createElement('div'); e.className = 'tag ' + cls; wrap.append(e); return e }

  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' })
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, q === 'high' ? 2 : 1.4))
  renderer.outputColorSpace = THREE.SRGBColorSpace
  renderer.toneMapping = THREE.NeutralToneMapping ?? THREE.ACESFilmicToneMapping
  renderer.toneMappingExposure = 0.92
  renderer.shadowMap.enabled = hi
  renderer.shadowMap.type = THREE.PCFSoftShadowMap

  const scene = new THREE.Scene()
  const HAZE = new THREE.Color('#f3c48e')
  scene.background = HAZE
  scene.fog = new THREE.Fog(HAZE, 34, 78)
  const pmrem = new THREE.PMREMGenerator(renderer)
  const envRT = pmrem.fromScene(new RoomEnvironment(), 0.04)
  scene.environment = envRT.texture
  scene.environmentIntensity = 0.25
  pmrem.dispose()
  scene.add(new THREE.HemisphereLight(0xfff2dc, 0xb0642f, 1.0))
  const sun = new THREE.DirectionalLight(0xffe2bd, 2.1)
  sun.position.set(6, 16, 6)
  sun.castShadow = hi
  sun.shadow.mapSize.set(1024, 1024)
  Object.assign(sun.shadow.camera, { left: -12, right: 12, top: 16, bottom: -16, near: 1, far: 60 })
  sun.shadow.bias = -0.0006
  sun.shadow.radius = 6
  scene.add(sun, sun.target)

  const camera = new THREE.PerspectiveCamera(52, 1, 0.1, 200)
  const composer = hi ? new EffectComposer(renderer) : null
  let bloom = null
  if (composer) {
    composer.addPass(new RenderPass(scene, camera))
    bloom = new UnrealBloomPass(new THREE.Vector2(256, 256), 0.2, 0.4, 0.92)
    composer.addPass(bloom); composer.addPass(new OutputPass())
  }

  const geos = [], mats = [], texs = []
  const G = (g) => (geos.push(g), g), M = (m) => (mats.push(m), m), T = (t) => (texs.push(t), t)

  /* ---- level layout ---- */
  const ap = (o, v) => o[0] === '+' ? v + o[1] : o[0] === '×' ? v * o[1] : o[0] === '−' ? Math.max(0, v - o[1]) : Math.floor(v / o[1])
  const good = () => Math.random() < 0.45 ? ['×', Math.random() < 0.75 ? 2 : 3] : ['+', 5 + ((Math.random() * (8 + lvl * 3)) | 0)]
  const bad = () => Math.random() < 0.5 ? ['÷', 2] : ['−', 5 + ((Math.random() * (10 + lvl * 4)) | 0)]
  const rows = []
  let best = 10
  const cnt = 5 + Math.min(lvl, 12)
  for (let i = 0; i < cnt; i++) {
    const z = 24 + i * GAP
    if (i > 1 && i % 3 === 2) { const e = Math.max(3, Math.floor(best * (0.25 + Math.random() * 0.2))); rows.push({ z, t: 'e', n: e }); best -= e; continue }
    const pair = [good(), Math.random() < 0.6 ? bad() : good()]; if (Math.random() < 0.5) pair.reverse()
    best = Math.min(9999, Math.max(ap(pair[0], best), ap(pair[1], best)))
    rows.push({ z, t: 'g', L: pair[0], R: pair[1] })
  }
  let boss = Math.max(5, Math.floor(best * (0.5 + Math.min(lvl, 10) * 0.02)))
  const bossStart = boss
  const END = 24 + cnt * GAP + 8
  const LEN = END + 30

  /* ---- world: painted canyon path ---- */
  function paint(w, h, base, blobs, extra) {
    const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d')
    g.fillStyle = base; g.fillRect(0, 0, w, h)
    for (let i = 0; i < blobs.n; i++) {
      const x = Math.random() * w, y = Math.random() * h, r = blobs.r[0] + Math.random() * (blobs.r[1] - blobs.r[0])
      for (const [ox, oy] of [[0, 0], [w, 0], [-w, 0], [0, h], [0, -h]]) {
        const gr = g.createRadialGradient(x + ox, y + oy, 0, x + ox, y + oy, r)
        const col = blobs.c[(Math.random() * blobs.c.length) | 0]
        gr.addColorStop(0, col); gr.addColorStop(1, col.replace(/[\d.]+\)$/, '0)'))
        g.fillStyle = gr; g.fillRect(x + ox - r, y + oy - r, r * 2, r * 2)
      }
    }
    extra?.(g, w, h)
    const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; t.wrapS = t.wrapT = THREE.RepeatWrapping
    t.anisotropy = Math.min(8, renderer.capabilities.getMaxAnisotropy()); return t
  }
  const sandTex = paint(512, 512, '#e9975a', { n: 260, r: [14, 70], c: ['rgba(250,186,124,.35)', 'rgba(222,128,72,.3)', 'rgba(244,170,104,.3)', 'rgba(205,112,60,.22)'] }, (g, w, h) => {
    for (let i = 0; i < 2600; i++) { g.fillStyle = Math.random() < 0.5 ? 'rgba(255,214,160,.35)' : 'rgba(170,84,40,.22)'; g.fillRect(Math.random() * w, Math.random() * h, 2, 2) }
    g.strokeStyle = 'rgba(170,84,40,.18)'; g.lineWidth = 2
    for (let i = 0; i < 14; i++) { let x = Math.random() * w, y = Math.random() * h; g.beginPath(); g.moveTo(x, y); for (let k = 0; k < 5; k++) { x += (Math.random() - 0.5) * 50; y += (Math.random() - 0.5) * 50; g.lineTo(x, y) } g.stroke() }
  })
  sandTex.repeat.set(1.2, LEN / 9)
  const grassTex = paint(256, 256, '#69bf45', { n: 120, r: [8, 40], c: ['rgba(130,214,84,.45)', 'rgba(78,160,52,.4)', 'rgba(150,226,96,.35)'] }, (g, w, h) => {
    for (let i = 0; i < 500; i++) { const x = Math.random() * w, y = Math.random() * h; g.strokeStyle = Math.random() < 0.5 ? 'rgba(170,236,110,.5)' : 'rgba(60,140,40,.45)'; g.lineWidth = 2; g.beginPath(); g.moveTo(x, y); g.lineTo(x + (Math.random() - 0.5) * 4, y - 6); g.stroke() }
  })
  grassTex.repeat.set(1, LEN / 6)
  const rockTex = paint(256, 256, '#c8673c', { n: 60, r: [10, 40], c: ['rgba(222,128,78,.4)', 'rgba(168,78,42,.4)'] }, (g, w, h) => {
    for (let y = 0; y < h; y += 18 + Math.random() * 14) { g.fillStyle = Math.random() < 0.5 ? 'rgba(160,70,36,.35)' : 'rgba(236,150,96,.3)'; g.fillRect(0, y, w, 4 + Math.random() * 6) }
  })
  rockTex.repeat.set(LEN / 10, 1)
  const ground = new THREE.Mesh(G(new THREE.PlaneGeometry(HALF * 2 + 1.2, LEN)), M(new THREE.MeshStandardMaterial({ map: sandTex, roughness: 0.95 })))
  ground.rotation.x = -Math.PI / 2; ground.position.set(0, 0, -LEN / 2 + 12); ground.receiveShadow = true; scene.add(ground)
  // soft ambient occlusion along the canyon walls
  {
    const c = document.createElement('canvas'); c.width = 64; c.height = 4; const g = c.getContext('2d'), gr = g.createLinearGradient(0, 0, 64, 0)
    gr.addColorStop(0, 'rgba(120,48,14,.55)'); gr.addColorStop(1, 'rgba(120,48,14,0)'); g.fillStyle = gr; g.fillRect(0, 0, 64, 4)
    const t = T(new THREE.CanvasTexture(c)), am = M(new THREE.MeshBasicMaterial({ map: t, transparent: true, depthWrite: false }))
    for (const sx of [-1, 1]) { const a = new THREE.Mesh(G(new THREE.PlaneGeometry(1.6, LEN)), am); a.rotation.x = -Math.PI / 2; a.rotation.z = sx > 0 ? Math.PI : 0; a.position.set(sx * (HALF - 0.2), 0.01, -LEN / 2 + 12); scene.add(a) }
  }
  const rockMat = M(new THREE.MeshStandardMaterial({ map: rockTex, roughness: 0.9 }))
  const grassMat = M(new THREE.MeshStandardMaterial({ map: grassTex, roughness: 0.9 }))
  for (const sx of [-1, 1]) {
    const bank = new THREE.Mesh(G(new RoundedBoxGeometry(2.4, 0.5, LEN, 2, 0.2)), rockMat)
    bank.rotation.z = sx * -0.62; bank.position.set(sx * (HALF + 0.9), 0.55, -LEN / 2 + 12); bank.receiveShadow = true; scene.add(bank)
    const lip = new THREE.Mesh(G(new RoundedBoxGeometry(0.7, 0.35, LEN, 2, 0.16)), M(new THREE.MeshStandardMaterial({ color: 0x4f9f3a, roughness: 0.85 })))
    lip.position.set(sx * (HALF + 1.85), 1.32, -LEN / 2 + 12); scene.add(lip)
    const top = new THREE.Mesh(G(new RoundedBoxGeometry(3.4, 0.5, LEN, 3, 0.24)), grassMat)
    top.position.set(sx * (HALF + 3.6), 1.3, -LEN / 2 + 12); top.receiveShadow = true; scene.add(top)
    const far = new THREE.Mesh(G(new THREE.BoxGeometry(14, 1.2, LEN)), grassMat)
    far.position.set(sx * (HALF + 9.5), 1.0, -LEN / 2 + 12); far.receiveShadow = true; scene.add(far)
  }
  // flowers, bushes and rocks on the canyon rims
  {
    const N = Math.ceil(LEN / 2.2), fm = new THREE.Matrix4()
    const petal = new THREE.InstancedMesh(G(new THREE.SphereGeometry(0.16, 8, 6)), M(new THREE.MeshStandardMaterial({ roughness: 0.6 })), N * 5)
    const core = new THREE.InstancedMesh(G(new THREE.SphereGeometry(0.1, 8, 6)), M(new THREE.MeshStandardMaterial({ color: 0xffd23f, roughness: 0.5, emissive: 0x806000, emissiveIntensity: 0.2 })), N)
    const bush = new THREE.InstancedMesh(G(new THREE.IcosahedronGeometry(0.7, 1)), M(new THREE.MeshStandardMaterial({ color: 0x4fae3c, roughness: 0.8, flatShading: true })), N)
    const rock = new THREE.InstancedMesh(G(new THREE.DodecahedronGeometry(0.45, 0)), M(new THREE.MeshStandardMaterial({ color: 0x9aa3a8, roughness: 0.8, flatShading: true })), N)
    bush.castShadow = rock.castShadow = hi
    const col = new THREE.Color(), pc = ['#ff8fc8', '#ffffff', '#7fd6ff', '#ffb35a']
    let fi = 0, bi = 0, ri = 0, ci = 0
    for (let i = 0; i < N; i++) {
      const z = 10 - i * 2.2 - Math.random() * 1.5, sx = i % 2 ? 1 : -1, x = sx * (HALF + 2.4 + Math.random() * 2.6), r = Math.random()
      if (r < 0.55) {
        const pcol = pc[(Math.random() * pc.length) | 0]
        for (let k = 0; k < 5; k++) { const a = (k / 5) * Math.PI * 2; fm.makeTranslation(x + Math.cos(a) * 0.17, 1.66, z + Math.sin(a) * 0.17); petal.setMatrixAt(fi, fm); petal.setColorAt(fi++, col.set(pcol)) }
        fm.makeTranslation(x, 1.7, z); core.setMatrixAt(ci++, fm)
      } else if (r < 0.82) { const sc = 0.7 + Math.random() * 0.6; fm.makeScale(sc, sc * 0.8, sc).setPosition(x + sx * 0.8, 1.75, z); bush.setMatrixAt(bi++, fm) }
      else { const sc = 0.6 + Math.random() * 0.8; fm.makeScale(sc, sc * 0.7, sc).setPosition(x + sx * 0.6, 1.65, z); rock.setMatrixAt(ri++, fm) }
    }
    petal.count = fi; core.count = ci; bush.count = bi; rock.count = ri
    scene.add(petal, core, bush, rock)
  }
  // finish line
  {
    const c = document.createElement('canvas'); c.width = 64; c.height = 16; const g = c.getContext('2d')
    for (let x = 0; x < 8; x++) for (let y = 0; y < 2; y++) { g.fillStyle = (x + y) % 2 ? '#1a1440' : '#fff'; g.fillRect(x * 8, y * 8, 8, 8) }
    const t = T(new THREE.CanvasTexture(c)); t.magFilter = THREE.NearestFilter; t.colorSpace = THREE.SRGBColorSpace
    const fl = new THREE.Mesh(G(new THREE.PlaneGeometry(HALF * 2, 1.6)), M(new THREE.MeshBasicMaterial({ map: t })))
    fl.rotation.x = -Math.PI / 2; fl.position.set(0, 0.02, -(END - 7)); scene.add(fl)
  }

  /* ---- gates: chunky banners like Mob Control ---- */
  function bannerTex(op, goodG) {
    const c = document.createElement('canvas'); c.width = 512; c.height = 160; const g = c.getContext('2d')
    const draw = () => {
      g.clearRect(0, 0, 512, 160)
      const gr = g.createLinearGradient(0, 0, 0, 160)
      if (goodG) { gr.addColorStop(0, '#7cc4ff'); gr.addColorStop(0.45, '#2f86ff'); gr.addColorStop(1, '#1c4fd8') } else { gr.addColorStop(0, '#ff9aa5'); gr.addColorStop(0.45, '#ff3b55'); gr.addColorStop(1, '#c4142f') }
      g.fillStyle = gr; g.fillRect(0, 0, 512, 160)
      g.fillStyle = 'rgba(255,255,255,.55)'; g.beginPath(); g.moveTo(0, 0); g.lineTo(512, 0); g.lineTo(512, 18); g.quadraticCurveTo(256, 40, 0, 18); g.fill()
      g.fillStyle = 'rgba(255,255,255,.18)'; for (let i = 0; i < 10; i++) { g.beginPath(); g.arc(30 + Math.random() * 450, 60 + Math.random() * 50, 3 + Math.random() * 5, 0, 7); g.fill() }
      g.font = '118px "Lilita One", sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'
      const txt = (op[0] === '×' ? 'x' : op[0]) + op[1]
      g.lineWidth = 18; g.strokeStyle = goodG ? '#14237a' : '#6a0b1e'; g.strokeText(txt, 256, 90); g.fillStyle = '#fff'; g.fillText(txt, 256, 90)
      t.needsUpdate = true
    }
    const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4
    draw(); document.fonts?.load('118px "Lilita One"').then(draw).catch(() => {})
    return t
  }
  const capGeo = G(new RoundedBoxGeometry(0.4, 0.95, 1.45, 2, 0.14)), barGeo = G(new RoundedBoxGeometry(1, 0.55, 1.25, 2, 0.16)), faceGeo = G(new THREE.PlaneGeometry(1, 1))
  const capBlue = M(new THREE.MeshPhysicalMaterial({ color: 0x1b3fc4, roughness: 0.3, clearcoat: 1 }))
  const capRed = M(new THREE.MeshPhysicalMaterial({ color: 0xa3122e, roughness: 0.3, clearcoat: 1 }))
  const barBlue = M(new THREE.MeshPhysicalMaterial({ color: 0x2a6cf0, roughness: 0.25, clearcoat: 1 }))
  const barRed = M(new THREE.MeshPhysicalMaterial({ color: 0xe5243f, roughness: 0.25, clearcoat: 1 }))
  for (const r of rows) {
    if (r.t !== 'g') continue
    r.group = new THREE.Group(); r.group.position.z = -r.z; scene.add(r.group); r.panels = []
    ;[r.L, r.R].forEach((op, k) => {
      const goodG = op[0] === '+' || op[0] === '×', w = HALF - 0.35, x = (k ? 1 : -1) * (w / 2 + 0.15)
      const g = new THREE.Group(); g.position.set(x, 0, 0); r.group.add(g)
      const bar = new THREE.Mesh(barGeo, goodG ? barBlue : barRed); bar.scale.x = w; bar.position.y = 0.3; bar.castShadow = hi; g.add(bar)
      const mat = M(new THREE.MeshBasicMaterial({ map: bannerTex(op, goodG), transparent: true }))
      const face = new THREE.Mesh(faceGeo, mat); face.scale.set(w - 0.1, 1.15, 1); face.position.set(0, 0.585, 0.02); face.rotation.x = -Math.PI / 2; g.add(face)
      for (const sx of [-1, 1]) { const cp = new THREE.Mesh(capGeo, goodG ? capBlue : capRed); cp.position.set(sx * (w / 2 + 0.08), 0.45, 0); cp.castShadow = hi; g.add(cp) }
      r.panels.push({ g, mat, x, w, goodG })
    })
  }

  /* ---- runners ---- */
  const bodyGeo = G(new THREE.CapsuleGeometry(0.25, 0.3, 4, 12)), headGeo = G(new THREE.SphereGeometry(0.23, 16, 12))
  const unitMat = (c) => M(new THREE.MeshPhysicalMaterial({ color: c, roughness: 0.28, clearcoat: 0.8, clearcoatRoughness: 0.2, emissive: c, emissiveIntensity: 0.08 }))
  function makeSquad(color, cap) {
    const mat = unitMat(color)
    const body = new THREE.InstancedMesh(bodyGeo, mat, cap), head = new THREE.InstancedMesh(headGeo, mat, cap)
    body.castShadow = head.castShadow = hi; body.count = head.count = 0
    body.instanceMatrix.setUsage(THREE.DynamicDrawUsage); head.instanceMatrix.setUsage(THREE.DynamicDrawUsage)
    body.frustumCulled = head.frustumCulled = false
    scene.add(body, head)
    return { body, head, u: [] }
  }
  const slot = (i) => { const a = i * 2.39996, r = SPACING * Math.sqrt(i); return [Math.cos(a) * r, Math.sin(a) * r * 0.9] }
  const me = makeSquad(BLUE, MAXU)
  for (const r of rows) if (r.t === 'e') {
    r.sq = makeSquad(RED, 70)
    const m = Math.min(r.n, 70)
    for (let i = 0; i < m; i++) { const [x, z] = slot(i); r.sq.u.push({ x, z, tx: x, tz: z, s: 1, ph: Math.random() * 6 }) }
    r.tag = mkTag('foe')
  }
  const mm = new THREE.Matrix4(), qq = new THREE.Quaternion(), vv = new THREE.Vector3(), ss = new THREE.Vector3(), ee = new THREE.Euler()
  function drawSquad(sq, cx, cz, run, time, face = 0) {
    let k = 0
    for (let i = 0; i < sq.u.length; i++) {
      const u = sq.u[i]
      u.x += (u.tx - u.x) * 0.18; u.z += (u.tz - u.z) * 0.18
      if (u.s < 1) u.s = Math.min(1, u.s + 0.09)
      const ph = time * (run ? 15 : 4) + u.ph, bob = run ? Math.abs(Math.sin(ph)) * 0.16 : Math.abs(Math.sin(ph)) * 0.03
      const sc = u.s < 1 ? (u.s < 0.6 ? u.s * 1.9 : 1.14 - (u.s - 0.6) * 0.35) : 1
      ee.set(run ? -0.18 : 0, face, Math.sin(ph) * (run ? 0.12 : 0.03)); qq.setFromEuler(ee)
      vv.set(cx + u.x, 0.42 + bob, cz + u.z); ss.set(sc, sc, sc); mm.compose(vv, qq, ss); sq.body.setMatrixAt(k, mm)
      vv.set(cx + u.x, 0.98 + bob, cz + u.z - (run ? 0.06 : 0)); mm.compose(vv, qq, ss); sq.head.setMatrixAt(k, mm)
      k++
    }
    sq.body.count = sq.head.count = k
    sq.body.instanceMatrix.needsUpdate = sq.head.instanceMatrix.needsUpdate = true
  }
  function setCount(sq, n, cx, cz, color) {
    const m = Math.min(n, sq === me ? MAXU : 70)
    while (sq.u.length < m) {
      const i = sq.u.length, [x, z] = slot(i), src = sq.u[(Math.random() * Math.max(1, i)) | 0]
      sq.u.push({ x: src ? src.x : 0, z: src ? src.z : 0, tx: x, tz: z, s: 0, ph: Math.random() * 6 })
    }
    while (sq.u.length > m) { const u = sq.u.pop(); shatter(cx + u.x, 0.6, cz + u.z, color, 3, 0.6) }
  }
  const radius = (n) => SPACING * Math.sqrt(Math.min(n, MAXU)) + 0.3

  /* ---- tower ---- */
  const brickGeo = G(new RoundedBoxGeometry(0.95, 0.6, 0.95, 2, 0.1))
  const rows_ = Math.min(14, 6 + Math.floor(Math.log2(bossStart + 1)))
  const bricks = []
  const tower = new THREE.InstancedMesh(brickGeo, M(new THREE.MeshPhysicalMaterial({ roughness: 0.4, clearcoat: 0.5 })), 5 * 4 * rows_ + 40)
  tower.castShadow = hi; tower.receiveShadow = hi; tower.frustumCulled = false
  {
    const col = new THREE.Color(), pal = ['#e8364f', '#ff4f5e', '#c92a42', '#f0626f']
    for (let y = 0; y < rows_; y++) for (let x = 0; x < 5; x++) for (let z = 0; z < 4; z++) {
      if (y < rows_ - 1 && x > 0 && x < 4 && z > 0 && z < 3) continue
      const b = { x: (x - 2) * 1.0, y: 0.3 + y * 0.62, z: -END - 2 - z * 1.0, vx: 0, vy: 0, vz: 0, rx: 0, ry: 0, fly: false, gone: false }
      bricks.push(b); tower.setColorAt(bricks.length - 1, col.set(pal[(x + y + z) % pal.length]))
    }
    for (let x = 0; x < 5; x += 2) for (const z of [0, 3]) { const b = { x: (x - 2) * 1.0, y: 0.3 + rows_ * 0.62, z: -END - 2 - z, vx: 0, vy: 0, vz: 0, rx: 0, ry: 0, fly: false, gone: false }; bricks.push(b); tower.setColorAt(bricks.length - 1, col.set('#d8dce8')) }
    tower.count = bricks.length
    scene.add(tower)
  }
  const flagPole = new THREE.Mesh(G(new THREE.CylinderGeometry(0.06, 0.06, 2.6)), M(new THREE.MeshStandardMaterial({ color: 0x1a1440 })))
  flagPole.position.set(0, 0.3 + rows_ * 0.62 + 1.6, -END - 3.5); scene.add(flagPole)
  const flag = new THREE.Mesh(G(new THREE.PlaneGeometry(1.4, 0.9, 8, 1)), M(new THREE.MeshStandardMaterial({ color: 0xff2d55, side: THREE.DoubleSide, emissive: 0x801030, emissiveIntensity: 0.3 })))
  flag.position.set(0.7, flagPole.position.y + 0.8, -END - 3.5); scene.add(flag)
  const bossTag = mkTag('boss')
  function drawTower(dt) {
    for (let i = 0; i < bricks.length; i++) {
      const b = bricks[i]
      if (b.fly) { b.vy -= 20 * dt; b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt; b.rx += dt * 6; b.ry += dt * 5; if (b.y < -6) { b.fly = false; b.gone = true } }
      if (b.gone) { mm.makeScale(0, 0, 0) } else { ee.set(b.rx, b.ry, 0); qq.setFromEuler(ee); vv.set(b.x, b.y, b.z); ss.set(1, 1, 1); mm.compose(vv, qq, ss) }
      tower.setMatrixAt(i, mm)
    }
    tower.instanceMatrix.needsUpdate = true
  }
  function knock(k, power = 1) {
    const alive = bricks.filter((b) => !b.fly && !b.gone).sort((a, b) => b.y - a.y || b.z - a.z)
    for (let i = 0; i < k && i < alive.length; i++) {
      const b = alive[(Math.random() * Math.min(alive.length, 12)) | 0]
      if (b.fly) continue
      Object.assign(b, { fly: true, vx: (Math.random() - 0.5) * 8 * power, vy: 4 + Math.random() * 6 * power, vz: 2 + Math.random() * 7 * power })
    }
  }

  /* ---- shards ---- */
  const MAXP = 500
  const shards = new THREE.InstancedMesh(G(new THREE.BoxGeometry(0.16, 0.16, 0.16)), M(new THREE.MeshStandardMaterial({ roughness: 0.3, emissive: 0xffffff, emissiveIntensity: 0.15 })), MAXP)
  shards.frustumCulled = false
  const P = Array.from({ length: MAXP }, () => ({ life: 0 }))
  const tc = new THREE.Color('#fff')
  for (let i = 0; i < MAXP; i++) { shards.setColorAt(i, tc); mm.makeScale(0, 0, 0); shards.setMatrixAt(i, mm) }
  scene.add(shards)
  let pn = 0
  function shatter(x, y, z, color, n = 6, power = 1) {
    if (RM) return
    for (let k = 0; k < n; k++) {
      const i = pn; pn = (pn + 1) % MAXP; const a = Math.random() * 6.28, s = (1.5 + Math.random() * 3.5) * power
      Object.assign(P[i], { life: 1, max: 0.6 + Math.random() * 0.4, x, y, z, vx: Math.cos(a) * s, vy: 3 + Math.random() * 5 * power, vz: Math.sin(a) * s, r: Math.random() * 6, s: 0.7 + Math.random() * 0.8 })
      shards.setColorAt(i, tc.set(color))
    }
    shards.instanceColor.needsUpdate = true
  }
  function stepShards(dt) {
    for (let i = 0; i < MAXP; i++) {
      const p = P[i]; if (p.life <= 0) continue
      p.life -= dt / p.max; p.vy -= 18 * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; p.r += dt * 9
      const sc = Math.max(0, p.life) * p.s; ee.set(p.r, p.r * 0.7, 0); qq.setFromEuler(ee); vv.set(p.x, p.y, p.z); ss.set(sc, sc, sc); mm.compose(vv, qq, ss); shards.setMatrixAt(i, mm)
    }
    shards.instanceMatrix.needsUpdate = true
  }

  /* ---- state ---- */
  let state = 'ready', n = 10, cx = 0, tcx = 0, d = 0, time = 0, shake = 0, bloomKick = 0, fightT = 0, foe = null, raf = 0, last = performance.now(), dragging = null
  const meTag = mkTag('me')
  setCount(me, n, 0, 0, BLUE); me.u.forEach((u) => (u.s = 1))
  const SPD = 10 + Math.min(lvl, 12) * 0.35

  function screen(x, y, z) { const v = new THREE.Vector3(x, y, z).project(camera); return [((v.x + 1) / 2) * W, ((1 - v.y) / 2) * H, v.z] }
  function placeTag(el, x, y, z, text, maxDist = 42) {
    const [sx, sy, sz] = screen(x, y, z)
    if (sz > 1 || sy < -40 || Math.abs(z + d) > maxDist) { el.style.display = 'none'; return }
    el.style.display = ''; if (el.textContent !== text) el.textContent = text
    el.style.transform = `translate(${sx - el.offsetWidth / 2}px,${sy - el.offsetHeight}px)`
  }
  const pageXY = (x, y, z) => { const [sx, sy] = screen(x, y, z), r = canvas.getBoundingClientRect(); return [sx + r.left, sy + r.top] }

  function begin() { if (state !== 'ready') return; state = 'run'; goEl.remove(); handEl.remove(); sfx.play('whoosh') }
  function onDown(e) { dragging = { x: e.clientX, c: tcx }; try { canvas.setPointerCapture(e.pointerId) } catch {} begin() }
  function onMove(e) { if (!dragging) return; tcx = dragging.c + ((e.clientX - dragging.x) / (W * 0.45)) * HALF; clampX() }
  function onUp() { dragging = null }
  function clampX() { const lim = Math.max(0, HALF - radius(n) * 0.85); tcx = Math.max(-lim, Math.min(lim, tcx)) }
  canvas.addEventListener('pointerdown', onDown); canvas.addEventListener('pointermove', onMove)
  canvas.addEventListener('pointerup', onUp); canvas.addEventListener('pointercancel', onUp)

  function finish(win) {
    if (state === 'end') return
    state = 'end'
    if (win) {
      store.set('lvl:crowd', lvl + 1)
      knock(bricks.length, 1.4); shake = 0.7; bloomKick = 1.4; sfx.play('win'); confetti()
      const [px, py] = pageXY(0, 6, -END - 3); floatText(px, py, 'VICTORY!', '#ffd23f', 52)
      setTimeout(() => api.level(lvl, `Your crowd of ${n} smashed the tower.`, () => api.restart(), n > bossStart * 0.6 ? 3 : n > bossStart * 0.25 ? 2 : 1), RM ? 300 : 1500)
    } else {
      shake = 0.4; sfx.play('lose')
      setTimeout(() => api.over(lvl, n <= 0 ? 'Your crowd was wiped out.' : `The tower still had ${boss} left.`), RM ? 300 : 1100)
    }
  }

  function step(dt) {
    time += dt
    cx += (tcx - cx) * Math.min(1, dt * 9)
    if (state === 'run') {
      d += SPD * dt
      for (const r of rows) {
        if (r.done) continue
        if (r.t === 'g' && d >= r.z) {
          r.done = true
          const side = cx < 0 ? 0 : 1, op = side ? r.R : r.L, nv = Math.min(9999, ap(op, n)), up = nv >= n
          const pnl = r.panels[side]; pnl.hit = time
          r.panels[1 - side].fade = time
          n = nv; clampX()
          setCount(me, n, cx, -d, BLUE)
          sfx.play(up ? 'gate' : 'bad')
          const [px, py] = pageXY(cx, 2.6, -d - 1)
          floatText(px, py, op[0] + op[1], up ? '#5dff8a' : '#ff5a6e', 44)
          if (pnl.goodG) { bloomKick = 0.6; shatter(pnl.x, 0.7, -r.z, '#5aa8ff', 24, 1.1) } else { shake = 0.2; shatter(pnl.x, 0.7, -r.z, '#ff5a6e', 20, 1) }
          if (n <= 0) { finish(false); return }
        }
        if (r.t === 'e' && d >= r.z - 2.2 - radius(n) && !r.done) { state = 'fight'; foe = r; fightT = 0; sfx.play('clash'); return }
      }
      if (d >= END - 2.4 - radius(n)) { state = 'siege'; fightT = 0; sfx.play('clash') }
    } else if (state === 'fight') {
      fightT += dt
      if (fightT > 0.07) {
        fightT = 0
        const k = Math.max(1, Math.ceil(Math.min(n, foe.n) * 0.1))
        n -= k; foe.n -= k
        setCount(me, Math.max(0, n), cx, -d, BLUE); setCount(foe.sq, Math.max(0, foe.n), 0, -foe.z, RED)
        shatter(cx, 0.6, -d - radius(n) * 0.6, BLUE, 2, 0.8); shatter(0, 0.6, -foe.z + 0.8, RED, 2, 0.8)
        shake = Math.max(shake, 0.08); sfx.play('pop')
        if (n <= 0) { n = 0; finish(false); return }
        if (foe.n <= 0) { foe.done = true; foe.tag.remove(); state = 'run'; clampX(); const [px, py] = pageXY(cx, 2, -d - 2); floatText(px, py, 'WIPED OUT!', '#ffd23f', 36) }
      }
      // pull both crowds together
      foe.sq.u.forEach((u) => (u.tz = Math.min(u.tz, 0) * 0.5 + 0.6))
    } else if (state === 'siege') {
      fightT += dt
      if (fightT > 0.06) {
        fightT = 0
        const k = Math.max(1, Math.ceil(Math.min(n, boss) * 0.08))
        n -= k; boss -= k
        setCount(me, Math.max(0, n), cx, -d, BLUE)
        knock(Math.ceil((k / bossStart) * bricks.length * 0.7), 0.8)
        shatter(cx, 0.8, -d - radius(n), '#ffbf6b', 3, 1)
        shake = Math.max(shake, 0.1); sfx.play('pop')
        if (boss <= 0) { boss = 0; finish(true); return }
        if (n <= 0) { n = 0; finish(false); return }
      }
    }
  }

  let W = 1, H = 1
  function layout() {
    W = wrap.clientWidth || 1; H = wrap.clientHeight || 1
    renderer.setSize(W, H, false); composer?.setSize(W, H); bloom?.resolution.set(W / 2, H / 2)
    camera.aspect = W / H; camera.fov = W / H < 0.6 ? 56 : 46; camera.updateProjectionMatrix()
  }
  const ro = new ResizeObserver(layout); ro.observe(wrap); layout()

  const camPos = new THREE.Vector3(0, 9, 11), look = new THREE.Vector3()
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000); last = now
    step(dt)
    const cz = -d
    const running = state === 'run' || state === 'ready'
    drawSquad(me, cx, cz, state === 'run', time)
    for (const r of rows) if (r.sq) { const near = Math.abs(-r.z - cz) < 70; r.sq.body.visible = r.sq.head.visible = near; if (near) drawSquad(r.sq, 0, -r.z, state === 'fight' && foe === r, time, Math.PI) }
    drawTower(dt); stepShards(dt)
    for (const r of rows) if (r.panels) r.panels.forEach((p) => {
      if (p.hit) { const k = Math.min(1, (time - p.hit) * 2.2); p.g.position.y = Math.sin(k * Math.PI) * 1.6 + k * 1.2; p.g.rotation.x = -k * 2.2; const sc = 1 + Math.sin(k * Math.PI) * 0.25 - k * 0.9; p.g.scale.setScalar(Math.max(0.001, sc)); if (k >= 1) p.g.visible = false }
      else if (p.fade) { const k = Math.min(1, (time - p.fade) * 2.5); p.g.position.y = -k * 1.2; if (k >= 1) p.g.visible = false }
      else p.g.scale.y = 1 + Math.sin(time * 4 + p.x) * 0.04
    })
    flag.rotation.y = Math.sin(time * 4) * 0.25
    // camera follows behind and above the crowd, pulls back for big crowds and the finale
    const pull = Math.min(4, radius(n) * 0.9) + (state === 'siege' || state === 'end' ? 3 : 0)
    camPos.lerp(vv.set(cx * 0.35, 12.5 + pull * 1.1, cz + 5.8 + pull * 0.5), Math.min(1, dt * 4))
    camera.position.copy(camPos)
    if (shake > 0 && !RM) { shake = Math.max(0, shake - dt); camera.position.x += (Math.random() - 0.5) * shake; camera.position.y += (Math.random() - 0.5) * shake }
    look.set(cx * 0.25, 0, cz - 6.5); camera.lookAt(look)
    sun.position.set(cx + 6, 16, cz + 6); sun.target.position.set(cx, 0, cz - 4)
    // tags
    placeTag(meTag, cx, 1.35 + radius(n) * 0.1, cz - radius(n) * 0.2, String(n))
    for (const r of rows) if (r.tag && !r.done) placeTag(r.tag, 0, 1.4, -r.z, String(Math.max(0, r.n)))
    placeTag(bossTag, 0, 0.3 + rows_ * 0.62 + 0.8, -END - 2, String(boss), 60)
    barFill.style.width = Math.min(100, (d / END) * 100) + '%'
    if (bloom) { bloomKick = Math.max(0, bloomKick - dt * 2); bloom.strength = 0.2 + bloomKick * 0.6 }
    if (composer) composer.render(); else renderer.render(scene, camera)
    raf = requestAnimationFrame(frame)
  }
  api.score(lvl)
  raf = requestAnimationFrame(frame)

  return {
    key(k) { if (k === 'ArrowLeft' || k === 'a') { tcx -= 1.2; clampX() } if (k === 'ArrowRight' || k === 'd') { tcx += 1.2; clampX() } begin() },
    stop() {
      cancelAnimationFrame(raf); ro.disconnect()
      canvas.removeEventListener('pointerdown', onDown); canvas.removeEventListener('pointermove', onMove)
      canvas.removeEventListener('pointerup', onUp); canvas.removeEventListener('pointercancel', onUp)
      geos.forEach((g) => g.dispose()); mats.forEach((m) => m.dispose()); texs.forEach((t) => t.dispose()); envRT.dispose(); composer?.dispose(); renderer.dispose()
      wrap.remove()
    },
  }
}
