import { sfx } from '../audio'
import type { GameDef } from './types'

export const birdieGame: GameDef = {
  id: 'birdie',
  name: 'Birdie',
  theme: 'Sunset Glide',
  tag: 'Arcade',
  accent: '#3a2a86',
  leftLabel: 'Score',
  rightLabel: 'Best',
  mount(stage, api) {
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const ctx = canvas.getContext('2d')!
    let W = 1
    let H = 1
    let state: 'ready' | 'play' | 'dead' = 'ready'
    let bird = { y: 200, v: 0 }
    let pipes: { x: number; top: number; ok: boolean }[] = []
    let score = 0
    let t = 0
    let spawn = 0
    let last = 0
    api.score(0)

    function size() {
      const dpr = Math.min(devicePixelRatio || 1, 2)
      W = stage.clientWidth
      H = stage.clientHeight
      canvas.width = W * dpr
      canvas.height = H * dpr
      canvas.style.width = W + 'px'
      canvas.style.height = H + 'px'
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
      if (state === 'ready') bird.y = H * 0.42
    }
    const R = () => Math.max(16, H * 0.032)
    const ground = () => H * 0.12
    const gap = () => Math.max(R() * 6.5, H * 0.26)
    const pw = () => Math.min(W * 0.18, 78)
    const speed = () => Math.min(H * 0.32, W * 0.48)

    function flap() {
      if (state === 'dead') return
      if (state === 'ready') state = 'play'
      bird.v = -H * 0.72
      sfx.play('flap')
    }
    function die() {
      if (state === 'dead') return
      state = 'dead'
      sfx.play('lose')
      setTimeout(() => api.over(score, 'The bird hit a pipe.'), 500)
    }
    function step(dt: number) {
      t += dt
      if (state === 'ready') { bird.y = H * 0.42 + Math.sin(t * 3) * 8; return }
      bird.v += H * 2.2 * dt
      bird.y += bird.v * dt
      if (state !== 'play') return
      spawn -= dt
      if (spawn <= 0) {
        spawn = 1.45
        const m = H * 0.12
        const top = m + Math.random() * (H - ground() - gap() - 2 * m)
        pipes.push({ x: W + 20, top, ok: false })
      }
      const r = R() * 0.85
      const bx = W * 0.3
      for (const p of pipes) {
        p.x -= speed() * dt
        if (!p.ok && p.x + pw() < bx - r) {
          p.ok = true
          score++
          api.score(score)
          sfx.play('pop')
        }
        if (bx + r > p.x && bx - r < p.x + pw() && (bird.y - r < p.top || bird.y + r > p.top + gap())) die()
      }
      pipes = pipes.filter((p) => p.x > -pw() - 10)
      if (bird.y + r > H - ground() || bird.y < -40) die()
    }
    function draw() {
      const sky = ctx.createLinearGradient(0, 0, 0, H)
      sky.addColorStop(0, '#3a2a86')
      sky.addColorStop(0.45, '#ff7458')
      sky.addColorStop(0.75, '#ffd08a')
      sky.addColorStop(1, '#ffe7b8')
      ctx.fillStyle = sky
      ctx.fillRect(0, 0, W, H)
      ctx.fillStyle = '#fff6d4'
      ctx.beginPath()
      ctx.arc(W * 0.78, H * 0.18, Math.min(W, H) * 0.07, 0, 7)
      ctx.fill()
      ctx.fillStyle = 'rgba(255,255,255,.85)'
      for (const [px, py, sc] of [[0.15, 0.2, 1], [0.55, 0.12, 0.8], [0.32, 0.32, 0.7]] as const) {
        const x = ((px * W - t * 18 * sc) % (W + 80) + W + 80) % (W + 80) - 40
        const y = py * H
        ctx.beginPath()
        ctx.arc(x, y, 22 * sc, 0, 7)
        ctx.arc(x + 24 * sc, y - 8, 26 * sc, 0, 7)
        ctx.fill()
      }
      const gy = H - ground()
      ctx.fillStyle = '#7d6a9a'
      ctx.beginPath()
      ctx.moveTo(0, gy)
      for (let x = 0; x <= W + 40; x += 40) ctx.lineTo(x, gy - 70 - Math.sin(x * 0.02 + t) * 16)
      ctx.lineTo(W, gy)
      ctx.fill()
      ctx.fillStyle = '#8fd8a0'
      ctx.beginPath()
      ctx.moveTo(0, gy)
      for (let x = 0; x <= W + 40; x += 30) ctx.lineTo(x, gy - 28 - Math.sin(x * 0.04 + t * 2) * 8)
      ctx.lineTo(W, gy)
      ctx.fill()
      for (const p of pipes) {
        const grd = ctx.createLinearGradient(p.x, 0, p.x + pw(), 0)
        grd.addColorStop(0, '#1f8a3a')
        grd.addColorStop(0.35, '#8cf2a0')
        grd.addColorStop(1, '#146b2c')
        ctx.fillStyle = grd
        ctx.fillRect(p.x, -4, pw(), p.top)
        ctx.fillRect(p.x, p.top + gap(), pw(), gy - p.top - gap())
        ctx.fillStyle = '#3dce6a'
        ctx.fillRect(p.x - 6, p.top - 22, pw() + 12, 22)
        ctx.fillRect(p.x - 6, p.top + gap(), pw() + 12, 22)
      }
      ctx.fillStyle = '#e7b15a'
      ctx.fillRect(0, gy, W, ground() + 4)
      ctx.fillStyle = '#6aaa3a'
      ctx.fillRect(0, gy, W, 10)
      const r = R()
      const bx = W * 0.3
      ctx.save()
      ctx.translate(bx, bird.y)
      const rot = state === 'dead' ? 1.2 : Math.max(-0.5, Math.min(1.1, bird.v / (H * 1.2)))
      ctx.rotate(rot)
      ctx.fillStyle = '#ff8a1a'
      ctx.beginPath()
      ctx.moveTo(-r * 0.2, 0)
      ctx.lineTo(-r * 1.35, -r * 0.15)
      ctx.lineTo(-r * 1.1, r * 0.45)
      ctx.closePath()
      ctx.fill()
      const body = ctx.createRadialGradient(-r * 0.2, -r * 0.2, 2, 0, 0, r)
      body.addColorStop(0, '#fff27a')
      body.addColorStop(1, '#ff9a00')
      ctx.fillStyle = body
      ctx.beginPath()
      ctx.arc(0, 0, r, 0, 7)
      ctx.fill()
      ctx.strokeStyle = '#1a1440'
      ctx.lineWidth = 3
      ctx.stroke()
      ctx.fillStyle = '#fff6d8'
      ctx.beginPath()
      ctx.ellipse(r * 0.05, r * 0.28, r * 0.48, r * 0.34, 0, 0, 7)
      ctx.fill()
      const wing = Math.sin(t * (state === 'play' ? 22 : 6)) * r * 0.35
      ctx.fillStyle = '#ffe14a'
      ctx.beginPath()
      ctx.ellipse(-r * 0.15, wing, r * 0.45, r * 0.22, -0.4, 0, 7)
      ctx.fill()
      ctx.stroke()
      ctx.fillStyle = '#fff'
      ctx.beginPath()
      ctx.arc(r * 0.38, -r * 0.18, r * 0.28, 0, 7)
      ctx.fill()
      ctx.stroke()
      ctx.fillStyle = '#1a1440'
      ctx.beginPath()
      ctx.arc(r * 0.46, -r * 0.18, r * 0.1, 0, 7)
      ctx.fill()
      ctx.fillStyle = '#ff5a3c'
      ctx.beginPath()
      ctx.moveTo(r * 0.55, 0)
      ctx.lineTo(r * 1.25, r * 0.12)
      ctx.lineTo(r * 0.55, r * 0.32)
      ctx.closePath()
      ctx.fill()
      ctx.restore()
      ctx.fillStyle = '#ffd36b'
      ctx.font = '700 42px "Lilita One", system-ui'
      ctx.textAlign = 'center'
      ctx.lineWidth = 8
      ctx.strokeStyle = '#1a1440'
      if (state === 'ready') {
        ctx.strokeText('Tap to fly', W / 2, H * 0.24)
        ctx.fillStyle = '#ffd23f'
        ctx.fillText('Tap to fly', W / 2, H * 0.24)
      } else {
        ctx.strokeText(String(score), W / 2, H * 0.16)
        ctx.fillStyle = '#fff'
        ctx.fillText(String(score), W / 2, H * 0.16)
      }
    }
    let raf = 0
    const loop = (ts: number) => {
      const dt = Math.min(0.033, (ts - last) / 1000 || 0)
      last = ts
      step(dt)
      draw()
      raf = requestAnimationFrame(loop)
    }
    canvas.addEventListener('pointerdown', (e) => { e.preventDefault(); flap() })
    const ro = new ResizeObserver(size)
    ro.observe(stage)
    size()
    raf = requestAnimationFrame(loop)
    return {
      key(k: string) { if (k === ' ' || k === 'ArrowUp' || k === 'w') flap() },
      stop() { cancelAnimationFrame(raf); ro.disconnect() },
    }
  },
}
