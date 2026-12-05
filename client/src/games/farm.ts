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
  tutorial: 'Drag anywhere to walk. Stack crates on your back at the fields, fill the stall and grab the cash. Spend it on the pads to grow your business: new fields, a second stall, farmhands, a cashier, advertising and premium prices. Buy all 11 upgrades to finish the farm.',
  mount(stage, api) {
    return mountFarm3D(stage, api)
  },
}
