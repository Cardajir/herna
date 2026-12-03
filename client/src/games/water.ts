import * as THREE from 'three'
import { sfx } from '../audio'
import { banner } from '../fx'
import { store } from '../storage'
import { look } from '../look'
import { Bin, glossyEnv, makeRenderer, plastic, resize } from '../three/kit'
import type { GameDef } from './types'

function shuffle<T>(a: T[]) {
  for (let i = a.length - 1; i > 0; i--) {
    const j = (Math.random() * (i + 1)) | 0
    ;[a[i], a[j]] = [a[j], a[i]]
  }
  return a
}

export const waterGame: GameDef = {
  id: 'water',
  name: 'Water Sort',
  theme: 'Potion Lab',
  tag: '3D',
  lv: true,
  accent: '#1a6b5c',
  leftLabel: 'Level',
  rightLabel: 'Max',
  tutorial: 'Tap a tube, then another, to pour the top colour. Sort each colour into its own tube.',
  mount(stage, api) {
    let lvl = store.get('lvl:water', 1)
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const tools = document.createElement('div')
    tools.className = 'tools'
    tools.innerHTML = '<button data-a="u">Undo</button><button data-a="t">+ Tube</button>'
    stage.append(tools)

    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const theme = look('water')
    const WC = theme.liquids
    const scene = new THREE.Scene()
    scene.background = new THREE.Color(theme.water.sky)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xd8fff4, 0x3a2a18, 0.75))
    const key = new THREE.DirectionalLight(0xfff6e4, 1.5)
    key.position.set(3, 10, 8)
    scene.add(key)
    scene.add(new THREE.AmbientLight(0xffffff, 0.35))
    const camera = new THREE.PerspectiveCamera(40, 1, 0.1, 80)

    const table = new THREE.Mesh(
      bin.geo(new THREE.BoxGeometry(12, 0.35, 3.2)),
      plastic(bin, theme.water.table, 0.55, 0.05),
    )
    table.position.set(0, -2.15, 0)
    scene.add(table)
    const shelf = new THREE.Mesh(
      bin.geo(new THREE.BoxGeometry(8, 0.2, 1.2)),
      plastic(bin, theme.water.shelf, 0.6),
    )
    shelf.position.set(-3.2, 1.6, -1.4)
    scene.add(shelf)

    const glassGeo = bin.geo(new THREE.CylinderGeometry(0.34, 0.38, 2.7, 20, 1, true))
    const glassMat = bin.mat(new THREE.MeshPhysicalMaterial({
      color: 0xffffff,
      roughness: 0.05,
      metalness: 0,
      transparent: true,
      opacity: 0.22,
      depthWrite: false,
    }))
    const rimGeo = bin.geo(new THREE.TorusGeometry(0.36, 0.045, 8, 18))
    const rimMat = plastic(bin, '#f4f7ff', 0.15, 0.1)
    const liqGeo = bin.geo(new THREE.CylinderGeometry(0.28, 0.3, 1, 16))
    const capGeo = bin.geo(new THREE.CylinderGeometry(0.3, 0.32, 0.16, 12))

    let tubes: number[][] = []
    let meshes: { group: THREE.Group; liquids: THREE.Mesh[]; cap: THREE.Mesh }[] = []
    let sel: number | null = null
    let hist: string[] = []
    let busy = false
    const addBtn = tools.querySelector('[data-a="t"]') as HTMLButtonElement

    const raycaster = new THREE.Raycaster()
    const ndc = new THREE.Vector2()

    function full(t: number[]) {
      return t.length === 4 && t.every((c) => c === t[0])
    }
    function won() {
      return tubes.every((t) => !t.length || full(t))
    }

    function layout() {
      const n = tubes.length
      const cols = n <= 6 ? n : Math.ceil(n / 2)
      const rows = n <= 6 ? 1 : 2
      const gapX = Math.min(1.15, 10 / cols)
      meshes.forEach((m, i) => {
        const col = i % cols
        const row = rows === 1 ? 0 : (i < cols ? 0 : 1)
        const x = (col - (cols - 1) / 2) * gapX
        const y = rows === 1 ? 0 : row === 0 ? 1.35 : -1.15
        m.group.position.set(x, y, 0)
        const up = sel === i
        m.group.position.y += up ? 0.28 : 0
      })
      fit()
    }

    function paint() {
      meshes.forEach((m, i) => {
        const t = tubes[i]
        m.liquids.forEach((liq, k) => {
          const has = k < t.length
          liq.visible = has
          if (!has) return
          const mat = liq.material as THREE.MeshStandardMaterial
          mat.color.set(WC[t[k]])
          mat.emissive.set(WC[t[k]])
          const h = 0.58
          liq.scale.y = h
          liq.position.y = -1.15 + h * 0.5 + k * h
        })
        m.cap.visible = full(t)
      })
      layout()
    }

    function buildTubes() {
      meshes.forEach((m) => scene.remove(m.group))
      meshes = tubes.map((t) => {
        const group = new THREE.Group()
        const glass = new THREE.Mesh(glassGeo, glassMat)
        const rim = new THREE.Mesh(rimGeo, rimMat)
        rim.rotation.x = Math.PI / 2
        rim.position.y = 1.35
        const liquids: THREE.Mesh[] = []
        for (let k = 0; k < 4; k++) {
          const mat = plastic(bin, WC[t[k] ?? 0] ?? '#fff', 0.18, 0.04)
          mat.emissive = new THREE.Color(WC[t[k] ?? 0] ?? '#fff')
          mat.emissiveIntensity = 0.15
          const liq = new THREE.Mesh(liqGeo, mat)
          liq.visible = false
          group.add(liq)
          liquids.push(liq)
          if (k === 0) {
            const bub = new THREE.Mesh(
              bin.geo(new THREE.SphereGeometry(0.05, 6, 6)),
              bin.mat(new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.7 })),
            )
            bub.position.set(0.08, 0.2, 0.08)
            liq.add(bub)
          }
        }
        const cap = new THREE.Mesh(capGeo, plastic(bin, '#e0a86a', 0.5))
        cap.position.y = 1.5
        cap.visible = false
        group.add(glass, rim, cap)
        scene.add(group)
        return { group, liquids, cap }
      })
      paint()
    }

    function gen() {
      const k = Math.min(3 + Math.ceil(lvl / 2), 10)
      const bag = shuffle([...Array(k)].flatMap((_, i) => [i, i, i, i]))
      tubes = []
      for (let i = 0; i < k; i++) tubes.push(bag.slice(i * 4, i * 4 + 4))
      tubes.push([], [])
      if (won()) return gen()
      hist = []
      sel = null
      busy = false
      addBtn.disabled = false
      api.score(lvl)
      buildTubes()
    }

    function pour(a: number, b: number) {
      const A = tubes[a]
      const B = tubes[b]
      if (!A.length || B.length >= 4) return 0
      const c = A[A.length - 1]
      if (B.length && B[B.length - 1] !== c) return 0
      hist.push(JSON.stringify(tubes))
      let n = 0
      while (A.length && A[A.length - 1] === c && B.length < 4) {
        B.push(A.pop()!)
        n++
      }
      return n
    }

    function pick(e: PointerEvent) {
      const rect = canvas.getBoundingClientRect()
      ndc.x = ((e.clientX - rect.left) / rect.width) * 2 - 1
      ndc.y = -((e.clientY - rect.top) / rect.height) * 2 + 1
      raycaster.setFromCamera(ndc, camera)
      const hits = raycaster.intersectObjects(scene.children, true)
      for (const h of hits) {
        const i = meshes.findIndex((m) => m.group === h.object.parent || h.object.parent?.parent === m.group)
        if (i >= 0) return i
      }
      return -1
    }

    canvas.addEventListener('pointerdown', (e) => {
      if (busy) return
      const i = pick(e)
      if (i < 0) return
      if (sel == null) {
        if (tubes[i].length && !full(tubes[i])) sel = i
      } else if (sel === i) sel = null
      else {
        const a = sel
        const n = pour(a, i)
        if (n) {
          sel = null
          busy = true
          sfx.play('pour')
          sfx.buzz(8)
          const src = meshes[a].group
          const dir = Math.sign(meshes[i].group.position.x - src.position.x) || 1
          const start = performance.now()
          const base = src.position.clone()
          const anim = (t: number) => {
            const k01 = Math.min(1, (t - start) / 700)
            const ang = Math.sin(Math.min(1, k01 * 1.3) * Math.PI) * dir * 0.9
            src.rotation.z = ang
            src.position.y = base.y + Math.sin(k01 * Math.PI) * 0.4
            if (k01 < 1) requestAnimationFrame(anim)
            else {
              src.rotation.z = 0
              src.position.copy(base)
              paint()
              if (full(tubes[i])) {
                sfx.play('clear')
                banner('SORTED!', '#7ee35a')
              }
              busy = false
              if (won()) {
                busy = true
                lvl++
                store.set('lvl:water', lvl)
                setTimeout(() => api.level(lvl - 1, 'Every colour sorted.', () => { lvl = store.get('lvl:water', lvl); gen() }), 250)
              }
            }
          }
          requestAnimationFrame(anim)
          return
        }
        sfx.play('bad')
        sel = tubes[i].length && !full(tubes[i]) ? i : null
      }
      paint()
    })

    tools.addEventListener('click', (e) => {
      const a = (e.target as HTMLElement).closest('button')?.getAttribute('data-a')
      if (busy || !a) return
      if (a === 'u' && hist.length) {
        tubes = JSON.parse(hist.pop()!)
        sel = null
        buildTubes()
      }
      if (a === 't' && !addBtn.disabled) {
        tubes.push([])
        addBtn.disabled = true
        buildTubes()
      }
    })

    function fit() {
      resize(renderer, camera, stage)
      const n = Math.max(1, tubes.length)
      const cols = n <= 6 ? n : Math.ceil(n / 2)
      const span = cols * 1.22 + 1
      camera.fov = 40
      const aspect = Math.max(0.35, camera.aspect)
      const dist = (span / 2) / Math.tan((camera.fov * Math.PI) / 360) / aspect
      camera.position.set(0, 0.1, dist)
      camera.lookAt(0, 0.05, 0)
      camera.updateProjectionMatrix()
    }
    const ro = new ResizeObserver(fit)
    ro.observe(stage)
    fit()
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
