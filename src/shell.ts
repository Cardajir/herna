import { sfx } from './audio'
import { banner } from './fx'
import { loadScores, onlineEnabled, submitScore } from './leaderboard'
import { playerId, store } from './storage'
import { GAMES, type GameDef, type RunningGame } from './games'

const app = document.getElementById('app')!

function bestOf(g: GameDef) {
  return g.lv ? store.get('lvl:' + g.id, 1) : store.get('best:' + g.id, null as number | null)
}

function coins() {
  return store.get('coins', 0)
}
function addCoins(n: number) {
  const next = coins() + n
  store.set('coins', next)
  const el = document.querySelector('#coins b')
  if (el) el.textContent = String(next)
  return next
}

let mode = store.get('mode', 'offline')
let lbGame = store.get('lbGame', 'blocks')
let nick = store.get('nick', '')
let running: RunningGame | null = null
let current: GameDef | null = null
let overlayAction: (() => void) | null = null

function esc(s: string) {
  return s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]!))
}

export function boot() {
  playerId()
  render()
  window.addEventListener('hashchange', () => route(location.hash.slice(1)))
  window.addEventListener('pointerdown', () => sfx.unlock(), { passive: true })
  window.addEventListener('keydown', (e) => {
    if (!running?.key || document.getElementById('overlay')?.classList.contains('on')) return
    if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', ' ', 'w', 'a', 's', 'd'].includes(e.key)) {
      e.preventDefault()
      running.key(e.key)
    }
  })
  route(location.hash.slice(1))
}

function render() {
  if (current) return
  app.innerHTML = `
  <main class="home">
    <header class="topbar">
      <div class="coins" id="coins"><span>◆</span><b>${coins()}</b></div>
      <button class="icon-btn ${sfx.muted ? 'off' : ''}" id="mute" aria-label="Toggle sound">${sfx.muted ? '🔇' : '🔊'}</button>
    </header>
    <div class="logo"><h1>ARCADE</h1><p>The games from the ads. Without the ads.</p></div>
    <div class="modes">
      <button data-m="offline" class="${mode === 'offline' ? 'on' : ''}">Offline</button>
      <button data-m="online" class="${mode === 'online' ? 'on' : ''}">Online</button>
    </div>
    <div id="panel"></div>
    <div class="grid" id="list"></div>
    <p class="foot">Free forever. No ads, no tracking. Add it to your home screen to play offline.</p>
  </main>`
  document.getElementById('mute')!.onclick = () => {
    const off = sfx.toggle()
    const b = document.getElementById('mute')!
    b.textContent = off ? '🔇' : '🔊'
    b.classList.toggle('off', off)
  }
  document.querySelector('.modes')!.addEventListener('click', (e) => {
    const b = (e.target as HTMLElement).closest('button')
    if (!b) return
    mode = b.dataset.m || 'offline'
    store.set('mode', mode)
    render()
  })
  renderPanel()
  renderList()
}

function renderPanel() {
  const panel = document.getElementById('panel')
  if (!panel) return
  if (mode === 'offline') {
    panel.innerHTML = `<section class="panel"><h3>Airplane mode</h3><p>Install the app once and every game works without internet. Coins and levels stay on this device.</p></section>`
    return
  }
  panel.innerHTML = onlineEnabled()
    ? `<section class="panel"><h3>Leaderboards</h3><p>Your best runs are sent when you play online.</p>
        <div class="row"><input id="nick" maxlength="16" placeholder="Nickname" value="${esc(nick)}"><button id="save" class="gold">Save</button></div>
        <div class="chips">${GAMES.map((g) => `<button data-id="${g.id}" class="${g.id === lbGame ? 'on' : ''}">${esc(g.name)}</button>`).join('')}</div>
        <div id="board"></div></section>`
    : `<section class="panel"><h3>Leaderboards</h3><p>Online scores light up once Supabase is connected in <code>src/leaderboard.ts</code>. Until then everything stays on this device.</p></section>`
  document.getElementById('save')?.addEventListener('click', () => {
    nick = (document.getElementById('nick') as HTMLInputElement).value.trim().slice(0, 16)
    store.set('nick', nick)
    banner(nick ? 'Saved!' : 'Cleared', '#7ee35a')
  })
  document.querySelector('.chips')?.addEventListener('click', (e) => {
    const b = (e.target as HTMLElement).closest('button')
    if (!b) return
    lbGame = b.dataset.id || 'blocks'
    store.set('lbGame', lbGame)
    document.querySelectorAll('.chips button').forEach((x) => x.classList.toggle('on', x === b))
    void fillBoard()
  })
  if (onlineEnabled()) void fillBoard()
}

async function fillBoard() {
  const box = document.getElementById('board')
  const g = GAMES.find((x) => x.id === lbGame)
  if (!box || !g) return
  box.innerHTML = '<p class="muted">Loading…</p>'
  try {
    const rows = await loadScores(g.id, !!g.low)
    const me = playerId()
    box.innerHTML = rows.length
      ? `<ol class="lb">${rows.map((r, i) => `<li class="${r.player_id === me ? 'me' : ''}"><b>${i + 1}</b><span>${esc(r.name)}</span><em>${g.lv ? 'Lv ' : ''}${r.score}${g.unit || ''}</em></li>`).join('')}</ol>`
      : '<p class="muted">No scores yet. Be the first.</p>'
  } catch {
    box.innerHTML = '<p class="muted">Couldn’t reach the leaderboard.</p>'
  }
}

