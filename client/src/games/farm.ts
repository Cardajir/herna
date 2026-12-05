import { mountFarm3D } from '../games3d/farm3d'
import type { GameDef } from './types'

export const farmGame: GameDef = {
  id: 'farm',
  name: 'Farm Rush',
  theme: 'Build Your Business',
  tag: 'New',
  lv: true,
  accent: '#e0902c',
  leftLabel: 'Farm',
  rightLabel: 'Cash',
  tutorial: 'Drag anywhere to walk. Stack goods on your back at the fields or machines, fill the counter and grab the cash. Spend it on the pads to grow production and your shop. Buy every upgrade before the clock runs out. Each level is a new business: farm, deli, burger diner.',
  mount(stage, api) {
    return mountFarm3D(stage, api)
  },
}
