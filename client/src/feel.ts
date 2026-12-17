// Shared game feel ("juice") for every game, following the game-feel skill:
// one feel(tier) call per event so the whole hub stays proportional, decaying trauma shake
// (summed sines, never per-frame random), short hit-stop with a single owner, haptics,
// and player settings for shake strength, flashing and camera motion.
import { store } from './storage'

export type Tier = 'small' | 'medium' | 'large'

const OS_RM = typeof matchMedia !== 'undefined' && matchMedia('(prefers-reduced-motion: reduce)').matches
export const settings = {
  get motion(): boolean { return store.get('opt:motion', !OS_RM) },
  set motion(v: boolean) { store.set('opt:motion', v) },
  get haptics(): boolean { return store.get('opt:haptics', true) },
  set haptics(v: boolean) { store.set('opt:haptics', v) },
}

const TIERS = {
  small: { trauma: 0.15, stop: 0, buzz: 8 },
  medium: { trauma: 0.4, stop: 0.05, buzz: 18 },
  large: { trauma: 0.85, stop: 0.12, buzz: [30, 40, 50] as number | number[] },
}

/* ---- haptics: Vibration API on Android, the switch-checkbox tick on iOS 18+ Safari ---- */
let lastBuzz = 0, iosLabel: HTMLLabelElement | null = null
function iosTick() {
  if (!iosLabel) {
    const id = 'feel-haptic'
    const inp = document.createElement('input'); inp.type = 'checkbox'; inp.id = id; inp.setAttribute('switch', '')
    iosLabel = document.createElement('label'); iosLabel.htmlFor = id
    const box = document.createElement('div'); box.style.cssText = 'position:fixed;width:1px;height:1px;overflow:hidden;opacity:0;pointer-events:none;left:-10px;top:-10px'
    box.append(inp, iosLabel); document.body.append(box)
  }
  iosLabel.click()
}
export function haptic(pattern: number | number[] = 10) {
  if (!settings.haptics) return
  const now = performance.now(); if (now - lastBuzz < 45) return; lastBuzz = now
  if (navigator.vibrate) { try { navigator.vibrate(pattern) } catch {} return }
  if (/iPhone|iPad|iPod/.test(navigator.userAgent)) iosTick()
}

/* ---- trauma shake: add trauma, read an offset each frame ---- */
export function makeShaker(maxOffset = 0.5, maxRoll = 0.02, decay = 1.3) {
  let trauma = 0, t = 0, last = performance.now()
  return {
    add(a: number) { if (!settings.motion) return; trauma = Math.min(1, trauma + Math.max(0, a)) },
    get trauma() { return trauma },
    /** Real-time based, so shake still decays during hit-stop. */
    sample() {
      const now = performance.now(), dt = Math.min(0.1, (now - last) / 1000); last = now
      if (trauma <= 0) return { x: 0, y: 0, roll: 0 }
      trauma = Math.max(0, trauma - decay * dt); t += dt * 30
      const s = trauma * trauma
      return { x: maxOffset * s * Math.sin(t * 1.7), y: maxOffset * 0.7 * s * Math.sin(t * 2.3), roll: maxRoll * s * Math.sin(t * 1.1) }
    },
    reset() { trauma = 0 },
  }
}

/* ---- hit-stop: one owner of game speed, overlapping stops share a deadline ---- */
let stopUntil = 0
export function hitStop(seconds: number) { if (!settings.motion || seconds <= 0) return; stopUntil = Math.max(stopUntil, performance.now() + seconds * 1000) }
/** Multiply simulation dt by this. Returns 1 once the stop is over. */
export function timeScale() { return performance.now() < stopUntil ? 0.05 : 1 }

/* ---- screen flash, at most 3 per second (WCAG 2.3.1), skipped when motion is reduced ---- */
let flashes: number[] = []
export function flash(color = 'rgba(255,255,255,.55)', ms = 140) {
  if (!settings.motion) return
  const now = performance.now(); flashes = flashes.filter((f) => now - f < 1000); if (flashes.length >= 3) return; flashes.push(now)
  const d = document.createElement('div'); d.style.cssText = `position:fixed;inset:0;z-index:900;pointer-events:none;background:${color};opacity:1;transition:opacity ${ms}ms ease-out`
  document.body.append(d); requestAnimationFrame(() => requestAnimationFrame(() => (d.style.opacity = '0'))); setTimeout(() => d.remove(), ms + 60)
}

/* ---- one call per event ---- */
let active: ReturnType<typeof makeShaker> | null = null
/** The running 3D game registers its camera shaker so feel() can reach it. */
export function useShaker(s: ReturnType<typeof makeShaker> | null) { active = s }
export function feel(tier: Tier, opts: { flash?: string | false; stop?: boolean; buzz?: boolean } = {}) {
  const T = TIERS[tier]
  active?.add(T.trauma)
  if (opts.stop !== false && T.stop) hitStop(T.stop)
  if (opts.buzz !== false) haptic(T.buzz)
  if (tier === 'large' && opts.flash !== false) flash(typeof opts.flash === 'string' ? opts.flash : undefined)
  else if (typeof opts.flash === 'string') flash(opts.flash, 110)
}