function renderList() {
  const list = document.getElementById('list')
  if (!list) return
  list.innerHTML = GAMES.map((g, i) => {
    const b = bestOf(g)
    const badge = g.lv ? `Level ${b}` : b != null ? `★ ${b}${g.unit || ''}` : g.tag
    return `<button class="card ${g.feat ? 'feat' : ''}" data-id="${g.id}" style="--accent:${g.accent};animation-delay:${i * 40}ms">
      <i>${badge}</i><em>${esc(g.theme)}</em><strong>${esc(g.name)}</strong><span>${esc(g.tag)}</span>
    </button>`
  }).join('')
  list.addEventListener('click', (e) => {
    const c = (e.target as HTMLElement).closest('.card') as HTMLButtonElement | null
    if (c) go(c.dataset.id || '')
  })
}

function go(id: string) {
  try { history.replaceState(null, '', id ? '#' + id : location.pathname) } catch { /* ignore */ }
  route(id)
}

function route(id: string) {
  const g = GAMES.find((x) => x.id === id) || null
  if (g === current && g) return
  if (!g) {
    running?.stop()
    running = null
    current = null
    render()
    return
  }
  current = g
  const b = bestOf(g)
  app.innerHTML = `
  <section class="play" style="--accent:${g.accent}">
    <header class="hud">
      <button class="icon-btn" id="back" aria-label="Back">←</button>
      <h2>${esc(g.name)}</h2>
      <div class="chip"><span>${esc(g.leftLabel)}</span><b id="left">0</b></div>
      <div class="chip"><span>${esc(g.rightLabel)}</span><b id="right">${b ?? 0}</b></div>
      <button class="icon-btn" id="restart" aria-label="Restart">↻</button>
    </header>
    <div class="stage" id="stage"></div>
    <div class="overlay" id="overlay">
      <div class="sheet">
        <div class="ribbon" id="ribbon"><h3 id="ovt">Game over</h3></div>
        <div class="stars" id="stars"></div>
        <p id="ovm"></p>
        <div class="big" id="ovs"></div>
        <p id="ovb"></p>
        <p class="net" id="net"></p>
        <button class="go" id="again">Play again</button>
        <button class="go alt" id="home">All games</button>
      </div>
    </div>
  </section>`
  document.getElementById('back')!.onclick = () => go('')
  document.getElementById('home')!.onclick = () => go('')
  document.getElementById('restart')!.onclick = () => start()
  document.getElementById('again')!.onclick = () => { if (overlayAction) overlayAction(); else start() }
  start()
}

function start() {
  if (!current) return
  running?.stop()
  const stage = document.getElementById('stage')!
  stage.innerHTML = ''
  stage.className = 'stage'
  document.getElementById('overlay')!.classList.remove('on')
  const g = current
  const b = bestOf(g)
  const right = document.getElementById('right')!
  right.textContent = String(b ?? 0)
  document.getElementById('left')!.textContent = '0'
  running = g.mount(stage, {
    score(n) {
      const el = document.getElementById('left')
      if (el) el.textContent = String(n)
    },
    right(n) {
      right.textContent = String(n)
    },
    level(n, msg, next, stars = 3) {
      const gain = 20 + stars * 15
      addCoins(gain)
      sfx.play('win')
      sfx.buzz([16, 40, 20, 40, 40])
      const max = g.lv ? store.get('lvl:' + g.id, 1) : n
      right.textContent = String(g.lv ? max : bestOf(g) ?? n)
      showOverlay('Level complete!', msg, 'Level ' + n, `+${gain} coins · next ${n + 1}`, 'Next level', next, stars, true)
      void note(submitScore(g.id, n))
    },
    over(n, msg) {
      sfx.play('lose')
      sfx.buzz(30)
      if (g.lv) {
        showOverlay('Try again', msg, 'Level ' + n, '', 'Retry', null, 0, false)
        return
      }
      let best = bestOf(g)
      let fresh = false
      if (best == null || (g.low ? n < best : n > best)) {
        if (n > 0) {
          store.set('best:' + g.id, n)
          fresh = best != null
          best = n
        }
      }
      if (!g.low && n > 0) addCoins(Math.max(5, Math.round(n / 20)))
      right.textContent = String(best ?? 0)
      showOverlay(fresh ? 'New best!' : g.low ? 'Well done!' : 'Game over', msg, n + (g.unit || ''), 'Best: ' + (best ?? 0) + (g.unit || ''), 'Play again', null, fresh || g.low ? 3 : 0, !!(fresh || g.low))
      if (n > 0) void note(submitScore(g.id, n))
    },
    restart() { start() },
  }) || null
}

function showOverlay(title: string, msg: string, big: string, sub: string, btn: string, act: (() => void) | null, stars: number, win: boolean) {
  document.getElementById('ovt')!.textContent = title
  document.getElementById('ribbon')!.classList.toggle('win', win)
  document.getElementById('ovm')!.textContent = msg
  document.getElementById('ovs')!.textContent = big
  document.getElementById('ovb')!.textContent = sub
  document.getElementById('net')!.textContent = ''
  document.getElementById('again')!.textContent = btn
  const starBox = document.getElementById('stars')!
  starBox.innerHTML = stars ? [0, 1, 2].map((i) => `<span class="${i < stars ? 'on' : ''}">★</span>`).join('') : ''
  overlayAction = act
    ? () => { document.getElementById('overlay')!.classList.remove('on'); act() }
    : null
  document.getElementById('overlay')!.classList.add('on')
}

function note(p: Promise<boolean | null>) {
  p.then((ok) => {
    const el = document.getElementById('net')
    if (!el || ok == null) return
    el.textContent = ok ? 'Sent to the leaderboard' : 'Couldn’t reach the leaderboard'
  })
}
