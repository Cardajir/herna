import { mountClassic } from '../classic/engine'
import type { GameDef } from './types'

export const crowdGame: GameDef = {
  id: 'crowd',
  name: "Crowd Run",
  theme: "Count & Conquer",
  tag: "Hot",
  feat: true,
  lv: true,
  accent: "#6ea8e8",
  leftLabel: "Level",
  rightLabel: "Max",
  tutorial: "Drag left and right. Blue gates grow your crowd, red gates shrink it. Beat the tower at the end.",
  mount(stage, api) {
    return mountClassic('crowd', stage, api)
  },
}
