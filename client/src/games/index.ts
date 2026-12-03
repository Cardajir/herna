import { blocksGame } from './blocks'
import { birdieGame } from './birdie'
import { carsGame } from './cars'
import { crowdGame } from './crowd'
import { game2048 } from './g2048'
import { mahjongGame } from './mahjong'
import { memoryGame } from './memory'
import { snakeGame } from './snake'
import type { GameDef } from './types'
import { waterGame } from './water'

export const GAMES: GameDef[] = [
  blocksGame,
  waterGame,
  carsGame,
  mahjongGame,
  crowdGame,
  game2048,
  snakeGame,
  birdieGame,
  memoryGame,
]

export type { GameDef, HudApi, RunningGame } from './types'
