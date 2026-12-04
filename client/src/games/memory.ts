import { mountClassic } from '../classic/engine'
import type { GameDef } from './types'

export const memoryGame: GameDef = {
  id: 'memory',
  name: "Memory",
  theme: "Pairs",
  tag: "Pairs",
  low: true,
  unit: " moves",
  accent: "#7a2d86",
  leftLabel: "Moves",
  rightLabel: "Best",
  tutorial: "Flip two cards. Matching pairs stay up. Find every pair in as few moves as you can.",
  mount(stage, api) {
    return mountClassic('memory', stage, api)
  },
}
