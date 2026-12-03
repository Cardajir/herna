import { sfx, stopMusic } from '../audio'
import { banner } from '../fx'
import { look } from '../look'
import type { GameDef } from './types'

const ICONS = ['♔', '⚔', '◆', '⚗', '🔑', '☾', '☀', '♥']

export const memoryGame: GameDef = {
  id: 'memory',
  name: 'Memory',
  theme: 'Relic Pairs',
  tag: 'Pairs',
  low: true,
  unit: ' moves',
  accent: '#7a2d86',
  leftLabel: 'Moves',
  rightLabel: 'Best',
  tutorial: 'Flip two cards. Matching relics stay up. Find every pair in as few moves as you can.',
  mount(stage, api) {
    const theme = look('memory')
    const board = document.createElement('div')
    board.className = 'memo'
    stage.append(board)
    const deck = [...ICONS, ...ICONS]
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
    deck.forEach((icon, i) => {
      const card = document.createElement('button')
      card.className = 'mcard'
      card.style.animationDelay = i * 25 + 'ms'
      card.style.background = `linear-gradient(${theme.memory.back}, ${theme.memory.table})`
      card.style.borderColor = theme.memory.edge
      card.innerHTML = `<span class="back" style="color:${theme.memory.star}">✦</span><span class="front">${icon}</span>`
      card.onclick = () => {
        if (lock || card.classList.contains('open') || card.classList.contains('matched')) return
        card.classList.add('open')
        sfx.play('tap')
        if (!first) { first = card; return }
        moves++
        api.score(moves)
        const a = first
        first = null
        if (a.querySelector('.front')!.textContent === icon) {
          streak++
          a.classList.add('matched')
          card.classList.add('matched')
          sfx.play(streak > 1 ? 'combo' : 'clear')
          done += 2
          if (streak > 1) banner('COMBO ×' + streak)
          if (done === 16) setTimeout(() => api.over(moves, 'You found every pair.'), 350)
        } else {
          streak = 0
          lock = true
          sfx.play('bad')
          setTimeout(() => { a.classList.remove('open'); card.classList.remove('open'); lock = false }, 650)
        }
      }
      board.append(card)
    })
    return { stop() { stopMusic() } }
  },
}
