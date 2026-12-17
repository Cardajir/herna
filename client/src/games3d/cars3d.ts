// @ts-nocheck
/* Car Out in 3D with real KayKit City Builder cars, buildings and street props. */
import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
import { MeshoptDecoder } from 'three/examples/jsm/libs/meshopt_decoder.module.js'
import { sfx } from '../audio'
import { feel, makeShaker, useShaker } from '../feel'
import { effectiveQuality } from '../meta'
import { store } from '../storage'
import { floatText } from '../classic/engine'

const RM = matchMedia('(prefers-reduced-motion: reduce)').matches
const DV = { U: [-1, 0], D: [1, 0], L: [0, -1], R: [0, 1] }
const CAR_FRONT = 1 // KayKit cars face +Z
let cityP = null
const loadCity = () => cityP || (cityP = new Promise((res, rej) => new GLTFLoader().setMeshoptDecoder(MeshoptDecoder).load(import.meta.env.BASE_URL + 'models/kk/city.glb', res, undefined, (e) => { cityP = null; rej(e) })))

const E = { out: (t) => 1 - (1 - t) ** 3, in: (t) => t * t * t, elastic: (t) => (t === 0 || t === 1 ? t : 2 ** (-9 * t) * Math.sin((t * 10 - 0.75) * (2 * Math.PI) / 3) + 1) }

