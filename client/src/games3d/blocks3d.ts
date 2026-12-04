// @ts-nocheck
/* Block Puzzle in real 3D: glossy gem blocks, soft shadows, bloom, squash-and-stretch,
   shattering line clears and camera shake. */
import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js'
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js'
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js'
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js'
import { sfx } from '../audio'
import { effectiveQuality } from '../meta'
import { floatText, confetti } from '../classic/engine'

const SH = [[[0,0]],[[0,0],[0,1]],[[0,0],[1,0]],[[0,0],[0,1],[0,2]],[[0,0],[1,0],[2,0]],[[0,0],[0,1],[0,2],[0,3]],[[0,0],[1,0],[2,0],[3,0]],[[0,0],[0,1],[0,2],[0,3],[0,4]],[[0,0],[1,0],[2,0],[3,0],[4,0]],[[0,0],[0,1],[1,0],[1,1]],[[0,0],[0,1],[0,2],[1,0],[1,1],[1,2],[2,0],[2,1],[2,2]],[[0,0],[1,0],[1,1]],[[0,1],[1,0],[1,1]],[[0,0],[0,1],[1,0]],[[0,0],[0,1],[1,1]],[[0,0],[1,0],[2,0],[2,1]],[[0,1],[1,1],[2,1],[2,0]],[[0,0],[0,1],[0,2],[1,0]],[[0,0],[0,1],[0,2],[1,2]],[[0,0],[0,1],[0,2],[1,1]],[[0,1],[1,0],[1,1],[1,2]],[[0,1],[0,2],[1,0],[1,1]],[[0,0],[0,1],[1,1],[1,2]],[[0,0],[1,0],[2,0],[2,1],[2,2]],[[0,2],[1,2],[2,2],[2,1],[2,0]]]
const COLORS = ['#ff2d55', '#2f7bff', '#ffc21a', '#14d68f', '#ff7a1a', '#a64dff', '#ff4fd8', '#16c8ef']
const WORDS = ['', '', 'GREAT!', 'AMAZING!', 'UNSTOPPABLE!']
const RM = matchMedia('(prefers-reduced-motion: reduce)').matches

/* ---- tiny tween engine ---- */
const E = {
  out: (t) => 1 - (1 - t) ** 3,
  in: (t) => t * t,
  back: (t) => { const c = 1.9, c3 = c + 1; return 1 + c3 * (t - 1) ** 3 + c * (t - 1) ** 2 },
  inBack: (t) => 2.70158 * t * t * t - 1.70158 * t * t,
  elastic: (t) => (t === 0 || t === 1 ? t : 2 ** (-9 * t) * Math.sin((t * 10 - 0.75) * (2 * Math.PI) / 3) + 1),
}

