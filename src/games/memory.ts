import { sfx } from '../audio'
import { banner } from '../fx'
import type { GameDef } from './types'

const FACES = ['👑', '🗡', '💎', '🧪', '🔑', '🌙', '☀', '❤']

export const memoryGame: GameDef = {
  id: 'memory',
  name: 'Memory',
  theme: 'Relic Pairs',
  tag: 'Puzzle',
  low: true,
  unit: ' moves',
  accent: '#7a2d86',
  leftLabel: 'Moves',
  rightLabel: 'Best',
  mount(stage, api) {
    const grid = document.createElement('div')
    grid.className = 'memo'
    stage.append(grid)
    const deck = [...FACES, ...FACES]
    for (let i = deck.length - 1; i > 0; i--) {
      const j = (Math.random() * (i + 1)) | 0
      ;[deck[i], deck[j]] = [deck[j], deck[i]]
    }
    let first: HTMLButtonElement | null = null
    let lock = false
    let moves = 0
    let done = 0
    let streak = 0
    api.score(0)
    deck.forEach((face, i) => {
      const btn = document.createElement('button')
      btn.className = 'mcard'
      btn.innerHTML = `<span class="back">✦</span><span class="front">${face}</span>`
      btn.style.animationDelay = i * 40 + 'ms'
      btn.addEventListener('click', () => {
        if (lock || btn.classList.contains('open')) return
        btn.classList.add('open')
        sfx.play('tap')
        if (!first) { first = btn; return }
        moves++
        api.score(moves)
        const a = first
        first = null
        if (a.querySelector('.front')!.textContent === btn.querySelector('.front')!.textContent) {
          streak++
          sfx.play(streak >= 2 ? 'combo' : 'clear')
          a.classList.add('matched')
          btn.classList.add('matched')
          done += 2
          if (streak >= 2) banner('COMBO ×' + streak)
          if (done === 16) setTimeout(() => { banner(streak >= 8 ? 'FLAWLESS!' : 'CLEARED!'); api.over(moves, 'You found every pair.') }, 450)
        } else {
          streak = 0
          lock = true
          sfx.play('bad')
          setTimeout(() => { a.classList.remove('open'); btn.classList.remove('open'); lock = false }, 700)
        }
      })
      grid.append(btn)
    })
    return { stop() {} }
  },
}
