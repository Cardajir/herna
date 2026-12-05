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
  tutorial: 'Serve the target number of customers before the clock runs out. Drag anywhere to walk, stack goods on your back at the fields or machines, fill the counter and grab the cash. Spend it on pads: upgrades unlock in a tree, and you can hire helpers any time. Each level is a new business: farm, deli, burger diner.',
  mount(stage, api) {
    return mountFarm3D(stage, api)
  },
}
