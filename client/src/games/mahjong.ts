import { mountClassic } from '../classic/engine'
import type { GameDef } from './types'

export const mahjongGame: GameDef = {
  id: 'mahjong',
  name: "Mahjong",
  theme: "Tile Match",
  tag: "New",
  lv: true,
  accent: "#0f4d3b",
  leftLabel: "Level",
  rightLabel: "Max",
  tutorial: "Tap a free tile to drop it in the tray. Two of the same face clear. Do not fill all four slots.",
  mount(stage, api) {
    return mountClassic('mahjong', stage, api)
  },
}
