import { sfx, stopMusic } from '../audio'
import { look } from '../look'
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
  tag: 'Pairs',
  lv: true,
  accent: '#0f4d3b',
  leftLabel: 'Level',
  rightLabel: 'Max',
  tutorial: 'Tap a free tile to drop it in the tray. Two of the same face clear. Do not fill all four slots.',
  mount(stage, api) {
    let lvl = store.get('lvl:mahjong', 1)
    const theme = look('mahjong')
    const wrap = document.createElement('div')
    wrap.className = 'mj-stage'
    const board = document.createElement('div')
    board.className = 'mj-board'
    const tray = document.createElement('div')
    tray.className = 'mtray'
    const tools = document.createElement('div')
    tools.className = 'tools'
    tools.innerHTML = '<button data-a="u">Undo</button><button data-a="s">Shuffle</button>'
    wrap.append(board, tray, tools)
    stage.append(wrap)

    let pos = TALL
    let face: number[] = []
    let alive: number[] = []
    let held: number[] = []
    let busy = false
    let over = false
    const els: HTMLButtonElement[] = []
    api.score(lvl)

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
    function paint() {
      const maxC = Math.max(...pos.map((p) => p[2]))
      const maxR = Math.max(...pos.map((p) => p[1]))
      pos.forEach(([z, r, c], i) => {
        const el = els[i]
        const onBoard = alive.includes(i)
        const inTray = held.indexOf(i)
        el.classList.toggle('gone', !onBoard && inTray < 0)
        el.classList.toggle('locked', onBoard && !isFree(i, alive))
        el.style.background = theme.mahjong.tile
        el.style.color = theme.mahjong.ink
        el.textContent = glyph(face[i] ?? 0)
        if (onBoard) {
          el.style.left = ((c / (maxC + 0.6)) * 86 + 2) + '%'
          el.style.top = ((r / (maxR + 0.6)) * 86 + 2) + '%'
          el.style.zIndex = String(20 + z * 30 + Math.round(r * 2))
          el.style.transform = `translate(${z * 5}px, ${z * -7}px)`
        }
      })
      tray.innerHTML = ''
      tray.classList.toggle('warn', held.length >= 3)
      held.forEach((id) => {
        const slot = els[id].cloneNode(true) as HTMLButtonElement
        slot.className = 'mt'
        slot.style.position = 'relative'
        slot.style.transform = 'none'
        tray.append(slot)
      })
    }
    function gen() {
      deal()
      alive = pos.map((_, i) => i)
      held = []
      busy = false
      over = false
      api.score(lvl)
      board.innerHTML = ''
      els.length = 0
      pos.forEach((_, i) => {
        const el = document.createElement('button')
        el.className = 'mt'
        el.onclick = () => tap(i)
        board.append(el)
        els.push(el)
      })
      paint()
    }
    function tap(i: number) {
      if (busy || over || !alive.includes(i)) return
      if (!isFree(i, alive)) { sfx.play('bad'); els[i].classList.add('shake'); setTimeout(() => els[i].classList.remove('shake'), 250); return }
      if (held.length >= 4) return
      const same = held.map((x) => face[x]).lastIndexOf(face[i])
      held.splice(same >= 0 ? same + 1 : held.length, 0, i)
      alive = alive.filter((x) => x !== i)
      sfx.play('tap')
      const pair = held.filter((x) => face[x] === face[i])
      paint()
      if (pair.length >= 2) {
        busy = true
        sfx.play('clear')
        setTimeout(() => {
          held = held.filter((x) => !pair.slice(0, 2).includes(x))
          busy = false
          paint()
          if (!alive.length && !held.length) {
            over = true
            lvl++
            store.set('lvl:mahjong', lvl)
            setTimeout(() => api.level(lvl - 1, 'Board cleared!', () => gen(), 3), 220)
          }
        }, 160)
      } else if (held.length >= 4) {
        over = true
        setTimeout(() => api.over(lvl, 'The tray is full.'), 280)
      }
    }
    tools.addEventListener('click', (e) => {
      const a = (e.target as HTMLElement).closest('button')?.getAttribute('data-a')
      if (!a || busy || over) return
      if (a === 'u' && held.length) { alive.push(held.pop()!); paint() }
      if (a === 's') {
        const bag = shuffle(alive.map((i) => face[i]))
        alive.forEach((i, k) => { face[i] = bag[k] })
        paint()
      }
    })
    gen()
    return { stop() { stopMusic() } }
  },
}