export function mountCars3D(stage, api) {
  let lvl = store.get('lvl:parking', 1)
  const q = effectiveQuality(), hi = q !== 'low'
  const wrap = document.createElement('div')
  wrap.style.cssText = 'position:absolute;inset:0;touch-action:none'
  wrap.innerHTML = '<canvas style="width:100%;height:100%;display:block;touch-action:none"></canvas><div class="cinfo" style="position:absolute;left:0;right:0;bottom:calc(14px + env(safe-area-inset-bottom));text-align:center;pointer-events:none;font:400 22px Lilita One,sans-serif;color:#fff;-webkit-text-stroke:5px #1a1440;paint-order:stroke fill"></div>'
  stage.append(wrap)
  const canvas = wrap.querySelector('canvas'), info = wrap.querySelector('.cinfo')

  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' })
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, q === 'high' ? 2 : 1.5))
  renderer.outputColorSpace = THREE.SRGBColorSpace
  renderer.toneMapping = THREE.NeutralToneMapping ?? THREE.ACESFilmicToneMapping
  renderer.toneMappingExposure = 0.95
  renderer.shadowMap.enabled = hi
  renderer.shadowMap.type = THREE.PCFSoftShadowMap
  const scene = new THREE.Scene()
  scene.background = new THREE.Color('#7cc65a')
  const pmrem = new THREE.PMREMGenerator(renderer), envRT = pmrem.fromScene(new RoomEnvironment(), 0.04)
  scene.environment = envRT.texture; scene.environmentIntensity = 0.35; pmrem.dispose()
  scene.add(new THREE.HemisphereLight(0xfff4e0, 0x6a8a5a, 1.0))
  const sun = new THREE.DirectionalLight(0xffe8c8, 2.0)
  sun.position.set(6, 14, 8); sun.castShadow = hi; sun.shadow.mapSize.set(1024, 1024)
  Object.assign(sun.shadow.camera, { left: -12, right: 12, top: 12, bottom: -12, near: 1, far: 50 }); sun.shadow.bias = -0.0006; sun.shadow.radius = 4
  scene.add(sun)
  const camera = new THREE.PerspectiveCamera(40, 1, 0.1, 200)
  const shaker = makeShaker(0.18, 0.01); useShaker(shaker); const camBase = new THREE.Vector3()

  const geos = [], mats = [], texs = []
  const G = (g) => (geos.push(g), g), M = (m) => (mats.push(m), m), T = (t) => (texs.push(t), t)
  let city = null, models = null
  const level = new THREE.Group(); scene.add(level)

  /* ---- level generation (always solvable) ---- */
  let N, cars, occ, left, bumps, busy = false, CELL = 1.25
  const cellsOf = (c) => { const h = c.d === 'L' || c.d === 'R'; return [[c.r, c.c], h ? [c.r, c.c + 1] : [c.r + 1, c.c]] }
  const head = (c) => (c.d === 'R' ? [c.r, c.c + 1] : c.d === 'D' ? [c.r + 1, c.c] : [c.r, c.c])
  const free = (c, o) => { let [r, cc] = head(c); const [dr, dc] = DV[c.d]; let k = 0; r += dr; cc += dc; while (r >= 0 && r < N && cc >= 0 && cc < N) { if (o[r * N + cc] != null) return { ok: false, k, hit: o[r * N + cc] }; r += dr; cc += dc; k++ } return { ok: true, k } }
  function build() {
    N = lvl < 4 ? 6 : lvl < 10 ? 7 : 8
    const want = Math.min(Math.floor(N * N * 0.36), 5 + lvl)
    for (let t = 0; t < 400; t++) {
      const cs = [], o = Array(N * N).fill(null)
      for (let a = 0; a < 600 && cs.length < want; a++) {
        const d = 'UDLR'[(Math.random() * 4) | 0], h = d === 'L' || d === 'R'
        const c = { d, r: (Math.random() * (h ? N : N - 1)) | 0, c: (Math.random() * (h ? N - 1 : N)) | 0, id: cs.length, model: (Math.random() * 5) | 0 }
        const cl = cellsOf(c); if (cl.some(([r, cc]) => o[r * N + cc] != null)) continue
        cl.forEach(([r, cc]) => (o[r * N + cc] = c.id)); cs.push(c)
      }
      const o2 = o.slice(), rest = cs.slice(); let prog = true
      while (prog && rest.length) { prog = false; for (let i = 0; i < rest.length; i++) if (free(rest[i], o2).ok) { cellsOf(rest[i]).forEach(([r, cc]) => (o2[r * N + cc] = null)); rest.splice(i, 1); prog = true; break } }
      if (!rest.length && cs.length >= want - 2) { cars = cs; occ = o; return }
    }
  }
  const cx = (c) => (c - (N - 1) / 2) * CELL, cz = (r) => (r - (N - 1) / 2) * CELL

  /* ---- props baked from the KayKit scenes ---- */
  function prep(idx) {
    const root = city.scenes[idx].clone(true)
    root.traverse((o) => { if (o.isMesh) { o.castShadow = hi; o.receiveShadow = hi } })
    return root
  }
  function arrowTex() {
    const c = document.createElement('canvas'); c.width = c.height = 128; const g = c.getContext('2d')
    g.lineJoin = 'round'; g.lineCap = 'round'
    g.beginPath(); g.moveTo(64, 14); g.lineTo(112, 70); g.lineTo(82, 70); g.lineTo(82, 114); g.lineTo(46, 114); g.lineTo(46, 70); g.lineTo(16, 70); g.closePath()
    g.lineWidth = 14; g.strokeStyle = '#1a1440'; g.stroke(); g.fillStyle = '#ffffff'; g.fill()
    const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; return t
  }
  let arrowMat = null
  const arrowGeo = G(new THREE.PlaneGeometry(0.62, 0.62))

  function lotTexture() {
    const c = document.createElement('canvas'); c.width = c.height = 512; const g = c.getContext('2d')
    g.fillStyle = '#4b505e'; g.fillRect(0, 0, 512, 512)
    for (let i = 0; i < 4000; i++) { g.fillStyle = Math.random() < 0.5 ? 'rgba(255,255,255,.05)' : 'rgba(0,0,0,.08)'; g.fillRect(Math.random() * 512, Math.random() * 512, 2, 2) }
    for (let i = 0; i < 8; i++) { const x = Math.random() * 512, y = Math.random() * 512, gr = g.createRadialGradient(x, y, 0, x, y, 60); gr.addColorStop(0, 'rgba(0,0,0,.14)'); gr.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = gr; g.fillRect(x - 60, y - 60, 120, 120) }
    const s = 512 / N; g.strokeStyle = 'rgba(255,255,255,.55)'; g.lineWidth = 4; g.setLineDash([s * 0.55, s * 0.45])
    for (let i = 1; i < N; i++) { g.beginPath(); g.moveTo(i * s, 0); g.lineTo(i * s, 512); g.stroke(); g.beginPath(); g.moveTo(0, i * s); g.lineTo(512, i * s); g.stroke() }
    const t = T(new THREE.CanvasTexture(c)); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; return t
  }

  function buildScene() {
    level.clear()
    const size = N * CELL
    // lot, curb, sidewalk, grass
    const lot = new THREE.Mesh(G(new THREE.PlaneGeometry(size, size)), M(new THREE.MeshStandardMaterial({ map: lotTexture(), roughness: 0.92 })))
    lot.rotation.x = -Math.PI / 2; lot.receiveShadow = true; level.add(lot)
    const curbMat = M(new THREE.MeshStandardMaterial({ color: 0xffcc33, roughness: 0.6 }))
    for (const [w, d, x, z] of [[size + 0.5, 0.25, 0, -size / 2 - 0.125], [size + 0.5, 0.25, 0, size / 2 + 0.125], [0.25, size, -size / 2 - 0.125, 0], [0.25, size, size / 2 + 0.125, 0]]) {
      const m = new THREE.Mesh(G(new RoundedBoxGeometry(w, 0.18, d, 2, 0.06)), curbMat); m.position.set(x, 0.09, z); m.receiveShadow = true; level.add(m)
    }
    const walk = new THREE.Mesh(G(new THREE.PlaneGeometry(size + 4, size + 4)), M(new THREE.MeshStandardMaterial({ color: 0xc9ccd6, roughness: 0.9 })))
    walk.rotation.x = -Math.PI / 2; walk.position.y = -0.02; walk.receiveShadow = true; level.add(walk)
    // city around the lot
    const ring = size / 2 + 3.2
    const bIdx = [5, 6, 7, 8, 9, 10]
    let k = 0
    for (let i = -2; i <= 2; i++) for (const [x, z, ry] of [[i * 2.4, -ring, 0], [-ring, i * 2.4, Math.PI / 2], [ring, i * 2.4, -Math.PI / 2], [i * 2.4, ring + 0.6, 0]]) {
      const b = prep(bIdx[k++ % bIdx.length]); b.scale.setScalar(1.15); b.position.set(x, 0, z); b.rotation.y = ry; level.add(b)
    }
    for (const [x, z] of [[-size / 2 - 1.1, -size / 2 - 1.1], [size / 2 + 1.1, -size / 2 - 1.1], [-size / 2 - 1.1, size / 2 + 1.1], [size / 2 + 1.1, size / 2 + 1.1]]) {
      const l = prep(12); l.scale.setScalar(2.2); l.position.set(x, 0, z); l.rotation.y = Math.atan2(-x, -z) + Math.PI / 2; level.add(l)
    }
    for (let i = 0; i < 14; i++) {
      const a = (i / 14) * Math.PI * 2, r = size / 2 + 1.0 + (i % 2) * 0.3
      const b = prep(11); b.scale.setScalar(3 + Math.random()); b.position.set(Math.cos(a) * r * 1.02, 0, Math.sin(a) * r * 1.02)
      if (Math.abs(b.position.x) < size / 2 + 0.6 && Math.abs(b.position.z) < size / 2 + 0.6) continue
      level.add(b)
    }
    const h = prep(14); h.scale.setScalar(2.4); h.position.set(size / 2 + 0.8, 0, size / 2 - 1); level.add(h)
    const bn = prep(15); bn.scale.setScalar(2.4); bn.position.set(-size / 2 - 0.9, 0, 0.5); bn.rotation.y = Math.PI / 2; level.add(bn)
    const dm = prep(17); dm.scale.setScalar(2.2); dm.position.set(size / 2 + 1.2, 0, -1.6); dm.rotation.y = -Math.PI / 2; level.add(dm)
    // cars
    const len = 2 * CELL - 0.3, s = len / 0.94
    cars.forEach((c, i) => {
      const g = new THREE.Group()
      const body = prep(c.model); body.scale.setScalar(s); g.add(body)
      const ar = new THREE.Mesh(arrowGeo, arrowMat); ar.rotation.x = -Math.PI / 2; ar.position.set(0, 0.36 * s + 0.08, 0); ar.renderOrder = 3; g.add(ar)
      const [a, b] = cellsOf(c)
      g.position.set((cx(a[1]) + cx(b[1])) / 2, 0, (cz(a[0]) + cz(b[0])) / 2)
      g.rotation.y = { D: 0, U: Math.PI, R: Math.PI / 2, L: -Math.PI / 2 }[c.d] + (CAR_FRONT > 0 ? 0 : Math.PI)
      g.userData = { car: c, arrow: ar }
      c.g = g; level.add(g)
      if (!RM) { g.scale.setScalar(0.001); tw(0.45, (e) => g.scale.setScalar(Math.max(0.001, e)), E.elastic, i * 0.045) }
    })
    layout()
  }

  /* ---- tweens & smoke ---- */
  let tweens = []
  const tw = (dur, fn, ease = E.out, delay = 0) => new Promise((res) => tweens.push({ t: -delay, dur: RM ? 0.001 : dur, fn, ease, res }))
  function stepTweens(dt) { const k2 = []; for (const w of tweens) { w.t += dt; if (w.t < 0) { k2.push(w); continue } const k = Math.min(1, w.t / w.dur); w.fn(w.ease(k), k); if (k < 1) k2.push(w); else w.res() } tweens = k2 }
  const smokeGeo = G(new THREE.SphereGeometry(0.22, 10, 8)), puffs = []
  function smoke(p, n = 5) {
    if (RM) return
    for (let i = 0; i < n; i++) {
      const m = new THREE.Mesh(smokeGeo, M(new THREE.MeshStandardMaterial({ color: 0xf2f2f2, transparent: true, opacity: 0.85, roughness: 1 })))
      m.position.set(p.x + (Math.random() - 0.5) * 0.5, 0.25 + Math.random() * 0.2, p.z + (Math.random() - 0.5) * 0.5); scene.add(m)
      puffs.push({ m, t: 0, v: new THREE.Vector3((Math.random() - 0.5) * 0.6, 0.8 + Math.random() * 0.6, (Math.random() - 0.5) * 0.6) })
    }
  }
  function stepSmoke(dt) { for (let i = puffs.length - 1; i >= 0; i--) { const p = puffs[i]; p.t += dt; p.m.position.addScaledVector(p.v, dt); const s = 1 + p.t * 3; p.m.scale.setScalar(s); p.m.material.opacity = Math.max(0, 0.85 * (1 - p.t / 0.8)); if (p.t > 0.8) { scene.remove(p.m); p.m.material.dispose(); puffs.splice(i, 1) } } }

  /* ---- input ---- */
  const ray = new THREE.Raycaster(), ndc = new THREE.Vector2()
  function screenOf(v) { const p = v.clone().project(camera), r = canvas.getBoundingClientRect(); return [r.left + ((p.x + 1) / 2) * r.width, r.top + ((1 - p.y) / 2) * r.height] }
  function onTap(e) {
    if (busy || !cars) return
    const r = canvas.getBoundingClientRect(); ndc.set(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1)
    ray.setFromCamera(ndc, camera)
    const hits = ray.intersectObjects(cars.filter((c) => !c.gone).map((c) => c.g), true)
    if (!hits.length) return
    let o = hits[0].object; while (o && !o.userData.car) o = o.parent
    if (o) drive(o.userData.car)
  }
  canvas.addEventListener('pointerup', onTap)

  function drive(c) {
    if (c.gone || c.moving) return
    const f = free(c, occ), [dr, dc] = DV[c.d], g = c.g, from = g.position.clone(), dir = new THREE.Vector3(dc, 0, dr)
    if (!f.ok) {
      bumps++; showInfo(); c.moving = true; sfx.play('bad')
      const dist = f.k * CELL + 0.12
      tw(0.08 + f.k * 0.06, (e) => g.position.copy(from).addScaledVector(dir, dist * e), (t) => t * t).then(() => {
        const hit = cars[f.hit]; if (hit?.g) { const hg = hit.g, r0 = hg.rotation.z; tw(0.5, (e, k) => (hg.rotation.z = r0 + Math.sin(k * 18) * 0.12 * (1 - k)), (t) => t) }
        const [sx, sy] = screenOf(g.position.clone().addScaledVector(dir, 0.8).setY(1)); floatText(sx, sy, 'BAM!', '#ff3b5c', 30); feel('medium')
        return tw(0.45, (e) => g.position.copy(from).addScaledVector(dir, dist * (1 - e)), E.elastic)
      }).then(() => (c.moving = false))
      return
    }
    c.gone = true; sfx.play('whoosh'); feel('small', { stop: false })
    cellsOf(c).forEach(([r, cc]) => (occ[r * N + cc] = null))
    left--; showInfo()
    smoke(from.clone().addScaledVector(dir, -CELL), 6)
    const far = N * CELL + 6
    tw(0.12, (e) => { g.position.copy(from).addScaledVector(dir, -0.18 * e); g.rotation.x = -dir.z * 0.05 * e }, E.out)
      .then(() => tw(0.75, (e) => { g.position.copy(from).addScaledVector(dir, -0.18 + (far + 0.18) * e); g.rotation.x = 0 }, E.in))
      .then(() => { level.remove(g) })
    if (!left) {
      busy = true; feel('medium', { stop: false })
      setTimeout(() => { lvl++; store.set('lvl:parking', lvl); api.level(lvl - 1, bumps ? `Lot cleared with ${bumps} crash${bumps > 1 ? 'es' : ''}.` : 'Lot cleared without a single crash!', start, bumps ? (bumps < 3 ? 2 : 1) : 3) }, 900)
    }
  }
  function showInfo() { info.textContent = `Cars left: ${left}` + (bumps ? ` · crashes: ${bumps}` : '') }

  /* ---- loop ---- */
  let W = 1, H = 1
  function layout() {
    W = wrap.clientWidth || 1; H = wrap.clientHeight || 1
    renderer.setSize(W, H, false); camera.aspect = W / H
    const size = (N || 6) * CELL + 0.9, t = Math.tan((camera.fov * Math.PI) / 360)
    const d = Math.max((size / 2) / (t * camera.aspect), (size * 0.75 / 2) / t) * 1.0
    const dir = new THREE.Vector3(0, 1, 0.72).normalize()
    camera.position.copy(dir.multiplyScalar(d)); camera.position.z += 0.9; camera.lookAt(0, 0, 0.9); camera.updateProjectionMatrix(); camBase.copy(camera.position)
  }
  const ro = new ResizeObserver(layout); ro.observe(wrap); layout()
  let raf = 0, last = performance.now(), time = 0
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000); last = now; time += dt
    stepTweens(dt); stepSmoke(dt)
    if (cars) cars.forEach((c, i) => { if (!c.gone && c.g) c.g.userData.arrow.position.y = 0.36 * ((2 * CELL - 0.3) / 0.94) + 0.1 + Math.sin(time * 4 + i) * 0.05 })
    const sh = shaker.sample(); camera.position.set(camBase.x + sh.x, camBase.y, camBase.z + sh.y); camera.lookAt(sh.x * 0.3, 0, 0.9); camera.rotation.z += sh.roll
    renderer.render(scene, camera)
    raf = requestAnimationFrame(frame)
  }
  raf = requestAnimationFrame(frame)

  let alive = true
  function start() { if (!alive || !city) return; busy = false; build(); left = cars.length; bumps = 0; api.score(lvl); buildScene(); showInfo() }
  info.textContent = 'Loading…'
  loadCity().then((gltf) => { if (!alive) return; city = gltf; arrowMat = M(new THREE.MeshBasicMaterial({ map: arrowTex(), transparent: true, depthWrite: false })); start() })
    .catch(() => (info.textContent = 'Could not load the cars – tap restart'))

  return {
    stop() {
      useShaker(null); alive = false; cancelAnimationFrame(raf); ro.disconnect(); canvas.removeEventListener('pointerup', onTap)
      geos.forEach((g) => g.dispose()); mats.forEach((m) => m.dispose()); texs.forEach((t) => t.dispose()); envRT.dispose(); renderer.dispose(); wrap.remove()
    },
  }
}
