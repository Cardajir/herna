import { mountBlocks3D } from '../games3d/blocks3d'
import type { GameDef } from './types'

export const blocksGame: GameDef = {
  id: 'blocks',
  name: "Block Puzzle",
  theme: "Gem Blast",
  tag: "3D",
  accent: "#5d7dff",
  leftLabel: "Score",
  rightLabel: "Best",
  tutorial: "Drag a piece onto the board. Fill a full row or column and it clears. Combos are worth more.",
  mount(stage, api) {
    return mountBlocks3D(stage, api)
  },
}
