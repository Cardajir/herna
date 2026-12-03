import * as THREE from 'three'
import { sfx, startMusic, stopMusic } from '../audio'
import { banner } from '../fx'
import { look } from '../look'
import { Bin, glossyEnv, makeRenderer, plastic, resize } from '../three/kit'
import { createPresenter } from '../three/grade'
import type { GameDef } from './types'

const N = 14

export const snakeGame: GameDef = {
  id: 'snake',
  name: 'Snake',
  theme: 'Orchard',
  tag: '3D',
  accent: '#2f8a3c',
  leftLabel: 'Score',
  rightLabel: 'Best',
  tutorial: 'Swipe or use the arrows. Eat apples to grow. Every 5th apple is gold and worth 3.',
  mount(stage, api) {
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const theme = look('snake')
    const scene = new THREE.Scene()
    scene.background = new THREE.Color(theme.snake.wood)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xe8ffc8, 0x3a6a28, 0.85))
    const sun = new THREE.DirectionalLight(0xfff6dd, 1.3)
    sun.position.set(6, 12, 6)
    scene.add(sun)
    const camera = new THREE.PerspectiveCamera(48, 1, 0.1, 80)
    const present = createPresenter(renderer, scene, camera)
    const board = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(N + 0.4, 0.3, N + 0.4)), plastic(bin, theme.snake.wood, 0.7))
    board.position.y = -0.2
    scene.add(board)
    const check = document.createElement('canvas')
    check.width = check.height = 64
    const cg = check.getContext('2d')!
    cg.fillStyle = theme.snake.grassA
    cg.fillRect(0, 0, 64, 64)
    cg.fillStyle = theme.snake.grassB
    cg.fillRect(0, 0, 32, 32)
    cg.fillRect(32, 32, 32, 32)
    const checkTex = bin.map(new THREE.CanvasTexture(check))
    checkTex.colorSpace = THREE.SRGBColorSpace
    checkTex.wrapS = checkTex.wrapT = THREE.RepeatWrapping
    checkTex.repeat.set(N / 2, N / 2)
    const grass = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(N, 0.08, N)), bin.mat(new THREE.MeshStandardMaterial({ map: checkTex, roughness: 0.9 })))
    scene.add(grass)
    const segGeo = bin.geo(new THREE.SphereGeometry(0.38, 12, 10))
    const bodyMat = plastic(bin, theme.snake.body, 0.35)
    const headMat = plastic(bin, theme.snake.head, 0.3)
    const appleMat = plastic(bin, theme.snake.apple, 0.28)
    appleMat.emissive = new THREE.Color(theme.snake.apple)
    appleMat.emissiveIntensity = 0.15
    const goldMat = plastic(bin, '#f0b000', 0.25)
    goldMat.emissive = new THREE.Color('#ffd23f')
    goldMat.emissiveIntensity = 0.3
    const meshes: THREE.Mesh[] = []
    let snake = [{ x: 4, y: 7 }, { x: 3, y: 7 }, { x: 2, y: 7 }]
    let dir = { x: 1, y: 0 }
    const q: { x: number; y: number }[] = []
    let food = { x: 9, y: 7 }
    let gold = false
    let eaten = 0
    let score = 0
    let grow = 0
    let dead = false
    let acc = 0
    let spd = 0.16
    const apple = new THREE.Mesh(bin.geo(new THREE.SphereGeometry(0.32, 12, 10)), appleMat)
    scene.add(apple)
    api.score(0)
    startMusic('play')
    function cell(x: number, y: number) {
      return new THREE.Vector3(x - (N - 1) / 2, 0.4, y - (N - 1) / 2)
    }
    function placeFood() {
      do { food = { x: (Math.random() * N) | 0, y: (Math.random() * N) | 0 } } while (snake.some((s) => s.x === food.x && s.y === food.y))
      gold = (eaten + 1) % 5 === 0
      apple.material = gold ? goldMat : appleMat
      apple.position.copy(cell(food.x, food.y))
    }
    function sync() {
      while (meshes.length < snake.length) {
        const m = new THREE.Mesh(segGeo, meshes.length === 0 ? headMat : bodyMat)
        scene.add(m)
        meshes.push(m)
      }
      meshes.forEach((m, i) => {
        m.visible = i < snake.length
        if (i < snake.length) {
          const target = cell(snake[i].x, snake[i].y)
          m.position.lerp(target, 0.45)
          m.material = i === 0 ? headMat : bodyMat
        }
      })
    }
    function step() {
      if (q.length) dir = q.shift()!
      const h = { x: snake[0].x + dir.x, y: snake[0].y + dir.y }
      if (h.x < 0 || h.y < 0 || h.x >= N || h.y >= N || snake.slice(0, -1).some((s) => s.x === h.x && s.y === h.y)) {
        dead = true
        setTimeout(() => api.over(score, 'The snake crashed.'), 350)
        return
      }
      snake.unshift(h)
      if (h.x === food.x && h.y === food.y) {
        eaten++
        const bonus = gold ? 3 : 1
        score += bonus
        grow += bonus - 1
        api.score(score)
        sfx.play(bonus > 1 ? 'combo' : 'eat')
        if (bonus > 1) banner('GOLD!')
        placeFood()
        spd = Math.max(0.07, 0.16 - score * 0.004)
      } else if (grow > 0) grow--
      else snake.pop()
    }
    function turn(d: string) {
      const V: Record<string, { x: number; y: number }> = { U: { x: 0, y: -1 }, D: { x: 0, y: 1 }, L: { x: -1, y: 0 }, R: { x: 1, y: 0 } }
      const v = V[d]
      if (!v || dead) return
      const l = q.length ? q[q.length - 1] : dir
      if (v.x === -l.x && v.y === -l.y) return
      q.push(v)
    }
    let px = 0, py = 0
    canvas.addEventListener('pointerdown', (e) => { px = e.clientX; py = e.clientY })
    canvas.addEventListener('pointerup', (e) => {
      const dx = e.clientX - px, dy = e.clientY - py
      if (Math.hypot(dx, dy) < 16) return
      turn(Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 'R' : 'L') : dy > 0 ? 'D' : 'U')
    })
    placeFood()
    sync()
    const pad = document.createElement('div')
    pad.className = 'pad'
    pad.innerHTML = '<span></span><button data-d="U">▲</button><span></span><button data-d="L">◀</button><button data-d="D">▼</button><button data-d="R">▶</button>'
    stage.append(pad)
    pad.addEventListener('pointerdown', (e) => {
      const d = (e.target as HTMLElement).closest('button')?.getAttribute('data-d')
      if (d) turn(d)
    })
    const fit = () => {
      resize(renderer, camera, stage)
      camera.fov = 40
      const half = N / 2 + 0.8
      const tan = Math.tan((camera.fov * Math.PI) / 360)
      const aspect = Math.max(0.4, camera.aspect)
      const dist = half / (tan * Math.min(aspect, 0.9))
      camera.position.set(0, dist * 0.9, dist * 0.42)
      camera.lookAt(0, 1.4, 0)
      camera.updateProjectionMatrix()
      present.resize(stage.clientWidth, stage.clientHeight)
    }
    const ro = new ResizeObserver(fit)
    ro.observe(stage)
    fit()
    let raf = 0
    let last = performance.now()
    const loop = (now: number) => {
      const dt = Math.min(0.05, (now - last) / 1000 || 0)
      last = now
      if (!dead) { acc += dt; while (acc >= spd && !dead) { acc -= spd; step() } }
      sync()
      apple.rotation.y += dt
      present.render(dt)
      raf = requestAnimationFrame(loop)
    }
    raf = requestAnimationFrame(loop)
    return {
      key(k: string) {
        const map: Record<string, string> = { ArrowUp: 'U', ArrowDown: 'D', ArrowLeft: 'L', ArrowRight: 'R', w: 'U', s: 'D', a: 'L', d: 'R' }
        if (map[k]) turn(map[k])
      },
      stop() { cancelAnimationFrame(raf); ro.disconnect(); stopMusic(); present.dispose(); bin.dispose(); renderer.dispose(); renderer.forceContextLoss() },
    }
  },
}
