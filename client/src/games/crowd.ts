import { mountCrowd3D } from '../games3d/crowd3d'
import type { GameDef } from './types'

export const crowdGame: GameDef = {
  id: 'crowd',
  name: "Crowd Run",
  theme: "Count & Conquer",
  tag: "3D",
  feat: true,
  lv: true,
  accent: "#6ea8e8",
  leftLabel: "Level",
  rightLabel: "Max",
  tutorial: "Drag left and right. Blue gates grow your crowd, red gates shrink it. Beat the tower at the end.",
  mount(stage, api) {
    return mountCrowd3D(stage, api)
  },
}
