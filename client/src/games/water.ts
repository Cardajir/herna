import { mountClassic } from '../classic/engine'
import type { GameDef } from './types'

export const waterGame: GameDef = {
  id: 'water',
  name: "Water Sort",
  theme: "Potion Lab",
  tag: "Levels",
  lv: true,
  accent: "#1a6b5c",
  leftLabel: "Level",
  rightLabel: "Max",
  tutorial: "Tap a tube, then another, to pour the top colour. Sort each colour into its own tube.",
  mount(stage, api) {
    return mountClassic('water', stage, api)
  },
}
