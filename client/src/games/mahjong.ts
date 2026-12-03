import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { sfx, startMusic, stopMusic } from '../audio'
import { store } from '../storage'
import { look } from '../look'
import { Bin, glossyEnv, labelTexture, makeRenderer, plastic, resize } from '../three/kit'
import { createPresenter } from '../three/grade'
import type { GameDef } from './types'

const TALL: [number, number, number][] = (() => {
  const P: [number, number, number][] = []
  for (let r = 0; r < 8; r++) for (let c = 0; c < 7; c++) if (!((r === 0 || r === 7) && (c === 0 || c === 6))) P.push([0, r, c])
  for (let r = 0; r < 5; r++) for (let c = 1; c <= 5; c++) P.push([1, r + 1.5, c])
  for (let r = 3; r <= 4; r++) for (let c = 2; c <= 4; c++) P.push([2, r, c])
  P.push([3, 3.5, 3])
  return P
})()

const GLYPH = '一二三四五六七八九東南西北中發白'
function glyph(f: number) {
  const s = Math.floor(f / 9)
  const n = f % 9
  if (s === 0) return '●'.repeat(Math.min(3, n + 1))
  if (s === 1) return '|' + (n + 1)
  if (s === 2) return GLYPH[n] + '萬'
  return GLYPH[9 + (f - 27)] || '口'
}

function shuffle<T>(a: T[]) {
  for (let i = a.length - 1; i > 0; i--) {
    const j = (Math.random() * (i + 1)) | 0
    ;[a[i], a[j]] = [a[j], a[i]]
  }
  return a
}

