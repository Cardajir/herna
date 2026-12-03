import { sfx } from '../audio'
import { store } from '../storage'
import type { GameDef } from './types'

const TALL: [number, number, number][] = (() => {
  const P: [number, number, number][] = []
  for (let r = 0; r < 8; r++) for (let c = 0; c < 7; c++) if (!((r === 0 || r === 7) && (c === 0 || c === 6))) P.push([0, r, c])
  for (let r = 0; r < 5; r++) for (let c = 1; c <= 5; c++) P.push([1, r + 1.5, c])
  for (let r = 3; r <= 4; r++) for (let c = 2; c <= 4; c++) P.push([2, r, c])
  P.push([3, 3.5, 3])
  return P
})()
const WIDE = TALL.map(([z, r, c]) => [z, c, r] as [number, number, number])
const DOT: Record<number, [number, number][]> = {
  1: [[15, 20]], 2: [[15, 11], [15, 29]], 3: [[8, 9], [15, 20], [22, 31]],
  4: [[9, 11], [21, 11], [9, 29], [21, 29]], 5: [[9, 10], [21, 10], [15, 20], [9, 30], [21, 30]],
  6: [[9, 9], [21, 9], [9, 20], [21, 20], [9, 31], [21, 31]],
  7: [[7, 7], [15, 10], [23, 13], [9, 24], [21, 24], [9, 33], [21, 33]],
  8: [[9, 6], [21, 6], [9, 15], [21, 15], [9, 25], [21, 25], [9, 34], [21, 34]],
  9: [[7, 8], [15, 8], [23, 8], [7, 20], [15, 20], [23, 20], [7, 32], [15, 32], [23, 32]],
}
const CJK = '一二三四五六七八九'

