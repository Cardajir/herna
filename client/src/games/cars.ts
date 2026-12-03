import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { sfx } from '../audio'
import { store } from '../storage'
import { look } from '../look'
import { Bin, glossyEnv, makeRenderer, plastic, resize } from '../three/kit'
import type { GameDef } from './types'

const DV: Record<string, [number, number]> = { U: [-1, 0], D: [1, 0], L: [0, -1], R: [0, 1] }
const S = 1.35

type Car = { d: string; r: number; c: number; id: number; color: string; gone?: boolean; moving?: boolean; group: THREE.Group }

export const carsGame: GameDef = {
  id: 'parking',
  name: 'Car Out',
  theme: 'Midnight Lot',
  tag: '3D',
  lv: true,
  accent: '#2a3144',
  leftLabel: 'Level',
  rightLabel: 'Max',
  tutorial: 'Tap a car to drive it straight off the lot. If something is in the way, it bumps back.',
  mount(stage, api) {
    let lvl = store.get('lvl:parking', 1)
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const info = document.createElement('p')
    info.className = 'lot-info'
    stage.append(info)

    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const theme = look('parking')
    const COLORS = theme.cars.paints
    const scene = new THREE.Scene()
    scene.background = new THREE.Color(theme.cars.sky)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xd5e4ff, 0x2a2418, 0.7))
    const key = new THREE.DirectionalLight(0xfff4dd, 1.6)
    key.position.set(6, 14, 8)
    scene.add(key)
    scene.add(new THREE.AmbientLight(0xffffff, 0.3))
    const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 80)

    let N = 6
    let cars: Car[] = []
    let occ: (number | null)[] = []
    let left = 0
    let bumps = 0
    let busy = false

    const bodyGeo = bin.geo(new RoundedBoxGeometry(0.95, 0.42, 1.85, 3, 0.16))
    const cabinGeo = bin.geo(new RoundedBoxGeometry(0.78, 0.32, 0.85, 3, 0.12))
    const wheelGeo = bin.geo(new THREE.CylinderGeometry(0.16, 0.16, 0.12, 10))
    wheelGeo.rotateZ(Math.PI / 2)
    const glassMat = bin.mat(new THREE.MeshStandardMaterial({ color: 0x9fd4ff, roughness: 0.08, metalness: 0.1, transparent: true, opacity: 0.8 }))
    const wheelMat = plastic(bin, '#1a1a1a', 0.7)
    const lampMat = bin.mat(new THREE.MeshStandardMaterial({ color: 0xfff3c4, emissive: 0xffe7a0, emissiveIntensity: 0.8 }))
    const tailMat = bin.mat(new THREE.MeshStandardMaterial({ color: 0xff2a2a, emissive: 0xff1a1a, emissiveIntensity: 0.5 }))

    function cell(r: number, c: number) {
      return { x: (c - (N - 1) / 2) * S, z: (r - (N - 1) / 2) * S }
    }
    function cellsOf(c: Car) {
      const h = c.d === 'L' || c.d === 'R'
      return [[c.r, c.c], h ? [c.r, c.c + 1] : [c.r + 1, c.c]] as [number, number][]
    }
    function head(c: Car): [number, number] {
      if (c.d === 'R') return [c.r, c.c + 1]
      if (c.d === 'D') return [c.r + 1, c.c]
      return [c.r, c.c]
    }
    function free(c: Car) {
      let [r, cc] = head(c)
      const [dr, dc] = DV[c.d]
      let k = 0
      r += dr
      cc += dc
      while (r >= 0 && r < N && cc >= 0 && cc < N) {
        if (occ[r * N + cc] != null) return { ok: false, k, hit: occ[r * N + cc]! }
        r += dr
        cc += dc
        k++
      }
      return { ok: true, k, hit: -1 }
    }

    function yaw(d: string) {
      if (d === 'D') return 0
      if (d === 'U') return Math.PI
      if (d === 'R') return -Math.PI / 2
      return Math.PI / 2
    }

    function makeCar(c: Car) {
      const group = new THREE.Group()
      const bodyMat = plastic(bin, c.color, 0.28, 0.12)
      const body = new THREE.Mesh(bodyGeo, bodyMat)
      body.position.y = 0.38
      const cabin = new THREE.Mesh(cabinGeo, glassMat)
      cabin.position.set(0, 0.68, -0.05)
      group.add(body, cabin)
      const wheels: [number, number][] = [[-0.55, 0.58], [0.55, 0.58], [-0.55, -0.58], [0.55, -0.58]]
      for (const [x, z] of wheels) {
        const w = new THREE.Mesh(wheelGeo, wheelMat)
        w.position.set(x, 0.16, z)
        group.add(w)
      }
      const hl1 = new THREE.Mesh(bin.geo(new THREE.SphereGeometry(0.07, 8, 6)), lampMat)
      const hl2 = hl1.clone()
      hl1.position.set(-0.28, 0.42, 0.9)
      hl2.position.set(0.28, 0.42, 0.9)
      const tl = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(0.16, 0.08, 0.05)), tailMat)
      const tl2 = tl.clone()
      tl.position.set(-0.28, 0.42, -0.92)
      tl2.position.set(0.28, 0.42, -0.92)
      const arrow = new THREE.Mesh(bin.geo(new THREE.ConeGeometry(0.16, 0.36, 4)), bin.mat(new THREE.MeshStandardMaterial({ color: 0xffffff, emissive: 0xffffff, emissiveIntensity: 0.35, roughness: 0.3 })))
      arrow.rotation.x = Math.PI / 2
      arrow.position.set(0, 0.95, 0.25)
      group.add(hl1, hl2, tl, tl2, arrow)
      group.rotation.y = yaw(c.d)
      const spots = cellsOf(c)
      const a = cell(spots[0][0], spots[0][1])
      const b = cell(spots[1][0], spots[1][1])
      group.position.set((a.x + b.x) / 2, 0, (a.z + b.z) / 2)
      group.userData.car = c
      group.traverse((o) => { o.userData.car = c })
      c.group = group
      scene.add(group)
      const shadow = new THREE.Mesh(
        bin.geo(new THREE.PlaneGeometry(1.1, 2)),
        bin.mat(new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.28, depthWrite: false })),
      )
      shadow.rotation.x = -Math.PI / 2
      shadow.position.set(group.position.x, 0.02, group.position.z)
      shadow.rotation.z = -group.rotation.y
      scene.add(shadow)
      c.group.userData.shadow = shadow
    }

    function showInfo() {
      info.textContent = `Cars left: ${left}` + (bumps ? ` · crashes: ${bumps}` : '')
    }

    function buildLot() {
      const old = scene.getObjectByName('lot')
      if (old) scene.remove(old)
      const lot = new THREE.Group()
      lot.name = 'lot'
      const pad = new THREE.Mesh(
        bin.geo(new THREE.BoxGeometry(N * S + 0.8, 0.25, N * S + 0.8)),
        plastic(bin, theme.cars.lot, 0.85),
      )
      pad.position.y = -0.12
      lot.add(pad)
      const lineMat = bin.mat(new THREE.MeshStandardMaterial({ color: theme.cars.line, roughness: 0.4, emissive: theme.cars.line, emissiveIntensity: 0.2 }))
      const frame = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(N * S + 1.15, 0.18, N * S + 1.15)), lineMat)
      frame.position.y = -0.22
      lot.add(frame)
      const markMat = bin.mat(new THREE.MeshStandardMaterial({ color: 0xd5dbe8, roughness: 0.6 }))
      for (let r = 0; r < N; r++) for (let c = 0; c < N; c++) {
        const p = cell(r, c)
        const mark = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(0.08, 0.03, S * 0.55)), markMat)
        mark.position.set(p.x, 0.02, p.z)
        lot.add(mark)
      }
      scene.add(lot)
    }

    function build() {
      N = lvl < 4 ? 6 : lvl < 10 ? 7 : 8
      const want = Math.min(Math.floor(N * N * 0.36), 5 + lvl)
      for (let t = 0; t < 400; t++) {
        const cs: Omit<Car, 'group'>[] = []
        const o: (number | null)[] = Array(N * N).fill(null)
        const cellsOfT = (c: { d: string; r: number; c: number }) => {
          const h = c.d === 'L' || c.d === 'R'
          return [[c.r, c.c], h ? [c.r, c.c + 1] : [c.r + 1, c.c]] as [number, number][]
        }
        for (let a = 0; a < 600 && cs.length < want; a++) {
          const d = 'UDLR'[(Math.random() * 4) | 0]
          const h = d === 'L' || d === 'R'
          const c = {
            d,
            r: (Math.random() * (h ? N : N - 1)) | 0,
            c: (Math.random() * (h ? N - 1 : N)) | 0,
            id: cs.length,
            color: COLORS[(Math.random() * COLORS.length) | 0],
          }
          const cl = cellsOfT(c)
          if (cl.some(([r, cc]) => o[r * N + cc] != null)) continue
          cl.forEach(([r, cc]) => { o[r * N + cc] = c.id })
          cs.push(c)
        }
        const o2 = o.slice()
        const rest = cs.slice()
        let prog = true
        const freeT = (c: { d: string; r: number; c: number }) => {
          let [r, cc] = c.d === 'R' ? [c.r, c.c + 1] : c.d === 'D' ? [c.r + 1, c.c] : [c.r, c.c]
          const [dr, dc] = DV[c.d]
          r += dr
          cc += dc
          while (r >= 0 && r < N && cc >= 0 && cc < N) {
            if (o2[r * N + cc] != null) return false
            r += dr
            cc += dc
          }
          return true
        }
        while (prog && rest.length) {
          prog = false
          for (let i = 0; i < rest.length; i++) {
            if (freeT(rest[i])) {
              cellsOfT(rest[i]).forEach(([r, cc]) => { o2[r * N + cc] = null })
              rest.splice(i, 1)
              prog = true
              break
            }
          }
        }
        if (!rest.length && cs.length >= want - 2) {
          cars.forEach((c) => { scene.remove(c.group); const sh = c.group.userData.shadow as THREE.Object3D | undefined; if (sh) scene.remove(sh) })
          occ = o
          cars = cs.map((c) => ({ ...c, group: new THREE.Group() }))
          buildLot()
          cars.forEach((c) => makeCar(c))
          return
        }
      }
    }

    function gen() {
      build()
      left = cars.length
      bumps = 0
      busy = false
      api.score(lvl)
      showInfo()
      fit()
    }

    const raycaster = new THREE.Raycaster()
    const ndc = new THREE.Vector2()

    function drive(c: Car, dist: number, back: boolean, done: () => void) {
      const [dr, dc] = DV[c.d]
      const start = c.group.position.clone()
      const end = start.clone()
      end.x += dc * dist
      end.z += dr * dist
      const sh = c.group.userData.shadow as THREE.Object3D
      const t0 = performance.now()
      const dur = back ? 420 : 650
      const step = (t: number) => {
        let k = Math.min(1, (t - t0) / dur)
        if (back) k = k < 0.45 ? k / 0.45 : 1 - (k - 0.45) / 0.55
        const e = k < 0.5 ? 2 * k * k : 1 - Math.pow(-2 * k + 2, 2) / 2
        c.group.position.lerpVectors(start, end, back ? k : e)
        if (sh) sh.position.set(c.group.position.x, 0.02, c.group.position.z)
        if ((t - t0) / dur < 1) requestAnimationFrame(step)
        else done()
      }
      requestAnimationFrame(step)
    }

    canvas.addEventListener('pointerdown', (e) => {
      if (busy) return
      const rect = canvas.getBoundingClientRect()
      ndc.x = ((e.clientX - rect.left) / rect.width) * 2 - 1
      ndc.y = -((e.clientY - rect.top) / rect.height) * 2 + 1
      raycaster.setFromCamera(ndc, camera)
      const hits = raycaster.intersectObjects(scene.children, true)
      const car = hits.map((h) => h.object.userData.car as Car | undefined).find(Boolean)
      if (!car || car.gone || car.moving) return
      const f = free(car)
      if (!f.ok) {
        bumps++
        showInfo()
        sfx.play('crash')
        sfx.buzz(26)
        car.moving = true
        drive(car, (f.k + 0.35) * S, true, () => { car.moving = false })
        return
      }
      car.gone = true
      cellsOf(car).forEach(([r, cc]) => { occ[r * N + cc] = null })
      sfx.play('whoosh')
      sfx.buzz(10)
      drive(car, (f.k + 3) * S, false, () => {
        scene.remove(car.group)
        const sh = car.group.userData.shadow as THREE.Object3D | undefined
        if (sh) scene.remove(sh)
      })
      left--
      showInfo()
      if (!left) {
        busy = true
        setTimeout(() => {
          lvl++
          store.set('lvl:parking', lvl)
          api.level(lvl - 1, bumps ? `Lot cleared with ${bumps} crash${bumps > 1 ? 'es' : ''}.` : 'Lot cleared without a single crash!', () => gen(), bumps ? (bumps < 3 ? 2 : 1) : 3)
        }, 500)
      }
    })

    function fit() {
      resize(renderer, camera, stage)
      const span = N * S + 2
      const aspect = Math.max(0.45, camera.aspect)
      const dist = span / (2 * Math.tan((camera.fov * Math.PI) / 360) * Math.min(aspect, 0.85))
      camera.position.set(0, dist * 0.95, dist * 0.28)
      camera.lookAt(0, 0, 0)
      camera.updateProjectionMatrix()
    }
    const ro = new ResizeObserver(fit)
    ro.observe(stage)
    gen()
    let raf = 0
    const loop = () => { renderer.render(scene, camera); raf = requestAnimationFrame(loop) }
    raf = requestAnimationFrame(loop)
    return {
      stop() {
        cancelAnimationFrame(raf)
        ro.disconnect()
        bin.dispose()
        renderer.dispose()
        renderer.forceContextLoss()
      },
    }
  },
}