export function mountBlocks3D(stage, api) {
  const q = effectiveQuality()
  const hi = q !== 'low'
  const wrap = document.createElement('div')
  wrap.style.cssText = 'position:absolute;inset:0;touch-action:none'
  const canvas = document.createElement('canvas')
  canvas.style.cssText = 'width:100%;height:100%;display:block;touch-action:none'
  wrap.append(canvas)
  const hero = document.createElement('div')
  hero.style.cssText = 'position:absolute;left:0;right:0;top:4%;text-align:center;pointer-events:none;z-index:2'
  hero.innerHTML = `<div style="font:400 15px Lilita One,sans-serif;color:#ffd23f;-webkit-text-stroke:4px #1a1440;paint-order:stroke fill">👑 ${Number(localStorage.getItem('herna:best:blocks')||0)}</div><div class="hs" style="font:400 64px/1 Lilita One,sans-serif;color:#fff;-webkit-text-stroke:7px #1a1440;paint-order:stroke fill;text-shadow:0 5px 0 #1a1440">0</div>`
  wrap.append(hero)
  const heroScore = hero.querySelector('.hs')
  let shownScore = 0
  stage.append(wrap)

  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' })
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, q === 'high' ? 2 : 1.5))
  renderer.outputColorSpace = THREE.SRGBColorSpace
  renderer.toneMapping = THREE.NeutralToneMapping ?? THREE.ACESFilmicToneMapping
  renderer.toneMappingExposure = 0.92
  renderer.shadowMap.enabled = hi
  renderer.shadowMap.type = THREE.PCFSoftShadowMap

  const scene = new THREE.Scene()
  // painted sky
  {
    const c = document.createElement('canvas'); c.width = 4; c.height = 512
    const g = c.getContext('2d'), gr = g.createLinearGradient(0, 0, 0, 512)
    gr.addColorStop(0, '#4f6bff'); gr.addColorStop(0.5, '#2a2a9e'); gr.addColorStop(1, '#0d0a33')
    g.fillStyle = gr; g.fillRect(0, 0, 4, 512)
    const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace
    scene.background = t
  }
  const pmrem = new THREE.PMREMGenerator(renderer)
  const envRT = pmrem.fromScene(new RoomEnvironment(), 0.03)
  scene.environment = envRT.texture
  scene.environmentIntensity = 0.42
  pmrem.dispose()

  scene.add(new THREE.HemisphereLight(0xd6e4ff, 0x1a0f50, 0.55))
  const key = new THREE.DirectionalLight(0xfff1dc, 2.1)
  key.position.set(4.5, 14, 7)
  key.castShadow = hi
  key.shadow.mapSize.set(1024, 1024)
  Object.assign(key.shadow.camera, { left: -8, right: 8, top: 10, bottom: -8, near: 1, far: 40 })
  key.shadow.bias = -0.0008
  key.shadow.radius = 5
  scene.add(key)
  const rim = new THREE.DirectionalLight(0x8fb0ff, 1.6)
  rim.position.set(-7, 6, -9)
  scene.add(rim)

  const camera = new THREE.PerspectiveCamera(40, 1, 0.1, 200)
  const target = new THREE.Vector3(0, 0, 2.6)
  const camDir = new THREE.Vector3(0, 1, 0.78).normalize()
  const camBase = new THREE.Vector3()

  const composer = hi ? new EffectComposer(renderer) : null
  let bloom = null
  if (composer) {
    composer.addPass(new RenderPass(scene, camera))
    bloom = new UnrealBloomPass(new THREE.Vector2(256, 256), 0.5, 0.55, 0.78)
    composer.addPass(bloom)
    composer.addPass(new OutputPass())
  }
  let bloomKick = 0

  /* ---- board ---- */
  const geos = [], mats = []
  const keep = (x, arr) => (arr.push(x), x)
  const base = new THREE.Mesh(
    keep(new RoundedBoxGeometry(9.2, 0.7, 9.2, 4, 0.3), geos),
    keep(new THREE.MeshPhysicalMaterial({ color: 0x10144a, roughness: 0.3, clearcoat: 1, clearcoatRoughness: 0.15 }), mats),
  )
  base.position.y = -0.4
  base.receiveShadow = true
  scene.add(base)
  const rimMesh = new THREE.Mesh(
    keep(new RoundedBoxGeometry(9.75, 0.5, 9.75, 4, 0.25), geos),
    keep(new THREE.MeshPhysicalMaterial({ color: 0x9fb6ff, metalness: 0.7, roughness: 0.18, emissive: 0x3d55ff, emissiveIntensity: 0.55, clearcoat: 1 }), mats),
  )
  rimMesh.position.y = -0.55
  scene.add(rimMesh)
  const sockGeo = keep(new RoundedBoxGeometry(0.92, 0.1, 0.92, 2, 0.05), geos)
  const sockMat = keep(new THREE.MeshStandardMaterial({ color: 0x1b2273, roughness: 0.7 }), mats)
  const sockets = new THREE.InstancedMesh(sockGeo, sockMat, 64)
  const m4 = new THREE.Matrix4()
  for (let i = 0; i < 64; i++) { m4.makeTranslation((i % 8) - 3.5, -0.04, (i >> 3) - 3.5); sockets.setMatrixAt(i, m4) }
  sockets.receiveShadow = true
  scene.add(sockets)
  // tray shelf
  const shelf = new THREE.Mesh(
    keep(new RoundedBoxGeometry(9.2, 0.35, 3.4, 4, 0.17), geos),
    keep(new THREE.MeshPhysicalMaterial({ color: 0x231a7a, roughness: 0.35, clearcoat: 1 }), mats),
  )
  shelf.position.set(0, -0.45, 8.4)
  shelf.receiveShadow = true
  scene.add(shelf)

  /* ---- blocks ---- */
  const blockGeo = keep(new RoundedBoxGeometry(0.93, 0.72, 0.93, 3, 0.16), geos)
  const matCache = {}
  const blockMat = (c) => matCache[c] || (matCache[c] = keep(new THREE.MeshPhysicalMaterial({
    color: c, roughness: 0.2, metalness: 0, clearcoat: 1, clearcoatRoughness: 0.03,
    emissive: c, emissiveIntensity: 0.06,
  }), mats))
  const greyMat = keep(new THREE.MeshPhysicalMaterial({ color: 0x6a6f8f, roughness: 0.5, clearcoat: 0.6 }), mats)
  const ghostMats = {}
  const ghostMat = (c) => ghostMats[c] || (ghostMats[c] = keep(new THREE.MeshBasicMaterial({ color: c, transparent: true, opacity: 0.42, depthWrite: false }), mats))
  const mkBlock = (c) => { const m = new THREE.Mesh(blockGeo, blockMat(c)); m.castShadow = hi; m.receiveShadow = hi; return m }
  const cellX = (c) => c - 3.5, cellZ = (r) => r - 3.5, BY = 0.36

  const ghosts = Array.from({ length: 9 }, () => { const m = new THREE.Mesh(blockGeo, ghostMat(COLORS[0])); m.visible = false; scene.add(m); return m })
  const hlMat = keep(new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.4, blending: THREE.AdditiveBlending, depthWrite: false }), mats)
  const hl = new THREE.InstancedMesh(keep(new THREE.PlaneGeometry(0.98, 0.98), geos), hlMat, 64)
  hl.count = 0
  hl.renderOrder = 5
  scene.add(hl)

  /* ---- shards (instanced particles) ---- */
  const MAXP = 700
  const shardMat = keep(new THREE.MeshStandardMaterial({ roughness: 0.25, metalness: 0.1, emissive: 0xffffff, emissiveIntensity: 0.12 }), mats)
  const shards = new THREE.InstancedMesh(keep(new THREE.BoxGeometry(0.2, 0.2, 0.2), geos), shardMat, MAXP)
  shards.instanceMatrix.setUsage(THREE.DynamicDrawUsage)
  const P = []
  const tmpC = new THREE.Color()
  for (let i = 0; i < MAXP; i++) { P.push({ life: 0 }); shards.setColorAt(i, tmpC.set('#fff')); m4.makeScale(0, 0, 0); shards.setMatrixAt(i, m4) }
  scene.add(shards)
  let pNext = 0
  function shatter(pos, color, n = 10, power = 1) {
    if (RM) return
    for (let k = 0; k < n; k++) {
      const p = P[pNext]; const idx = pNext; pNext = (pNext + 1) % MAXP
      const a = Math.random() * Math.PI * 2, s = (2 + Math.random() * 4) * power
      Object.assign(p, { life: 1, max: 0.8 + Math.random() * 0.5, x: pos.x, y: pos.y, z: pos.z, vx: Math.cos(a) * s, vy: 4 + Math.random() * 7 * power, vz: Math.sin(a) * s, rx: Math.random() * 6, ry: Math.random() * 6, s: 0.6 + Math.random() * 0.9 })
      shards.setColorAt(idx, tmpC.set(color))
    }
    shards.instanceColor.needsUpdate = true
  }
  const dq = new THREE.Quaternion(), de = new THREE.Euler(), dv = new THREE.Vector3(), ds = new THREE.Vector3()
  function stepShards(dt) {
    let any = false
    for (let i = 0; i < MAXP; i++) {
      const p = P[i]
      if (p.life <= 0) continue
      any = true
      p.life -= dt / p.max
      p.vy -= 22 * dt
      p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt
      if (p.y < 0.1) { p.y = 0.1; p.vy *= -0.35; p.vx *= 0.7; p.vz *= 0.7 }
      p.rx += dt * 9; p.ry += dt * 7
      const sc = Math.max(0, p.life) * p.s
      de.set(p.rx, p.ry, 0); dq.setFromEuler(de); dv.set(p.x, p.y, p.z); ds.set(sc, sc, sc)
      m4.compose(dv, dq, ds); shards.setMatrixAt(i, m4)
    }
    if (any) shards.instanceMatrix.needsUpdate = true
  }

  /* ---- dust rings ---- */
  const ringGeo = keep(new THREE.RingGeometry(0.35, 0.5, 32), geos)
  const rings = []
  function ring(x, z, color = '#ffffff', size = 1) {
    if (RM) return
    const m = new THREE.Mesh(ringGeo, new THREE.MeshBasicMaterial({ color, transparent: true, opacity: 0.8, blending: THREE.AdditiveBlending, depthWrite: false }))
    m.rotation.x = -Math.PI / 2; m.position.set(x, 0.62, z); scene.add(m)
    rings.push({ m, t: 0, size })
  }
  function stepRings(dt) {
    for (let i = rings.length - 1; i >= 0; i--) {
      const r = rings[i]; r.t += dt * 2.2
      const s = (0.6 + r.t * 2.2) * r.size; r.m.scale.set(s, s, s); r.m.material.opacity = Math.max(0, 0.8 * (1 - r.t))
      if (r.t >= 1) { scene.remove(r.m); r.m.material.dispose(); rings.splice(i, 1) }
    }
  }

  /* ---- sparkles in the sky ---- */
  let sparks = null
  if (hi) {
    const c = document.createElement('canvas'); c.width = c.height = 64
    const g = c.getContext('2d'), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32)
    gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.3, 'rgba(190,210,255,.6)'); gr.addColorStop(1, 'rgba(255,255,255,0)')
    g.fillStyle = gr; g.fillRect(0, 0, 64, 64)
    const tex = new THREE.CanvasTexture(c)
    const N = 70, pos = new Float32Array(N * 3)
    for (let i = 0; i < N; i++) { pos[i * 3] = (Math.random() - 0.5) * 24; pos[i * 3 + 1] = -4 - Math.random() * 6; pos[i * 3 + 2] = -12 + Math.random() * 26 }
    const geo = keep(new THREE.BufferGeometry(), geos); geo.setAttribute('position', new THREE.BufferAttribute(pos, 3))
    sparks = new THREE.Points(geo, keep(new THREE.PointsMaterial({ size: 0.45, map: tex, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending }), mats))
    scene.add(sparks)
  }

  /* ---- tweens ---- */
  let tweens = []
  const tw = (dur, fn, ease = E.out, delay = 0) => new Promise((res) => tweens.push({ t: -delay, dur: RM ? 0.001 : dur, fn, ease, res }))
  function stepTweens(dt) {
    const keepT = []
    for (const w of tweens) {
      w.t += dt
      if (w.t < 0) { keepT.push(w); continue }
      const k = Math.min(1, w.t / w.dur)
      w.fn(w.ease(k), k)
      if (k < 1) keepT.push(w); else w.res()
    }
    tweens = keepT
  }

  /* ---- game state ---- */
  const grid = Array(64).fill(null) // {c, m}
  let hand = [null, null, null], score = 0, streak = 0, busy = false, over = false, shake = 0, time = 0
  const SLOT_X = [-2.95, 0, 2.95], SLOT_Z = 8.4, TRAY_S = 0.62

  const fits = (s, r, c) => s.every(([dr, dc]) => { const rr = r + dr, cc = c + dc; return rr >= 0 && rr < 8 && cc >= 0 && cc < 8 && !grid[rr * 8 + cc] })
  const anyFit = (s) => { for (let r = 0; r < 8; r++) for (let c = 0; c < 8; c++) if (fits(s, r, c)) return true; return false }
  function fullLines(cells) {
    const set = new Set(); let n = 0
    for (let k = 0; k < 8; k++) {
      let row = true, col = true
      for (let j = 0; j < 8; j++) { if (!cells[k * 8 + j]) row = false; if (!cells[j * 8 + k]) col = false }
      if (row) { n++; for (let j = 0; j < 8; j++) set.add(k * 8 + j) }
      if (col) { n++; for (let j = 0; j < 8; j++) set.add(j * 8 + k) }
    }
    return [n, set]
  }

  function makePiece(i) {
    const s = SH[(Math.random() * SH.length) | 0], c = COLORS[(Math.random() * COLORS.length) | 0]
    const w = Math.max(...s.map((x) => x[1])) + 1, h = Math.max(...s.map((x) => x[0])) + 1
    const g = new THREE.Group()
    const cx = (w - 1) / 2, cz = (h - 1) / 2
    s.forEach(([dr, dc]) => { const m = mkBlock(c); m.position.set(dc - cx, 0, dr - cz); g.add(m) })
    g.userData = { s, c, w, h, cx, cz, i }
    g.position.set(SLOT_X[i], 0.4, SLOT_Z + 4)
    g.scale.setScalar(0.001)
    scene.add(g)
    return g
  }
  function deal() {
    hand = [0, 1, 2].map((i) => makePiece(i))
    hand.forEach((g, i) => {
      const spin = (Math.random() < 0.5 ? -1 : 1) * Math.PI
      tw(0.55, (e) => { g.scale.setScalar(TRAY_S * e); g.position.z = SLOT_Z + 4 * (1 - e); g.rotation.y = spin * (1 - e) }, E.back, i * 0.09)
    })
    sfx.play('whoosh')
  }
  function trayPose(g, k) {
    g.position.set(SLOT_X[k], 0.45 + Math.sin(time * 2.2 + k) * 0.08, SLOT_Z)
    g.rotation.y = Math.sin(time * 1.6 + k * 1.3) * 0.07
    g.rotation.z = Math.sin(time * 1.3 + k) * 0.03
  }

  function setGhosts(d) {
    ghosts.forEach((m) => (m.visible = false)); hl.count = 0
    if (!d || !fits(d.s, d.r, d.c)) return
    const tmp = grid.slice()
    d.s.forEach(([dr, dc], k) => {
      const r = d.r + dr, c = d.c + dc; tmp[r * 8 + c] = 1
      const m = ghosts[k]; m.material = ghostMat(d.color); m.visible = true; m.position.set(cellX(c), BY, cellZ(r))
    })
    const [n, set] = fullLines(tmp)
    if (n) { let k = 0; set.forEach((i) => { m4.makeRotationX(-Math.PI / 2); m4.setPosition(cellX(i % 8), 0.62, cellZ(i >> 3)); hl.setMatrixAt(k++, m4) }); hl.count = k; hl.instanceMatrix.needsUpdate = true }
  }

  /* ---- input ---- */
  const ray = new THREE.Raycaster(), ndc = new THREE.Vector2(), plane = new THREE.Plane(new THREE.Vector3(0, 1, 0), -1.1), pick = new THREE.Plane(new THREE.Vector3(0, 1, 0), -0.4), hit = new THREE.Vector3()
  let drag = null
  function toNdc(e) { const r = canvas.getBoundingClientRect(); ndc.set(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1) }
  function onDown(e) {
    if (busy || over) return
    toNdc(e); ray.setFromCamera(ndc, camera)
    // generous hit test: nearest tray slot to the touch
    if (!ray.ray.intersectPlane(pick, hit)) return
    let best = -1, bd = 9
    hand.forEach((g, k) => { if (!g) return; const d = Math.hypot(hit.x - SLOT_X[k], (hit.z - SLOT_Z) * 1.2); if (d < bd) { bd = d; best = k } })
    if (best < 0 || bd > 2.6) return
    const g = hand[best]
    drag = { k: best, g, r: -9, c: -9 }
    try { canvas.setPointerCapture(e.pointerId) } catch {}
    sfx.play('pop')
    const s0 = g.scale.x
    tw(0.18, (e2) => g.scale.setScalar(s0 + (1 - s0) * e2), E.back)
    onMove(e)
  }
  function onMove(e) {
    if (!drag) return
    toNdc(e); ray.setFromCamera(ndc, camera)
    if (!ray.ray.intersectPlane(plane, hit)) return
    const g = drag.g, u = g.userData
    g.position.set(hit.x, 1.1, hit.z - 2.3)
    g.rotation.set(0, 0, 0)
    const c = Math.round(g.position.x - u.cx + 3.5), r = Math.round(g.position.z - u.cz + 3.5)
    if (c !== drag.c || r !== drag.r) { drag.c = c; drag.r = r; setGhosts({ s: u.s, r, c, color: u.c }) }
  }
  function onUp() {
    if (!drag) return
    const d = drag; drag = null; setGhosts(null)
    const g = d.g, u = g.userData
    if (fits(u.s, d.r, d.c)) { place(d.k, d.r, d.c); return }
    sfx.play('bad')
    const from = g.position.clone(), s0 = g.scale.x
    busy = true
    tw(0.32, (e) => { g.position.lerpVectors(from, new THREE.Vector3(SLOT_X[d.k], 0.45, SLOT_Z), e); g.scale.setScalar(s0 + (TRAY_S - s0) * e) }, E.back).then(() => (busy = false))
  }
  canvas.addEventListener('pointerdown', onDown)
  canvas.addEventListener('pointermove', onMove)
  canvas.addEventListener('pointerup', onUp)
  canvas.addEventListener('pointercancel', onUp)

  /* ---- placing & clearing ---- */
  function screenOf(x, y, z) {
    const v = new THREE.Vector3(x, y, z).project(camera), r = canvas.getBoundingClientRect()
    return [r.left + ((v.x + 1) / 2) * r.width, r.top + ((1 - v.y) / 2) * r.height]
  }
  async function place(k, r, c) {
    busy = true
    const g = hand[k], u = g.userData
    hand[k] = null
    const blocks = [...g.children]
    blocks.forEach((m, j) => {
      const [dr, dc] = u.s[j]
      const rr = r + dr, cc = c + dc
      const wp = new THREE.Vector3(); m.getWorldPosition(wp)
      scene.add(m); m.position.copy(wp); m.rotation.set(0, 0, 0)
      grid[rr * 8 + cc] = { c: u.c, m }
      const tx = cellX(cc), tz = cellZ(rr)
      tw(0.13, (e) => { m.position.set(wp.x + (tx - wp.x) * e, wp.y + (BY - wp.y) * e, wp.z + (tz - wp.z) * e) }, E.in, j * 0.025).then(() => {
        ring(tx, tz, '#cfe0ff', 0.7)
        tw(0.42, (e) => { const sq = 1 - e; m.scale.set(1 + 0.22 * sq * Math.cos(e * 9), 1 - 0.38 * sq * Math.cos(e * 9), 1 + 0.22 * sq * Math.cos(e * 9)) }, (t) => t)
      })
    })
    scene.remove(g)
    sfx.play('pop')
    await new Promise((res) => setTimeout(res, RM ? 0 : 170 + blocks.length * 25))

    const [n, set] = fullLines(grid.map((x) => !!x))
    streak = n ? streak + 1 : 0
    const pts = u.s.length + n * n * 10 * Math.max(1, streak)
    score += pts
    api.score(score)
    if (!RM) heroScore.animate([{ transform: 'scale(1.35)', color: '#ffd23f' }, { transform: 'scale(1)' }], { duration: 320, easing: 'cubic-bezier(.3,1.6,.5,1)' })
    const [sx, sy] = screenOf(cellX(c), 1, cellZ(r))
    floatText(sx, sy, '+' + pts, '#fff', n ? 34 : 24)

    if (n) await runClear(n, set, r, c)
    if (hand.every((x) => !x)) deal()
    busy = false
    checkOver()
  }
  async function runClear(n, set, r, c) {
      sfx.play(n > 1 ? 'combo' : 'clear')
      shake = 0.18 + n * 0.1
      bloomKick = 0.9 + n * 0.3
      if (n >= 2 || streak >= 2) {
        const [bx, by] = screenOf(0, 1, -0.5)
        floatText(bx, by, n >= 2 ? WORDS[Math.min(n, 4)] : 'COMBO ×' + streak, COLORS[(n + streak) % COLORS.length], 48)
      }
      if (n >= 3) confetti()
      const cr = r + 0.5, cc0 = c + 0.5
      let maxDelay = 0
      set.forEach((i) => {
        const cell = grid[i]; grid[i] = null
        const m = cell.m, delay = Math.hypot((i >> 3) - cr, (i % 8) - cc0) * 0.035
        maxDelay = Math.max(maxDelay, delay)
        const spin = (Math.random() - 0.5) * 8
        tw(0.34, (e) => { m.position.y = BY + Math.sin(e * Math.PI) * 1.2 + e * 0.6; m.rotation.set(spin * e, spin * 0.6 * e, 0); const s = 1 + Math.sin(e * Math.PI) * 0.35 - e * e; m.scale.setScalar(Math.max(0.001, s)) }, (t) => t, delay).then(() => {
          shatter(m.position, cell.c, 9, 1); scene.remove(m)
        })
        setTimeout(() => ring(m.position.x, m.position.z, cell.c, 1.1), delay * 1000)
      })
      await new Promise((res) => setTimeout(res, RM ? 0 : (maxDelay + 0.38) * 1000))
      }
  function checkOver() {
    const left = hand.filter(Boolean)
    left.forEach((g) => g.children.forEach((m) => (m.material = anyFit(g.userData.s) ? blockMat(g.userData.c) : greyMat)))
    if (!left.length || left.some((g) => anyFit(g.userData.s))) return
    over = true
    sfx.play('lose')
    const cells = grid.map((x, i) => [x, i]).filter(([x]) => x)
    cells.forEach(([x, i]) => tw(0.25, (e) => { if (e > 0.5) x.m.material = greyMat; x.m.position.y = BY + Math.sin(e * Math.PI) * 0.4 }, (t) => t, ((i % 8) + (i >> 3)) * 0.04))
    setTimeout(() => api.over(score, 'No more room for any piece.'), RM ? 300 : 1300)
  }

  /* ---- loop ---- */
  let W = 1, H = 1
  function layout() {
    W = wrap.clientWidth || 1; H = wrap.clientHeight || 1
    renderer.setSize(W, H, false)
    composer?.setSize(W, H)
    bloom?.resolution.set(W / 2, H / 2)
    camera.aspect = W / H
    const t = Math.tan((camera.fov * Math.PI) / 360)
    const dW = 10.4 / 2 / (t * camera.aspect), dH = 13.4 / 2 / t
    const d = Math.max(dW * 1.02, dH * 0.9)
    camBase.copy(target).addScaledVector(camDir, d)
    camera.position.copy(camBase)
    camera.lookAt(target)
    camera.updateProjectionMatrix()
  }
  const ro = new ResizeObserver(layout); ro.observe(wrap); layout()

  let raf = 0, last = performance.now()
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000); last = now; time += dt
    stepTweens(dt); stepShards(dt); stepRings(dt)
    hand.forEach((g, k) => { if (g && (!drag || drag.g !== g) && !busy && g.scale.x <= TRAY_S + 0.01) trayPose(g, k) })
    if (hl.count) hlMat.opacity = 0.25 + Math.sin(time * 10) * 0.15
    if (sparks) { const a = sparks.geometry.attributes.position; for (let i = 0; i < a.count; i++) { let y = a.getY(i) + dt * 0.4; if (y > 3) y = -10; a.setY(i, y) } a.needsUpdate = true }
    rimMesh.material.emissiveIntensity = 0.45 + Math.sin(time * 2) * 0.1 + bloomKick * 0.4
    if (shake > 0 && !RM) { shake = Math.max(0, shake - dt); const s = shake * 0.9; camera.position.set(camBase.x + (Math.random() - 0.5) * s, camBase.y + (Math.random() - 0.5) * s, camBase.z + (Math.random() - 0.5) * s) } else camera.position.copy(camBase)
    camera.lookAt(target)
    if (shownScore < score) { shownScore = Math.min(score, shownScore + Math.max(1, Math.ceil((score - shownScore) * dt * 8))); heroScore.textContent = shownScore }
    if (bloom) { bloomKick = Math.max(0, bloomKick - dt * 2.5); bloom.strength = 0.5 + bloomKick }
    if (composer) composer.render(); else renderer.render(scene, camera)
    raf = requestAnimationFrame(frame)
  }
  deal()
  api.score(0)
  if (/debug/.test(location.search)) window.__b3clear = () => { for (let c = 0; c < 8; c++) if (!grid[24 + c]) { const m = mkBlock(COLORS[c]); m.position.set(cellX(c), BY, cellZ(3)); scene.add(m); grid[24 + c] = { c: COLORS[c], m } } streak = 1; const [n, set] = fullLines(grid.map((x) => !!x)); runClear(n, set, 3, 3) }
  raf = requestAnimationFrame(frame)

  return {
    stop() {
      cancelAnimationFrame(raf); ro.disconnect()
      canvas.removeEventListener('pointerdown', onDown); canvas.removeEventListener('pointermove', onMove)
      canvas.removeEventListener('pointerup', onUp); canvas.removeEventListener('pointercancel', onUp)
      geos.forEach((g) => g.dispose()); mats.forEach((m) => m.dispose()); envRT.dispose(); composer?.dispose(); renderer.dispose()
      wrap.remove()
    },
  }
}
