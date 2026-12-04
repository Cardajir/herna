import { mountClassic } from '../classic/engine'
import type { GameDef } from './types'

export const snakeGame: GameDef = {
  id: 'snake',
  name: "Snake",
  theme: "Orchard",
  tag: "Classic",
  accent: "#2f8a3c",
  leftLabel: "Score",
  rightLabel: "Best",
  tutorial: "Swipe or use the arrows. Eat apples to grow and do not bite yourself.",
  mount(stage, api) {
    return mountClassic('snake', stage, api)
  },
}
