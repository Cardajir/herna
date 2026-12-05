import { blocksGame } from './blocks'
import { birdieGame } from './birdie'
import { carsGame } from './cars'
import { crowdGame } from './crowd'
import { mahjongGame } from './mahjong'
import { memoryGame } from './memory'
import { zombieGame } from './zombie'
import { farmGame } from './farm'
import type { GameDef } from './types'
import { waterGame } from './water'

export const GAMES: GameDef[] = [
  blocksGame,
  waterGame,
  carsGame,
  mahjongGame,
  crowdGame,
  zombieGame,
  farmGame,
  birdieGame,
  memoryGame,
]

export type { GameDef, HudApi, RunningGame } from './types'
