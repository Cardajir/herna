import { mountClassic } from '../classic/engine'
import type { GameDef } from './types'

export const carsGame: GameDef = {
  id: 'parking',
  name: "Car Out",
  theme: "Rush Hour",
  tag: "Levels",
  lv: true,
  accent: "#2a3144",
  leftLabel: "Level",
  rightLabel: "Max",
  tutorial: "Tap a car to drive it off the lot in the direction of its arrow. If something is in the way, it crashes.",
  mount(stage, api) {
    return mountClassic('parking', stage, api)
  },
}
