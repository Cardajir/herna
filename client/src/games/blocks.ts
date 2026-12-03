import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { sfx } from '../audio'
import { banner } from '../fx'
import { look } from '../look'
import { Bin, glossyEnv, makeRenderer, plastic, resize } from '../three/kit'
import type { GameDef } from './types'

const SH: number[][][] = [
  [[0, 0]], [[0, 0], [0, 1]], [[0, 0], [1, 0]], [[0, 0], [0, 1], [0, 2]], [[0, 0], [1, 0], [2, 0]],
  [[0, 0], [0, 1], [0, 2], [0, 3]], [[0, 0], [1, 0], [2, 0], [3, 0]],
  [[0, 0], [0, 1], [0, 2], [0, 3], [0, 4]], [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0]],
  [[0, 0], [0, 1], [1, 0], [1, 1]],
  [[0, 0], [0, 1], [0, 2], [1, 0], [1, 1], [1, 2], [2, 0], [2, 1], [2, 2]],
  [[0, 0], [1, 0], [1, 1]], [[0, 1], [1, 0], [1, 1]], [[0, 0], [0, 1], [1, 0]], [[0, 0], [0, 1], [1, 1]],
  [[0, 0], [1, 0], [2, 0], [2, 1]], [[0, 1], [1, 1], [2, 1], [2, 0]],
  [[0, 0], [0, 1], [0, 2], [1, 0]], [[0, 0], [0, 1], [0, 2], [1, 2]], [[0, 0], [0, 1], [0, 2], [1, 1]],
  [[0, 1], [1, 0], [1, 1], [1, 2]], [[0, 1], [0, 2], [1, 0], [1, 1]], [[0, 0], [0, 1], [1, 1], [1, 2]],
  [[0, 0], [1, 0], [2, 0], [2, 1], [2, 2]], [[0, 2], [1, 2], [2, 2], [2, 1], [2, 0]],
]
const GAP = 1.05

type Piece = { cells: number[][]; color: string; group: THREE.Group }

function cellPos(r: number, c: number) {
  return new THREE.Vector3((c - 3.5) * GAP, (3.5 - r) * GAP + 1.1, 0)
}

