import { mountZombie3D } from '../games3d/zombie3d'
import type { GameDef } from './types'

export const zombieGame: GameDef = {
  id: 'zombie',
  name: 'Zombie Road',
  theme: 'Shoot & Survive',
  tag: 'New',
  lv: true,
  accent: '#5a6270',
  leftLabel: 'Level',
  rightLabel: 'Max',
  tutorial: 'Drag left and right. Your gun fires by itself. Shoot red gates to turn them blue, smash ice blocks for upgrades and stop the boss.',
  mount(stage, api) {
    return mountZombie3D(stage, api)
  },
}
