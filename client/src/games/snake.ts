import { sfx } from '../audio'
import { banner } from '../fx'
import type { GameDef } from './types'

export const snakeGame: GameDef = {
  id: 'snake',
  name: 'Snake',
  theme: 'Orchard',
  tag: 'Arcade',
  accent: '#2f8a3c',
  leftLabel: 'Score',
  rightLabel: 'Best',
  mount(stage, api) {
    const wrap = document.createElement('div')
    wrap.className = 'snake-wrap'
    const canvas = document.createElement('canvas')
    const pad = document.createElement('div')
    pad.className = 'pad'
    pad.innerHTML = ['U', 'L', 'D', 'R'].map((d) => `<button data-d="${d}" style="grid-area:${d === 'U' ? '1/2' : d === 'L' ? '2/1' : d === 'D' ? '2/2' : '2/3'}">${d === 'U' ? '▲' : d === 'D' ? '▼' : d === 'L' ? '◀' : '▶'}</button>`).join('')
    const hint = document.createElement('div')
    hint.className = 'hint'
    hint.textContent = 'Swipe or tap the arrows'
    wrap.append(canvas, hint)
    stage.append(wrap, pad)
    const ctx = canvas.getContext('2d')!
    const N = 15
    let S = 300
    let snake = [{ x: 5, y: 7 }, { x: 4, y: 7 }, { x: 3, y: 7 }]
    let dir = { x: 1, y: 0 }
    const q: { x: number; y: number }[] = []
    let food = { x: 10, y: 7 }
    let gold = false
    let eaten = 0
    let score = 0
    let grow = 0
    let started = false
    let dead = false
    let acc = 0
    let last = 0
    let spd = 150
    let t = 0
    api.score(0)

    function newFood() {
      do {
        food = { x: (Math.random() * N) | 0, y: (Math.random() * N) | 0 }
      } while (snake.some((s) => s.x === food.x && s.y === food.y))
      gold = (eaten + 1) % 5 === 0
    }
    function size() {
      const dpr = Math.min(devicePixelRatio || 1, 2)
      S = Math.floor(Math.min(wrap.clientWidth - 8, wrap.clientHeight - 8, 520))
      canvas.style.width = canvas.style.height = S + 'px'
      canvas.width = canvas.height = S * dpr
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
    }
    function draw() {
      const c = S / N
      for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
        ctx.fillStyle = (x + y) % 2 ? '#b6e86f' : '#8fce55'
        ctx.fillRect(x * c, y * c, c, c)
        if ((x * 4 + y * 7) % 17 === 0) {
          ctx.fillStyle = '#ff7ab8'
          ctx.beginPath()
          ctx.arc(x * c + c * 0.5, y * c + c * 0.4, c * 0.14, 0, 7)
          ctx.fill()
        }
      }
      const fx = (food.x + 0.5) * c
      const fy = (food.y + 0.5) * c
      const g = ctx.createRadialGradient(fx - 4, fy - 4, 2, fx, fy, c * 0.4)
      g.addColorStop(0, gold ? '#fff4b0' : '#ff8a8a')
      g.addColorStop(1, gold ? '#f0a000' : '#d01228')
      ctx.fillStyle = g
      ctx.beginPath()
      ctx.arc(fx, fy, c * 0.34, 0, 7)
      ctx.fill()
      ctx.fillStyle = '#2f8a3c'
      ctx.beginPath()
      ctx.ellipse(fx + c * 0.12, fy - c * 0.28, c * 0.12, c * 0.06, -0.6, 0, 7)
      ctx.fill()
      snake.forEach((s, i) => {
        const x = (s.x + 0.5) * c
        const y = (s.y + 0.5) * c
        const head = i === 0
        ctx.fillStyle = head ? '#ff9a2a' : '#ff7a12'
        ctx.beginPath()
        ctx.arc(x, y, c * (head ? 0.46 : 0.4), 0, 7)
        ctx.fill()
        ctx.fillStyle = 'rgba(255,255,255,.35)'
        ctx.beginPath()
        ctx.arc(x - c * 0.1, y - c * 0.12, c * 0.12, 0, 7)
        ctx.fill()
        if (head) {
          ctx.fillStyle = '#1a1440'
          ctx.beginPath()
          ctx.arc(x + dir.x * c * 0.12 - dir.y * c * 0.16, y + dir.y * c * 0.12 + dir.x * c * 0.16, c * 0.07, 0, 7)
          ctx.arc(x + dir.x * c * 0.12 + dir.y * c * 0.16, y + dir.y * c * 0.12 - dir.x * c * 0.16, c * 0.07, 0, 7)
          ctx.fill()
        }
      })
    }
    function tick() {
      if (q.length) dir = q.shift()!
      const h = { x: snake[0].x + dir.x, y: snake[0].y + dir.y }
      if (h.x < 0 || h.y < 0 || h.x >= N || h.y >= N || snake.slice(0, -1).some((s) => s.x === h.x && s.y === h.y)) {
        dead = true
        sfx.play('lose')
        setTimeout(() => api.over(score, 'The snake crashed.'), 400)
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
        newFood()
        spd = Math.max(70, 150 - score * 2)
      } else if (grow > 0) grow--
      else snake.pop()
    }
    const V: Record<string, { x: number; y: number }> = { U: { x: 0, y: -1 }, D: { x: 0, y: 1 }, L: { x: -1, y: 0 }, R: { x: 1, y: 0 } }
    function turn(d: string) {
      if (dead) return
      const v = V[d]
      if (!v) return
      const l = q.length ? q[q.length - 1] : dir
      if ((v.x === -l.x && v.y === -l.y) || (v.x === l.x && v.y === l.y) || q.length > 2) return
      q.push(v)
      if (!started) { started = true; hint.remove() }
    }
    pad.addEventListener('pointerdown', (e) => {
      const b = (e.target as HTMLElement).closest('button')
      if (b) turn(b.dataset.d || '')
    })
    let sx = 0
    let sy = 0
    canvas.addEventListener('pointerdown', (e) => { sx = e.clientX; sy = e.clientY })
    canvas.addEventListener('pointerup', (e) => {
      const dx = e.clientX - sx
      const dy = e.clientY - sy
      if (Math.max(Math.abs(dx), Math.abs(dy)) < 18) return
      turn(Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 'R' : 'L') : dy > 0 ? 'D' : 'U')
    })
    newFood()
    const ro = new ResizeObserver(size)
    ro.observe(wrap)
    size()
    let raf = 0
    const loop = (ts: number) => {
      const dt = Math.min(50, ts - last || 0)
      last = ts
      t += dt
      if (started && !dead) {
        acc += dt
        while (acc >= spd && !dead) { acc -= spd; tick() }
      }
      draw()
      void t
      raf = requestAnimationFrame(loop)
    }
    raf = requestAnimationFrame(loop)
    return {
      key(k: string) {
        const map: Record<string, string> = { ArrowUp: 'U', ArrowDown: 'D', ArrowLeft: 'L', ArrowRight: 'R', w: 'U', s: 'D', a: 'L', d: 'R' }
        if (map[k]) turn(map[k])
      },
      stop() { cancelAnimationFrame(raf); ro.disconnect() },
    }
  },
}