export const blocksGame: GameDef = {
  id: 'blocks',
  name: 'Block Puzzle',
  theme: 'Gem Blast',
  tag: '3D',
  accent: '#5d7dff',
  leftLabel: 'Score',
  rightLabel: 'Best',
  tutorial: 'Drag a piece onto the board. Fill a full row or column and it clears. Combos are worth more.',
  mount(stage, api) {
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const theme = look('blocks')
    const COLORS = theme.pieces
    const scene = new THREE.Scene()
    scene.background = new THREE.Color(theme.blocks.sky)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xd0dcff, 0x1a1440, 0.7))
    const key = new THREE.DirectionalLight(0xffffff, 1.7)
    key.position.set(4, 10, 12)
    scene.add(key)
    scene.add(new THREE.AmbientLight(0xffffff, 0.35))
    const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 80)

    const board = new THREE.Mesh(
      bin.geo(new RoundedBoxGeometry(9.3, 9.3, 0.45, 4, 0.18)),
      plastic(bin, theme.blocks.board, 0.55, 0.08),
    )
    board.position.set(0, 1.1, -0.35)
    scene.add(board)
    const socketGeo = bin.geo(new RoundedBoxGeometry(0.9, 0.9, 0.16, 2, 0.1))
    const socketMat = plastic(bin, theme.blocks.socket, 0.85)
    for (let r = 0; r < 8; r++) for (let c = 0; c < 8; c++) {
      const s = new THREE.Mesh(socketGeo, socketMat)
      const p = cellPos(r, c)
      s.position.set(p.x, p.y, -0.02)
      scene.add(s)
    }
    const rim = new THREE.Mesh(
      bin.geo(new RoundedBoxGeometry(9.7, 9.7, 0.3, 4, 0.12)),
      plastic(bin, theme.blocks.rim, 0.3, 0.2),
    )
    rim.position.set(0, 1.1, -0.55)
    scene.add(rim)

    const cubeGeo = bin.geo(new RoundedBoxGeometry(0.92, 0.92, 0.92, 3, 0.14))
    const grid: (THREE.Mesh | null)[] = Array(64).fill(null)
    const colors: (string | null)[] = Array(64).fill(null)
    let hand: (Piece | null)[] = []
    let score = 0
    let streak = 0
    let over = false
    let drag: { piece: Piece; index: number; offset: THREE.Vector3 } | null = null
    api.score(0)

    const raycaster = new THREE.Raycaster()
    const plane = new THREE.Plane(new THREE.Vector3(0, 0, 1), 0)
    const hit = new THREE.Vector3()
    const ndc = new THREE.Vector2()

    function fitCam() {
      const aspect = Math.max(0.45, stage.clientWidth / Math.max(1, stage.clientHeight))
      const dist = 18
      const needW = 10.2
      const needH = aspect > 1 ? 11 : 15.2
      const fovH = (2 * Math.atan(needH / 2 / dist) * 180) / Math.PI
      const fovW = (2 * Math.atan(needW / 2 / aspect / dist) * 180) / Math.PI
      camera.fov = Math.max(fovH, fovW)
      camera.aspect = aspect
      camera.position.set(0, 0.2, dist)
      camera.lookAt(0, -0.2, 0)
      camera.updateProjectionMatrix()
      renderer.setSize(stage.clientWidth, stage.clientHeight, false)
    }

    function makePiece(cells: number[][], color: string) {
      const group = new THREE.Group()
      const mat = plastic(bin, color, 0.28, 0.08)
      mat.emissive = new THREE.Color(color)
      mat.emissiveIntensity = 0.08
      for (const [r, c] of cells) {
        const m = new THREE.Mesh(cubeGeo, mat)
        m.position.set(c * GAP, -r * GAP, 0)
        m.castShadow = false
        group.add(m)
      }
      scene.add(group)
      return { cells, color, group } satisfies Piece
    }

    function placeHand() {
      hand.forEach((p, i) => {
        if (!p) return
        const x = (i - 1) * 3.3
        p.group.position.set(x, -6.3, 0.4)
        p.group.scale.setScalar(0.72)
      })
    }

    function deal() {
      hand = [0, 1, 2].map(() => makePiece(SH[(Math.random() * SH.length) | 0], COLORS[(Math.random() * COLORS.length) | 0]))
      placeHand()
    }

    function fits(p: Piece, r: number, c: number, ignore: Set<number> | null = null) {
      return p.cells.every(([dr, dc]) => {
        const rr = r + dr
        const cc = c + dc
        if (rr < 0 || cc < 0 || rr > 7 || cc > 7) return false
        const k = rr * 8 + cc
        return !grid[k] || ignore?.has(k)
      })
    }
    function anyFit(p: Piece) {
      for (let r = 0; r < 8; r++) for (let c = 0; c < 8; c++) if (fits(p, r, c)) return true
      return false
    }

    function linesOf(extra: { k: number; color: string }[] = []) {
      const occ = colors.map((c, i) => (c ? c : null))
      for (const e of extra) occ[e.k] = e.color
      const clear = new Set<number>()
      let n = 0
      for (let i = 0; i < 8; i++) {
        if ([0, 1, 2, 3, 4, 5, 6, 7].every((j) => occ[i * 8 + j])) {
          n++
          for (let j = 0; j < 8; j++) clear.add(i * 8 + j)
        }
        if ([0, 1, 2, 3, 4, 5, 6, 7].every((j) => occ[j * 8 + i])) {
          n++
          for (let j = 0; j < 8; j++) clear.add(j * 8 + i)
        }
      }
      return { n, clear }
    }

    function checkLose() {
      const left = hand.filter((p): p is Piece => !!p)
      if (left.length && !left.some(anyFit)) {
        over = true
        setTimeout(() => api.over(score, 'No more room for any piece.'), 400)
      }
    }

    function commit(index: number, r: number, c: number) {
      const p = hand[index]
      if (!p) return
      const placed: number[] = []
      p.cells.forEach(([dr, dc]) => {
        const rr = r + dr
        const cc = c + dc
        const k = rr * 8 + cc
        const mesh = p.group.children[0] as THREE.Mesh
        const block = new THREE.Mesh(cubeGeo, mesh.material as THREE.Material)
        const pos = cellPos(rr, cc)
        block.position.copy(pos)
        block.position.z = 0.15
        scene.add(block)
        grid[k] = block
        colors[k] = p.color
        placed.push(k)
      })
      scene.remove(p.group)
      hand[index] = null
      const { n, clear } = linesOf()
      streak = n ? streak + 1 : 0
      const pts = p.cells.length + n * n * 10 * Math.max(1, streak)
      score += pts
      api.score(score)
      sfx.play(n >= 2 ? 'combo' : n ? 'clear' : 'place')
      sfx.buzz(n ? 14 : 8)
      if (n >= 2) banner(n >= 4 ? 'UNSTOPPABLE!' : n === 3 ? 'AMAZING!' : 'GREAT!', COLORS[n % COLORS.length])
      if (n) {
        clear.forEach((k) => {
          const m = grid[k]
          if (!m) return
          const start = performance.now()
          const from = m.scale.x
          const tick = (t: number) => {
            const k01 = Math.min(1, (t - start) / 280)
            m.scale.setScalar(from * (1 - k01))
            m.position.z = 0.15 + Math.sin(k01 * Math.PI) * 0.4
            if (k01 < 1) requestAnimationFrame(tick)
            else {
              scene.remove(m)
              grid[k] = null
              colors[k] = null
            }
          }
          requestAnimationFrame(tick)
        })
        setTimeout(() => {
          if (!hand.some(Boolean)) deal()
          else placeHand()
          checkLose()
        }, 300)
      } else {
        if (!hand.some(Boolean)) deal()
        else placeHand()
        checkLose()
      }
    }

    function pointerHit(e: PointerEvent) {
      const rect = canvas.getBoundingClientRect()
      ndc.x = ((e.clientX - rect.left) / rect.width) * 2 - 1
      ndc.y = -((e.clientY - rect.top) / rect.height) * 2 + 1
      raycaster.setFromCamera(ndc, camera)
      return raycaster.ray.intersectPlane(plane, hit) ? hit.clone() : null
    }

    function onDown(e: PointerEvent) {
      if (over || drag) return
      const rect = canvas.getBoundingClientRect()
      ndc.x = ((e.clientX - rect.left) / rect.width) * 2 - 1
      ndc.y = -((e.clientY - rect.top) / rect.height) * 2 + 1
      raycaster.setFromCamera(ndc, camera)
      const meshes = hand.flatMap((p) => (p ? [...p.group.children] : []))
      const hits = raycaster.intersectObjects(meshes, false)
      if (!hits.length) return
      const idx = hand.findIndex((p) => p && p.group.children.includes(hits[0].object as THREE.Mesh))
      if (idx < 0 || !hand[idx]) return
      const piece = hand[idx]!
      const p = pointerHit(e) ?? piece.group.position.clone()
      piece.group.scale.setScalar(1)
      drag = { piece, index: idx, offset: piece.group.position.clone().sub(p) }
      canvas.setPointerCapture?.(e.pointerId)
    }
    function onMove(e: PointerEvent) {
      if (!drag) return
      const p = pointerHit(e)
      if (!p) return
      drag.piece.group.position.copy(p.add(drag.offset))
      drag.piece.group.position.z = 0.6
    }
    function onUp() {
      if (!drag) return
      const { piece, index } = drag
      drag = null
      const anchor = piece.group.position
      const c = Math.round(anchor.x / GAP + 3.5)
      const r = Math.round(3.5 - (anchor.y - 1.1) / GAP)
      if (fits(piece, r, c)) commit(index, r, c)
      else {
        sfx.play('bad')
        placeHand()
      }
    }

    canvas.addEventListener('pointerdown', onDown)
    canvas.addEventListener('pointermove', onMove)
    canvas.addEventListener('pointerup', onUp)
    canvas.addEventListener('pointercancel', onUp)
    deal()
    const ro = new ResizeObserver(fitCam)
    ro.observe(stage)
    fitCam()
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
