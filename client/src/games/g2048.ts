import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { sfx, startMusic, stopMusic } from '../audio'
import { banner } from '../fx'
import { look } from '../look'
import { Bin, glossyEnv, makeRenderer, plastic, resize } from '../three/kit'
import { createPresenter } from '../three/grade'
import type { GameDef } from './types'

export const game2048: GameDef = {
  id: '2048',
  name: '2048',
  theme: 'Ember Tiles',
  tag: '3D',
  accent: '#e45422',
  leftLabel: 'Score',
  rightLabel: 'Best',
  tutorial: 'Swipe to slide the tiles. Matching numbers merge into the next one. Reach 2048.',
  mount(stage, api) {
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const theme = look('2048')
    const scene = new THREE.Scene()
    scene.background = new THREE.Color(theme.g2048.sky)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xffe0c2, 0x6a3018, 0.8))
    const key = new THREE.DirectionalLight(0xfff6ea, 1.5)
    key.position.set(4, 12, 8)
    scene.add(key)
    const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 40)
    camera.position.set(0, 9.5, 8.2)
    camera.lookAt(0, 0, 0)
    const present = createPresenter(renderer, scene, camera)
    const board = new THREE.Mesh(bin.geo(new RoundedBoxGeometry(6.4, 0.35, 6.4, 3, 0.12)), plastic(bin, theme.g2048.board, 0.55))
    board.position.y = -0.2
    scene.add(board)
    const slot = bin.geo(new RoundedBoxGeometry(1.25, 0.12, 1.25, 2, 0.08))
    const slotMat = plastic(bin, theme.g2048.slot, 0.8)
    for (let r = 0; r < 4; r++) for (let c = 0; c < 4; c++) {
      const m = new THREE.Mesh(slot, slotMat)
      m.position.set((c - 1.5) * 1.5, -0.02, (r - 1.5) * 1.5)
      scene.add(m)
    }
    const tileGeo = bin.geo(new RoundedBoxGeometry(1.2, 0.38, 1.2, 3, 0.12))
    type T = { v: number; r: number; c: number; mesh: THREE.Mesh }
    const tiles: (T | null)[] = Array(16).fill(null)
    let score = 0
    let over = false
    api.score(0)
    startMusic('play')
    const skin = theme.pieces

    function pos(r: number, c: number) {
      return new THREE.Vector3((c - 1.5) * 1.5, 0.28, (r - 1.5) * 1.5)
    }
    function paint(t: T) {
      const mat = t.mesh.material as THREE.MeshStandardMaterial
      const idx = Math.max(0, Math.min(theme.pieces.length - 1, Math.round(Math.log2(t.v)) - 1))
      mat.color.set(theme.pieces[idx])
      mat.emissive.set(theme.pieces[idx])
      mat.emissiveIntensity = t.v >= 128 ? 0.18 : 0.05
      const old = t.mesh.getObjectByName('n')
      if (old) t.mesh.remove(old)
      const cnv = document.createElement('canvas')
      cnv.width = 128
      cnv.height = 128
      const g = cnv.getContext('2d')!
      g.font = '700 64px "Lilita One", system-ui'
      g.textAlign = 'center'
      g.textBaseline = 'middle'
      g.fillStyle = t.v <= 4 ? '#7a4a22' : '#fff'
      g.fillText(String(t.v), 64, 70)
      const tex = new THREE.CanvasTexture(cnv)
      tex.colorSpace = THREE.SRGBColorSpace
      const label = new THREE.Mesh(new THREE.PlaneGeometry(0.9, 0.9), new THREE.MeshBasicMaterial({ map: tex, transparent: true }))
      label.name = 'n'
      label.rotation.x = -Math.PI / 2
      label.position.y = 0.21
      t.mesh.add(label)
    }
    function spawn() {
      const empty = tiles.map((t, i) => (t ? -1 : i)).filter((i) => i >= 0)
      if (!empty.length) return
      const i = empty[(Math.random() * empty.length) | 0]
      const mesh = new THREE.Mesh(tileGeo, plastic(bin, skin[i % skin.length], 0.3))
      mesh.scale.setScalar(0.2)
      const t = { v: Math.random() < 0.9 ? 2 : 4, r: (i / 4) | 0, c: i % 4, mesh }
      tiles[i] = t
      mesh.position.copy(pos(t.r, t.c))
      scene.add(mesh)
      paint(t)
    }
    function can() {
      return tiles.some((t, i) => !t || (i % 4 < 3 && tiles[i + 1]?.v === t.v) || (i < 12 && tiles[i + 4]?.v === t.v))
    }
    function move(d: string) {
      if (over) return
      const lines: number[][] = []
      for (let k = 0; k < 4; k++) {
        let line = [0, 1, 2, 3].map((j) => (d === 'L' || d === 'R' ? k * 4 + j : j * 4 + k))
        if (d === 'R' || d === 'D') line = line.reverse()
        lines.push(line)
      }
      const prev = new Map<T, number>()
      tiles.forEach((t, i) => t && prev.set(t, i))
      let moved = false
      let gained = 0
      const dead: THREE.Mesh[] = []
      for (const line of lines) {
        const items = line.map((i) => tiles[i]).filter((t): t is T => !!t)
        const out: T[] = []
        for (let k = 0; k < items.length; k++) {
          const a = items[k]
          const b = items[k + 1]
          if (b && a.v === b.v) {
            a.v *= 2
            gained += a.v
            out.push(a)
            dead.push(b.mesh)
            k++
          } else out.push(a)
        }
        line.forEach((i) => { tiles[i] = null })
        out.forEach((t, k) => {
          const idx = line[k]
          if (prev.get(t) !== idx) moved = true
          t.r = (idx / 4) | 0
          t.c = idx % 4
          tiles[idx] = t
          paint(t)
        })
        if (out.length !== items.length) moved = true
      }
      if (!moved) return
      score += gained
      api.score(score)
      sfx.play(gained >= 128 ? 'combo' : 'pop')
      if (gained >= 256) banner(gained >= 1024 ? 'EPIC!' : 'NICE!')
      dead.forEach((m) => scene.remove(m))
      setTimeout(() => {
        spawn()
        if (!can()) {
          over = true
          setTimeout(() => api.over(score, tiles.some((t) => t && t.v >= 2048) ? 'You made 2048!' : 'No moves left.'), 280)
        }
      }, 80)
    }
    spawn(); spawn()
    let sx = 0, sy = 0
    canvas.addEventListener('pointerdown', (e) => { sx = e.clientX; sy = e.clientY })
    canvas.addEventListener('pointerup', (e) => {
      const dx = e.clientX - sx, dy = e.clientY - sy
      if (Math.hypot(dx, dy) < 24) return
      move(Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 'R' : 'L') : dy > 0 ? 'D' : 'U')
    })
    let raf = 0
    let last = performance.now()
    const loop = (now: number) => {
      const dt = Math.min(0.05, (now - last) / 1000 || 0)
      last = now
      tiles.forEach((t) => {
        if (!t) return
        const target = pos(t.r, t.c)
        t.mesh.position.lerp(target, 0.35)
        if (t.mesh.scale.x < 1) t.mesh.scale.addScalar(0.12)
      })
      present.render(dt)
      raf = requestAnimationFrame(loop)
    }
    const fit = () => {
      resize(renderer, camera, stage)
      camera.fov = 36
      const aspect = Math.max(0.4, camera.aspect)
      const half = 3.55
      const tan = Math.tan((camera.fov * Math.PI) / 360)
      const dist = (half / (tan * Math.min(aspect, 0.85))) * 1.22
      camera.position.set(0, dist * 0.72, dist * 0.48)
      camera.lookAt(0, -0.15, 0)
      camera.updateProjectionMatrix()
      present.resize(stage.clientWidth, stage.clientHeight)
    }
    const ro = new ResizeObserver(fit)
    ro.observe(stage)
    fit()
    raf = requestAnimationFrame(loop)
    return {
      key(k: string) {
        const map: Record<string, string> = { ArrowUp: 'U', ArrowDown: 'D', ArrowLeft: 'L', ArrowRight: 'R', w: 'U', s: 'D', a: 'L', d: 'R' }
        if (map[k]) move(map[k])
      },
      stop() { cancelAnimationFrame(raf); ro.disconnect(); stopMusic(); present.dispose(); bin.dispose(); renderer.dispose(); renderer.forceContextLoss() },
    }
  },
}
