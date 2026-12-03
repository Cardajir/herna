import { sfx } from './audio'

export function banner(text: string, color = '#ffd23f') {
  if (sfx.reduced) return
  const el = document.createElement('div')
  el.className = 'banner'
  el.textContent = text
  el.style.color = color
  document.body.append(el)
  el.animate(
    [
      { opacity: 0, transform: 'translate(-50%, -30%) scale(.25) rotate(-8deg)' },
      { opacity: 1, transform: 'translate(-50%, -50%) scale(1.12) rotate(2deg)', offset: 0.28 },
      { opacity: 1, transform: 'translate(-50%, -50%) scale(1)', offset: 0.5 },
      { opacity: 0, transform: 'translate(-50%, -90%) scale(.92)' },
    ],
    { duration: 880, easing: 'ease-out' },
  ).onfinish = () => el.remove()
}

export function floatText(x: number, y: number, text: string, color = '#fff') {
  const el = document.createElement('div')
  el.className = 'floater'
  el.textContent = text
  el.style.left = x + 'px'
  el.style.top = y + 'px'
  el.style.color = color
  document.body.append(el)
  el.animate(
    [
      { opacity: 0, transform: 'translate(-50%, 0) scale(.5)' },
      { opacity: 1, transform: 'translate(-50%, -24px) scale(1.1)', offset: 0.25 },
      { opacity: 0, transform: 'translate(-50%, -70px) scale(1)' },
    ],
    { duration: 800, easing: 'ease-out' },
  ).onfinish = () => el.remove()
}

export function shake(el: HTMLElement | null, px = 8) {
  if (!el || sfx.reduced) return
  el.animate(
    [
      { transform: 'translate(0,0)' },
      { transform: `translate(${-px}px, ${px * 0.4}px)` },
      { transform: `translate(${px}px, ${-px * 0.3}px)` },
      { transform: 'translate(0,0)' },
    ],
    { duration: 280 },
  )
}
