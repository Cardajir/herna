import { store } from './storage'

type Bank = Record<string, () => void>

export const sfx = (() => {
  let ctx: AudioContext | null = null
  let muted = !!store.get('mute', false)
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches

  const ac = () => {
    const AC = window.AudioContext || (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext
    if (!AC) return null
    if (!ctx) ctx = new AC()
    if (ctx.state === 'suspended') void ctx.resume()
    return ctx
  }

  function tone(freq: number, dur: number, type: OscillatorType, vol: number, to?: number) {
    const c = ac()
    if (!c) return
    const t = c.currentTime
    const o = c.createOscillator()
    const g = c.createGain()
    o.type = type
    o.frequency.setValueAtTime(Math.max(40, freq), t)
    if (to) o.frequency.exponentialRampToValueAtTime(Math.max(40, to), t + dur)
    g.gain.setValueAtTime(vol, t)
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur)
    o.connect(g)
    g.connect(c.destination)
    o.start(t)
    o.stop(t + dur + 0.02)
  }

  function noise(dur: number, vol: number) {
    const c = ac()
    if (!c) return
    const n = Math.max(1, (c.sampleRate * dur) | 0)
    const buf = c.createBuffer(1, n, c.sampleRate)
    const data = buf.getChannelData(0)
    for (let i = 0; i < n; i++) data[i] = (Math.random() * 2 - 1) * (1 - i / n)
    const s = c.createBufferSource()
    s.buffer = buf
    const filter = c.createBiquadFilter()
    filter.type = 'lowpass'
    filter.frequency.value = 900
    const g = c.createGain()
    g.gain.value = vol
    s.connect(filter)
    filter.connect(g)
    g.connect(c.destination)
    s.start()
  }

  const bank: Bank = {
    tap: () => tone(640, 0.045, 'triangle', 0.05),
    place: () => {
      tone(420, 0.06, 'triangle', 0.06)
      tone(640, 0.08, 'sine', 0.045)
    },
    clear: () => {
      tone(523, 0.08, 'triangle', 0.07)
      setTimeout(() => tone(659, 0.1, 'triangle', 0.06), 55)
      setTimeout(() => tone(784, 0.14, 'triangle', 0.06), 110)
    },
    combo: () => {
      ;[523, 659, 784, 1046].forEach((f, i) => setTimeout(() => tone(f, 0.12, 'triangle', 0.07), i * 50))
    },
    pop: () => tone(880, 0.06, 'sine', 0.055),
    bad: () => tone(196, 0.13, 'sawtooth', 0.045, 80),
    pour: () => noise(0.16, 0.07),
    whoosh: () => {
      tone(280, 0.12, 'sine', 0.04, 880)
      noise(0.09, 0.04)
    },
    crash: () => {
      noise(0.15, 0.11)
      tone(90, 0.16, 'square', 0.05)
    },
    flap: () => tone(500, 0.05, 'square', 0.03, 260),
    eat: () => {
      tone(680, 0.05, 'sine', 0.06)
      tone(980, 0.07, 'triangle', 0.04)
    },
    gate: () => {
      tone(587, 0.06, 'triangle', 0.07)
      setTimeout(() => tone(880, 0.11, 'triangle', 0.06), 45)
    },
    clash: () => {
      noise(0.11, 0.09)
      tone(130, 0.11, 'sawtooth', 0.06, 70)
    },
    win: () => [523, 659, 784, 1046].forEach((f, i) => setTimeout(() => tone(f, 0.15, 'triangle', 0.07), i * 75)),
    lose: () => [392, 311, 233].forEach((f, i) => setTimeout(() => tone(f, 0.16, 'sawtooth', 0.04), i * 85)),
  }

  return {
    get muted() {
      return muted
    },
    reduced,
    unlock() {
      if (!muted) try { ac() } catch { /* ignore */ }
    },
    play(name: string) {
      if (muted) return
      try { bank[name]?.() } catch { /* ignore */ }
    },
    note(freq: number, dur = 0.18, vol = 0.03) {
      if (muted) return
      try { tone(freq, dur, 'sine', vol) } catch { /* ignore */ }
    },
    buzz(pattern: number | number[]) {
      if (muted || !navigator.vibrate) return
      try { navigator.vibrate(pattern) } catch { /* ignore */ }
    },
    toggle() {
      muted = !muted
      store.set('mute', muted)
      if (!muted) this.play('pop')
      else stopMusic()
      return muted
    },
  }
})()

let musicTimer = 0
let musicStep = 0
const SCALES: Record<string, number[]> = {
  hub: [262, 330, 392, 523, 392, 330],
  crowd: [196, 247, 294, 392, 294, 247],
  play: [330, 392, 494, 587, 494, 392],
}

export function startMusic(kind: 'hub' | 'crowd' | 'play' = 'play') {
  stopMusic()
  if (sfx.muted) return
  const scale = SCALES[kind]
  musicTimer = window.setInterval(() => {
    if (sfx.muted) return
    sfx.unlock()
    const f = scale[musicStep % scale.length]
    musicStep++
    sfx.note(f, 0.22, 0.028)
  }, 420)
}

export function stopMusic() {
  if (musicTimer) window.clearInterval(musicTimer)
  musicTimer = 0
}
