import { mountClassic } from '../classic/engine'
import type { GameDef } from './types'

export const game2048: GameDef = {
  id: '2048',
  name: "2048",
  theme: "Merge Tiles",
  tag: "Classic",
  accent: "#e45422",
  leftLabel: "Score",
  rightLabel: "Best",
  tutorial: "Swipe to slide the tiles. Matching numbers merge into the next one. Reach 2048.",
  mount(stage, api) {
    return mountClassic('2048', stage, api)
  },
}