export const mahjongGame: GameDef = {
  id: 'mahjong',
  name: 'Mahjong',
  theme: 'Lantern Hall',
  tag: '3D',
  lv: true,
  accent: '#0f4d3b',
  leftLabel: 'Level',
  rightLabel: 'Max',
  tutorial: 'Tap a free tile to drop it in the tray. Two of the same face clear. Do not fill all four slots.',
  mount(stage, api) {
    let lvl = store.get('lvl:mahjong', 1)
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const tools = document.createElement('div')
    tools.className = 'tools'
    tools.innerHTML = '<button data-a="u">Undo</button><button data-a="s">Shuffle</button>'
    stage.append(tools)
    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const theme = look('mahjong')
    const scene = new THREE.Scene()
    scene.background = new THREE.Color(theme.mahjong.sky)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xd8ffe8, 0x1a3020, 0.75))
    const key = new THREE.DirectionalLight(0xfff6e0, 1.35)
    key.position.set(4, 12, 6)
    scene.add(key)
    const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 40)
    camera.position.set(0, 9.5, 8.5)
    camera.lookAt(0, 0.4, 0)
    const present = createPresenter(renderer, scene, camera)
    const felt = new THREE.Mesh(bin.geo(new RoundedBoxGeometry(9, 0.3, 10, 3, 0.1)), plastic(bin, theme.mahjong.felt, 0.7))
    felt.position.y = -0.2
    scene.add(felt)
    const tray = new THREE.Mesh(bin.geo(new RoundedBoxGeometry(5.2, 0.25, 1.3, 3, 0.08)), plastic(bin, theme.mahjong.tray, 0.55))
    tray.position.set(0, 0, 4.3)
    scene.add(tray)

    const texCache = new Map<number, THREE.Texture>()
    const faceTex = (f: number) => {
      let t = texCache.get(f)
      if (!t) {
        t = bin.map(labelTexture(glyph(f), theme.mahjong.tile, theme.mahjong.ink, 256, 320))
        texCache.set(f, t)
      }
      return t
    }
    const tileGeo = bin.geo(new RoundedBoxGeometry(0.72, 0.16, 0.92, 2, 0.05))
    let pos = TALL
    let face: number[] = []
    let alive: number[] = []
    let held: number[] = []
    let meshes: THREE.Mesh[] = []
    let busy = false
    let over = false
    api.score(lvl)
    startMusic('play')

    const overlap = (a: number, b: number) => Math.abs(a - b) < 0.99
    const isFree = (i: number, set: number[]) => {
      const [z, r, c] = pos[i]
      return !set.some((j) => {
        if (j === i) return false
        const [zj, rj, cj] = pos[j]
        return zj > z && overlap(r, rj) && overlap(c, cj)
      })
    }
    function deal() {
      for (let t = 0; t < 60; t++) {
        let set = pos.map((_, i) => i)
        const order: [number, number][] = []
        while (set.length) {
          const free = shuffle(set.filter((i) => isFree(i, set)))
          if (free.length < 2) break
          order.push([free[0], free[1]])
          set = set.filter((i) => i !== free[0] && i !== free[1])
        }
        if (!set.length) {
          const kinds = shuffle([...Array(34).keys()]).slice(0, Math.min(34, 10 + lvl * 2))
          const bag: number[] = []
          while (bag.length < order.length) bag.push(...shuffle(kinds.slice()))
          face = []
          order.forEach(([a, b], k) => { face[a] = face[b] = bag[k] })
          return
        }
      }
    }
    function layout() {
      meshes.forEach((m) => scene.remove(m))
      const cols = Math.max(...pos.map((p) => p[2]))
      const rows = Math.max(...pos.map((p) => p[1]))
      meshes = pos.map(([z, r, c], i) => {
        const mat = plastic(bin, '#ffffff', 0.4)
        mat.map = faceTex(face[i] ?? 0)
        const mesh = new THREE.Mesh(tileGeo, mat)
        mesh.position.set((c - cols / 2) * 0.78, 0.12 + z * 0.2, (r - rows / 2) * 0.98)
        mesh.userData.i = i
        scene.add(mesh)
        return mesh
      })
      refresh()
    }
    function refresh() {
      alive.forEach((i) => {
        const m = meshes[i]
        const mat = m.material as THREE.MeshStandardMaterial
        mat.color.set(isFree(i, alive) ? '#ffffff' : theme.mahjong.locked)
        m.position.y = 0.12 + pos[i][0] * 0.2
        m.visible = true
      })
      held.forEach((id, k) => {
        const m = meshes[id]
        m.visible = true
        m.position.set(-1.6 + k * 1.05, 0.28, 4.3)
        ;(m.material as THREE.MeshStandardMaterial).color.set('#ffffff')
      })
      pos.forEach((_, i) => {
        if (!alive.includes(i) && !held.includes(i)) meshes[i].visible = false
      })
    }
    function gen() {
      deal()
      alive = pos.map((_, i) => i)
      held = []
      busy = false
      over = false
      api.score(lvl)
      layout()
    }
    const ray = new THREE.Raycaster()
    const ndc = new THREE.Vector2()
    canvas.addEventListener('pointerdown', (e) => {
      if (busy || over) return
      const rect = canvas.getBoundingClientRect()
      ndc.x = ((e.clientX - rect.left) / rect.width) * 2 - 1
      ndc.y = -((e.clientY - rect.top) / rect.height) * 2 + 1
      ray.setFromCamera(ndc, camera)
      const hit = ray.intersectObjects(meshes.filter((m) => m.visible))[0]
      if (!hit) return
      const i = hit.object.userData.i as number
      if (!alive.includes(i)) return
      if (!isFree(i, alive)) { sfx.play('bad'); return }
      if (held.length >= 4) return
      const same = held.map((x) => face[x]).lastIndexOf(face[i])
      held.splice(same >= 0 ? same + 1 : held.length, 0, i)
      alive = alive.filter((x) => x !== i)
      sfx.play('tap')
      const pair = held.filter((x) => face[x] === face[i])
      if (pair.length >= 2) {
        busy = true
        sfx.play('clear')
        setTimeout(() => {
          held = held.filter((x) => !pair.slice(0, 2).includes(x))
          refresh()
          busy = false
          if (!alive.length && !held.length) {
            over = true
            lvl++
            store.set('lvl:mahjong', lvl)
            setTimeout(() => api.level(lvl - 1, 'Board cleared!', () => gen(), 3), 280)
          }
        }, 180)
      } else if (held.length >= 4) {
        over = true
        refresh()
        setTimeout(() => api.over(lvl, 'The tray is full.'), 400)
      }
      refresh()
    })
    tools.addEventListener('click', (e) => {
      const a = (e.target as HTMLElement).closest('button')?.getAttribute('data-a')
      if (!a || busy || over) return
      if (a === 'u' && held.length) {
        alive.push(held.pop()!)
        refresh()
      }
      if (a === 's') {
        const bag = shuffle(alive.map((i) => face[i]))
        alive.forEach((i, k) => {
          face[i] = bag[k]
          const mat = meshes[i].material as THREE.MeshStandardMaterial
          mat.map = faceTex(face[i])
          mat.needsUpdate = true
        })
        refresh()
      }
    })
    gen()
    const ro = new ResizeObserver(() => { resize(renderer, camera, stage); present.resize(stage.clientWidth, stage.clientHeight) })
    ro.observe(stage)
    resize(renderer, camera, stage)
    let raf = 0
    let last = performance.now()
    const loop = (now: number) => {
      const dt = Math.min(0.05, (now - last) / 1000 || 0)
      last = now
      present.render(dt)
      raf = requestAnimationFrame(loop)
    }
    raf = requestAnimationFrame(loop)
    return { stop() { cancelAnimationFrame(raf); ro.disconnect(); stopMusic(); present.dispose(); bin.dispose(); renderer.dispose(); renderer.forceContextLoss() } }
  },
}
