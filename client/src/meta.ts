import { store } from './storage'

export type QSetting = 'auto' | 'low' | 'med' | 'high'
export type Tier = 'low' | 'med' | 'high'

export function qualitySetting(): QSetting {
  const v = store.get('quality', 'auto')
  return v === 'low' || v === 'med' || v === 'high' ? v : 'auto'
}

export function setQuality(v: QSetting) {
  store.set('quality', v)
}

export function effectiveQuality(): Tier {
  const s = qualitySetting()
  if (s !== 'auto') return s
  const fps = store.get('fps', 30)
  if (fps < 36) return 'low'
  if (fps > 54) return 'high'
  return 'med'
}

export function noteFps(fps: number) {
  store.set('fps', Math.round(fps))
  const w = window as unknown as { __arcade?: { fps: number; quality: Tier } }
  w.__arcade = { fps: Math.round(fps), quality: effectiveQuality() }
}

export function pixelCap() {
  const q = effectiveQuality()
  return q === 'high' ? 1.5 : q === 'med' ? 1.2 : 1
}

export function crowdCap() {
  const q = effectiveQuality()
  return q === 'high' ? 160 : q === 'med' ? 120 : 72
}

export function starsOf(game: string, level: number) {
  return store.get(`stars:${game}:${level}`, 0)
}

export function saveStars(game: string, level: number, stars: number) {
  const prev = starsOf(game, level)
  if (stars > prev) store.set(`stars:${game}:${level}`, stars)
}

export function skinOf(game: string) {
  return store.get(`skin:${game}`, 0)
}

export function skinUnlocked(game: string, index: number) {
  if (index <= 0) return true
  return store.get(`unlock:${game}:${index}`, false)
}

export function unlockSkin(game: string, index: number, cost: number) {
  const coins = store.get('coins', 0)
  if (coins < cost || skinUnlocked(game, index)) return false
  store.set('coins', coins - cost)
  store.set(`unlock:${game}:${index}`, true)
  store.set(`skin:${game}`, index)
  return true
}

export function equipSkin(game: string, index: number) {
  if (!skinUnlocked(game, index)) return false
  store.set(`skin:${game}`, index)
  return true
}

const DAY = 86400000
export function dailyState() {
  const last = store.get('dailyAt', 0)
  const streak = store.get('dailyStreak', 0)
  const now = Date.now()
  const claimed = now - last < DAY && new Date(last).getDate() === new Date(now).getDate()
  const broken = last > 0 && now - last > DAY * 2
  return { claimed, streak: broken ? 0 : streak, next: (streak % 7) + 1 }
}

export function claimDaily() {
  const s = dailyState()
  if (s.claimed) return 0
  const streak = s.streak + 1
  const table = [0, 25, 40, 50, 70, 90, 120, 200]
  const reward = table[Math.min(7, ((streak - 1) % 7) + 1)]
  store.set('dailyAt', Date.now())
  store.set('dailyStreak', streak)
  store.set('coins', store.get('coins', 0) + reward)
  return reward
}

export function seenTutorial(id: string) {
  return store.get('tut:' + id, false)
}
export function markTutorial(id: string) {
  store.set('tut:' + id, true)
}

export const SKIN_COST = 150

export const PALETTES = [
  ['#ff3b5c', '#2f7bff', '#ffc21a', '#1fd08f', '#ff7a1a', '#a259ff', '#ff5fc8', '#19c6e6'],
  ['#f97316', '#22d3ee', '#facc15', '#84cc16', '#fb7185', '#818cf8', '#e879f9', '#34d399'],
  ['#e7c27a', '#8fb4ff', '#fff1c2', '#d7b48a', '#c47a4a', '#6ea8e8', '#f2d2a2', '#9ad0c2'],
]
