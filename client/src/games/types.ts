export interface HudApi {
  score(n: number): void
  right(n: number): void
  level(n: number, msg: string, next: () => void, stars?: number): void
  over(n: number, msg: string): void
  restart(): void
}

export interface RunningGame {
  stop(): void
  key?(k: string): void
}

export interface GameDef {
  id: string
  name: string
  theme: string
  tag: string
  accent: string
  feat?: boolean
  lv?: boolean
  low?: boolean
  unit?: string
  leftLabel: string
  rightLabel: string
  tutorial?: string
  mount(stage: HTMLElement, api: HudApi): RunningGame
}
