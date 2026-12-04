import { mountClassic } from '../classic/engine'
import type { GameDef } from './types'

export const birdieGame: GameDef = {
  id: 'birdie',
  name: "Birdie",
  theme: "Sky Hop",
  tag: "Classic",
  accent: "#3a2a86",
  leftLabel: "Score",
  rightLabel: "Best",
  tutorial: "Tap to flap. Slip through the gaps between the pipes.",
  mount(stage, api) {
    return mountClassic('birdie', stage, api)
  },
}