function faceSvg(f: number) {
  const s = Math.floor(f / 9)
  const n = (f % 9) + 1
  if (s === 0) {
    const r = n <= 2 ? 6.5 : n <= 6 ? 4.6 : 3.6
    return DOT[n].map(([x, y], i) => {
      const c = n === 1 ? '#e2483d' : ['#2f7bff', '#e2483d', '#1a9a5a'][i % 3]
      return `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}"/><circle cx="${x}" cy="${y}" r="${r * 0.45}" fill="#fff" opacity=".8"/>`
    }).join('')
  }
  if (s === 1) {
    if (n === 1) return '<rect x="12" y="6" width="6" height="28" rx="3" fill="#1a9a5a"/><circle cx="15" cy="12" r="5" fill="#e2483d"/>'
    const h = n <= 4 ? 14 : n <= 6 ? 11 : 8.5
    return DOT[n].map(([x, y]) => `<rect x="${x - 2.2}" y="${y - h / 2}" width="4.4" height="${h}" rx="2" fill="#1a9a5a"/>`).join('')
  }
  if (s === 2) return `<text x="15" y="18" font-size="14" text-anchor="middle" fill="#1a1440" font-weight="900">${CJK[n - 1]}</text><text x="15" y="34" font-size="13" text-anchor="middle" fill="#e2483d" font-weight="900">萬</text>`
  const k = f - 27
  if (k < 4) return `<text x="15" y="27" font-size="18" text-anchor="middle" fill="#1a1440" font-weight="900">${'東南西北'[k]}</text>`
  if (k === 4) return '<text x="15" y="28" font-size="20" text-anchor="middle" fill="#e2483d" font-weight="900">中</text>'
  if (k === 5) return '<text x="15" y="28" font-size="20" text-anchor="middle" fill="#1a9a5a" font-weight="900">發</text>'
  return '<rect x="7" y="8" width="16" height="24" rx="3" fill="none" stroke="#2f7bff" stroke-width="3"/>'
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
  tag: 'Puzzle',
  lv: true,
  accent: '#0f4d3b',
  leftLabel: 'Level',
  rightLabel: 'Max',
  mount(stage, api) {
    let lvl = store.get('lvl:mahjong', 1)
    stage.classList.add('mj-stage')
    const tray = document.createElement('div')
    tray.className = 'mtray'
    const slots = [0, 1, 2, 3].map(() => {
      const s = document.createElement('div')
      s.className = 'ts'
      tray.append(s)
      return s
    })
    const board = document.createElement('div')
    board.className = 'mj'
    const tools = document.createElement('div')
    tools.className = 'tools'
    tools.innerHTML = '<button data-a="u">Undo</button><button data-a="s">Shuffle</button>'
    stage.append(tray, board, tools)

    let pos = TALL
    let face: number[] = []
    let alive: number[] = []
    let els: HTMLButtonElement[] = []
    let held: number[] = []
    let busy = false
    let over = false
    let tw = 36
    let th = 48
    let dep = 4
    const SLOTS = 4

    const ov = (a: number, b: number) => Math.abs(a - b) < 0.99
    const isFree = (i: number, set: number[]) => {
      const [z, r, c] = pos[i]
      for (const j of set) {
        if (j === i) continue
        const [zj, rj, cj] = pos[j]
        if (zj > z && ov(r, rj) && ov(c, cj)) return false
      }
      return true
    }
    function deal() {
      pos = stage.clientWidth > stage.clientHeight * 1.05 ? WIDE : TALL
      for (let t = 0; t < 80; t++) {
        let set = pos.map((_, i) => i)
        const order: [number, number][] = []
        while (set.length) {
          const fr = shuffle(set.filter((i) => isFree(i, set)))
          if (fr.length < 2) break
          order.push([fr[0], fr[1]])
          set = set.filter((i) => i !== fr[0] && i !== fr[1])
        }
        if (!set.length) {
          const kinds = shuffle([...Array(34).keys()]).slice(0, Math.min(34, 12 + lvl * 3))
          const faces: number[] = []
          while (faces.length < order.length) faces.push(...shuffle(kinds.slice()))
          face = []
          order.forEach(([a, b], k) => { face[a] = face[b] = faces[k] })
          return
        }
      }
    }
    const tile = (f: number) => `<svg viewBox="0 0 30 40">${faceSvg(f)}</svg>`
    function layout() {
      const cols = Math.max(...pos.map((p) => p[2])) + 1
      const rows = Math.max(...pos.map((p) => p[1])) + 1
      const W = stage.clientWidth - 12
      const H = stage.clientHeight - 130
      tw = Math.floor(Math.min(W / (cols + 0.35), H / ((rows + 1.2) * 1.32), 86))
      th = Math.round(tw * 1.34)
      dep = Math.max(3, Math.round(tw * 0.11))
      board.style.width = cols * tw + dep * 4 + 'px'
      board.style.height = rows * th + dep * 4 + 'px'
      slots.forEach((s) => {
        s.style.width = Math.round(tw * 1.1) + 'px'
        s.style.height = Math.round(th * 1.1) + 'px'
      })
      els.forEach((e, i) => {
        const [z, r, c] = pos[i]
        e.style.width = tw + 'px'
        e.style.height = th + 'px'
        e.style.left = c * tw - z * dep + dep * 3 + 'px'
        e.style.top = r * th - z * dep + dep * 3 + 'px'
        e.style.zIndex = String(z * 1000 + Math.round(r * 2) * 30 + Math.round(c * 2))
      })
    }
    function drawTray() {
      slots.forEach((s, k) => {
        s.innerHTML = ''
        const i = held[k]
        if (i == null) return
        const e = document.createElement('div')
        e.className = 'mt'
        e.innerHTML = tile(face[i])
        s.append(e)
      })
      tray.classList.toggle('warn', held.length === SLOTS - 1)
    }
    function refresh() {
      alive.forEach((i) => els[i].classList.toggle('locked', !isFree(i, alive)))
    }
    function gen() {
      deal()
      alive = pos.map((_, i) => i)
      held = []
      busy = false
      over = false
      api.score(lvl)
      board.innerHTML = pos.map((_, i) => `<button class="mt" data-i="${i}">${tile(face[i])}</button>`).join('')
      els = [...board.children] as HTMLButtonElement[]
      layout()
      drawTray()
      refresh()
    }
    board.addEventListener('click', (e) => {
      const t = (e.target as HTMLElement).closest('.mt') as HTMLButtonElement | null
      if (!t || busy || over) return
      const i = Number(t.dataset.i)
      if (!alive.includes(i)) return
      if (!isFree(i, alive)) { sfx.play('bad'); t.classList.add('shake'); setTimeout(() => t.classList.remove('shake'), 250); return }
      if (held.length >= SLOTS) return
      busy = true
      const same = held.map((x) => face[x]).lastIndexOf(face[i])
      const k = same >= 0 ? same + 1 : held.length
      held.splice(k, 0, i)
      alive = alive.filter((x) => x !== i)
      t.style.visibility = 'hidden'
      drawTray()
      refresh()
      sfx.play('tap')
      const pair = held.filter((x) => face[x] === face[i])
      if (pair.length >= 2) {
        sfx.play('clear')
        setTimeout(() => {
          held = held.filter((x) => !pair.slice(0, 2).includes(x))
          drawTray()
          refresh()
          busy = false
          if (!alive.length && !held.length) {
            over = true
            lvl++
            store.set('lvl:mahjong', lvl)
            setTimeout(() => api.level(lvl - 1, 'Board cleared!', () => gen(), 3), 300)
          }
        }, 220)
        return
      }
      if (held.length >= SLOTS) {
        over = true
        busy = false
        setTimeout(() => api.over(lvl, 'The tray is full.'), 500)
        return
      }
      busy = false
    })
    tools.addEventListener('click', (e) => {
      const a = (e.target as HTMLElement).closest('button')?.getAttribute('data-a')
      if (busy || over || !a) return
      if (a === 'u' && held.length) {
        const i = held.pop()!
        alive.push(i)
        els[i].style.visibility = ''
        drawTray()
        refresh()
      }
      if (a === 's') {
        const fs = shuffle(alive.map((i) => face[i]))
        alive.forEach((i, k) => { face[i] = fs[k]; els[i].innerHTML = tile(face[i]) })
        refresh()
      }
    })
    const ro = new ResizeObserver(layout)
    ro.observe(stage)
    gen()
    return { stop() { ro.disconnect(); stage.classList.remove('mj-stage') } }
  },
}
