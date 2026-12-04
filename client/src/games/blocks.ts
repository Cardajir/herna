import { mountClassic } from '../classic/engine'
import type { GameDef } from './types'

export const blocksGame: GameDef = {
  id: 'blocks',
  name: "Block Puzzle",
  theme: "Gem Blast",
  tag: "Hot",
  accent: "#5d7dff",
  leftLabel: "Score",
  rightLabel: "Best",
  tutorial: "Drag a piece onto the board. Fill a full row or column and it clears. Combos are worth more.",
  mount(stage, api) {
    return mountClassic('blocks', stage, api)
  },
}
