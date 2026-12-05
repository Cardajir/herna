import { mountFarm3D } from '../games3d/farm3d'
import type { GameDef } from './types'

export const farmGame: GameDef = {
  id: 'farm',
  name: 'Farm Rush',
  theme: 'Pick, Carry & Sell',
  tag: 'New',
  lv: true,
  accent: '#e0902c',
  leftLabel: 'Farm',
  rightLabel: 'Cash',
  tutorial: 'Drag anywhere to walk. Stand by the crate pile to stack crates on your back, carry them to the stall, then grab the cash. Stand on a pad to spend it on new fields, helpers and upgrades.',
  mount(stage, api) {
    return mountFarm3D(stage, api)
  },
}
