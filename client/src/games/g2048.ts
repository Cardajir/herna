import { sfx } from '../audio'
import { banner } from '../fx'
import type { GameDef } from './types'

const COLORS: Record<number, string> = {
  2: '#fff3dc', 4: '#ffe2a8', 8: '#ffa24c', 16: '#ff7b3a', 32: '#ff5a5f', 64: '#e8364f',
  128: '#ffd23f', 256: '#ffb300', 512: '#4fd66e', 1024: '#3aa0ff', 2048: '#a463ff', 4096: '#2b2b55',
}

export const game2048: GameDef = {
  id: '2048',
  name: '2048',
  theme: 'Ember Tiles',
  tag: 'Puzzle',
  accent: '#e45422',
  leftLabel: 'Score',
  rightLabel: 'Best',
  mount(stage, api) {
    const board = document.createElement('div')
    board.className = 'board2048'
    stage.append(board)
    const cells = Array.from({ length: 16 }, (_, i) => {
      const c = document.createElement('div')
      c.className = 'slot2048'
      c.style.left = `${3 + (i % 4) * 24}%`
      c.style.top = `${3 + ((i / 4) | 0) * 24}%`
      board.append(c)
      return c
    })
    let tiles: ({ v: number; el: HTMLDivElement } | null)[] = Array(16).fill(null)
    let score = 0
    let over = false
    api.score(0)

    const pos = (i: number) => cells[i].getBoundingClientRect()
    function place(tile: { v: number; el: HTMLDivElement }, i: number) {
      const r = cells[i].getBoundingClientRect()
      const b = board.getBoundingClientRect()
      tile.el.style.left = r.left - b.left + 'px'
      tile.el.style.top = r.top - b.top + 'px'
      tile.el.style.width = r.width + 'px'
      tile.el.style.height = r.height + 'px'
    }
    function style(tile: { v: number; el: HTMLDivElement }) {
      tile.el.textContent = String(tile.v)
      tile.el.style.background = COLORS[Math.min(tile.v, 4096)] || '#2b2b55'
      tile.el.style.color = tile.v <= 4 ? '#8a4b1c' : '#fff'
    }
    function spawn() {
      const empty = tiles.map((t, i) => (t ? -1 : i)).filter((i) => i >= 0)
      if (!empty.length) return
      const i = empty[(Math.random() * empty.length) | 0]
      const el = document.createElement('div')
      el.className = 'tile2048 pop'
      const tile = { v: Math.random() < 0.9 ? 2 : 4, el }
      board.append(el)
      tiles[i] = tile
      style(tile)
      requestAnimationFrame(() => place(tile, i))
    }
    function can() {
      return tiles.some((t, i) => !t || (i % 4 < 3 && tiles[i + 1]?.v === t.v) || (i < 12 && tiles[i + 4]?.v === t.v))
    }
    function move(d: string) {
      if (over) return
      const lines: number[][] = []
      for (let k = 0; k < 4; k++) {
        let l = [0, 1, 2, 3].map((j) => (d === 'L' || d === 'R' ? k * 4 + j : j * 4 + k))
        if (d === 'R' || d === 'D') l.reverse()
        lines.push(l)
      }
      const prev = new Map<(typeof tiles)[number], number>()
      tiles.forEach((t, i) => { if (t) prev.set(t, i) })
      let moved = false
      let gained = 0
      const dead: HTMLDivElement[] = []
      const grown: { v: number; el: HTMLDivElement }[] = []
      for (const l of lines) {
        const before = l.map((i) => tiles[i])
        const items = before.filter((t): t is { v: number; el: HTMLDivElement } => !!t)
        const out: { v: number; el: HTMLDivElement }[] = []
        for (let k = 0; k < items.length; k++) {
          const a = items[k]
          const b = items[k + 1]
          if (b && a.v === b.v) {
            a.v *= 2
            gained += a.v
            out.push(a)
            dead.push(b.el)
            grown.push(a)
            k++
          } else out.push(a)
        }
        l.forEach((i) => { tiles[i] = null })
        out.forEach((tile, k) => {
          if (prev.get(tile) !== l[k]) moved = true
          tiles[l[k]] = tile
        })
        if (out.length !== items.length) moved = true
      }
      if (!moved) return
      score += gained
      api.score(score)
      if (grown.length) sfx.play(grown.some((t) => t.v >= 128) ? 'combo' : 'pop')
      const top = Math.max(0, ...grown.map((t) => t.v))
      if (top >= 256) banner(top >= 2048 ? '2048!' : top >= 1024 ? 'EPIC!' : 'NICE!')
      grown.forEach(style)
      tiles.forEach((t, i) => t && place(t, i))
      dead.forEach((el) => el.remove())
      setTimeout(() => {
        spawn()
        tiles.forEach((t, i) => t && place(t, i))
        if (!can()) {
          over = true
          setTimeout(() => api.over(score, tiles.some((t) => t && t.v >= 2048) ? 'You made 2048!' : 'No moves left.'), 280)
        }
      }, 90)
    }
    spawn()
    spawn()
    requestAnimationFrame(() => tiles.forEach((t, i) => t && place(t, i)))
    let sx = 0
    let sy = 0
    board.addEventListener('pointerdown', (e) => { sx = e.clientX; sy = e.clientY })
    board.addEventListener('pointerup', (e) => {
      const dx = e.clientX - sx
      const dy = e.clientY - sy
      if (Math.max(Math.abs(dx), Math.abs(dy)) < 24) return
      move(Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 'R' : 'L') : dy > 0 ? 'D' : 'U')
    })
    const ro = new ResizeObserver(() => tiles.forEach((t, i) => t && place(t, i)))
    ro.observe(board)
    return {
      key(k: string) {
        const map: Record<string, string> = { ArrowUp: 'U', ArrowDown: 'D', ArrowLeft: 'L', ArrowRight: 'R', w: 'U', s: 'D', a: 'L', d: 'R' }
        if (map[k]) move(map[k])
      },
      stop() { ro.disconnect() },
    }
  },
}
