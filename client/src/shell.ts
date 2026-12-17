import { posterURL } from './classic/engine'
const REAL_COVERS = new Set(['crowd', 'parking', 'zombie', 'farm'])
import { sfx, startMusic, stopMusic } from './audio'
import { banner } from './fx'
import { settings as feelSet, feel } from './feel'
import { loadScores, onlineEnabled, submitScore } from './leaderboard'
import { gameSkin, look, paintChrome, skinShop, skinUnlocked, THEME_SHOP, themeIndex, themeUnlocked, unlockGameSkin, unlockTheme } from './look'
import { claimDaily, dailyState, markTutorial, qualitySetting, saveStars, seenTutorial, setQuality, type QSetting } from './meta'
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

function fade() {
  const el = document.createElement('div')
  el.className = 'fade'
  document.body.append(el)
  el.addEventListener('animationend', () => el.remove())
}

export function boot() {
  playerId()
  paintChrome()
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

function qLabel(v: string) {
  return v === 'low' ? 'L' : v === 'med' ? 'M' : v === 'high' ? 'H' : 'A'
}

function fxState() { return feelSet.motion ? 'full' : feelSet.haptics ? 'calm' : 'still' }
function fxLabel() { const s = fxState(); return s === 'full' ? '✨' : s === 'calm' ? '〰' : '▫' }
function render() {
  if (current) return
  const daily = dailyState()
  app.innerHTML = `
  <main class="home">
    <header class="topbar">
      <div class="coins" id="coins"><span>◆</span><b>${coins()}</b></div>
      <button class="icon-btn" id="shop" aria-label="Skins">◆</button>
      <button class="icon-btn" id="quality" aria-label="Graphics quality">${qLabel(qualitySetting())}</button>
      <button class="icon-btn" id="motion" aria-label="Screen shake, flashes and vibration">${fxLabel()}</button>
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
    if (off) stopMusic()
    else startMusic('hub')
  }
  document.getElementById('motion')!.onclick = () => {
    // full effects -> calm (no shake or flashes, vibration kept) -> still (nothing)
    const st = fxState(), next = st === 'full' ? 'calm' : st === 'calm' ? 'still' : 'full'
    feelSet.motion = next === 'full'; feelSet.haptics = next !== 'still'
    document.getElementById('motion')!.textContent = fxLabel()
    banner(next === 'full' ? 'Effects: full' : next === 'calm' ? 'Effects: calm' : 'Effects: off')
    if (next !== 'still') feel('medium', { stop: false })
  }
  document.getElementById('quality')!.onclick = () => {
    const order: QSetting[] = ['auto', 'low', 'med', 'high']
    const next = order[(order.indexOf(qualitySetting()) + 1) % order.length]
    setQuality(next)
    document.getElementById('quality')!.textContent = qLabel(next)
  }
  document.getElementById('shop')!.onclick = () => openShop()
  if (!daily.claimed) {
    const box = document.createElement('div')
    box.className = 'daily'
    box.innerHTML = `<b>Daily reward · day ${daily.next}</b><button class="go" id="claim">Claim</button>`
    document.getElementById('panel')!.before(box)
    document.getElementById('claim')!.onclick = () => {
      const reward = claimDaily()
      document.querySelector('#coins b')!.textContent = String(coins())
      box.remove()
      banner('+' + reward, '#ffd23f')
      sfx.play('win')
    }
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
    panel.innerHTML = `<section class="panel"><h3>Airplane mode</h3><p>Install the app once and every game works without internet. Coins and levels stay on this device. The diamond opens skins.</p></section>`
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
    return `<button class="card ${g.feat ? 'feat' : ''}" data-id="${g.id}" style="--accent:${g.accent};animation-delay:${i * 40}ms;background-image:url('${REAL_COVERS.has(g.id) ? import.meta.env.BASE_URL + 'covers/' + g.id + '.jpg?v=4' : posterURL(g.id)}')">
      <i>${badge}</i>${g.lv ? `<b class="lvbtn" data-id="${g.id}">Levels</b>` : ''}<em>${esc(g.theme)}</em><strong>${esc(g.name)}</strong><span>${esc(g.tag)}</span>
    </button>`
  }).join('')
  list.addEventListener('click', (e) => {
    const lv = (e.target as HTMLElement).closest('.lvbtn') as HTMLElement | null
    if (lv) {
      e.stopPropagation()
      openLevels(lv.dataset.id || '')
      return
    }
    const c = (e.target as HTMLElement).closest('.card') as HTMLButtonElement | null
    if (c) go(c.dataset.id || '')
  })
}

function openLevels(id: string) {
  const g = GAMES.find((x) => x.id === id)
  if (!g) return
  const max = store.get('lvl:' + g.id, 1)
  const sheet = document.createElement('div')
  sheet.className = 'overlay on'
  const buttons = Array.from({ length: max }, (_, i) => {
    const n = i + 1
    const stars = store.get(`stars:${g.id}:${n}`, 0)
    return `<button data-n="${n}">${n}<small>${'★'.repeat(stars)}${'☆'.repeat(3 - stars)}</small></button>`
  }).join('')
  sheet.innerHTML = `<div class="sheet"><h3>Choose a level</h3><div class="levels">${buttons}</div><button class="go alt" id="closeLv">Back</button></div>`
  document.body.append(sheet)
  sheet.querySelector('#closeLv')!.addEventListener('click', () => sheet.remove())
  sheet.querySelector('.levels')!.addEventListener('click', (e) => {
    const b = (e.target as HTMLElement).closest('button')
    if (!b) return
    store.set('lvl:' + g.id, Number(b.dataset.n))
    sheet.remove()
    go(g.id)
  })
}

function swatches(colors: string[]) {
  return `<span class="swatches">${colors.map((c) => `<i style="background:${c}"></i>`).join('')}</span>`
}

function celebrate(card: HTMLElement, fresh: boolean) {
  card.classList.remove('just')
  void card.offsetWidth
  card.classList.add('just')
  if (!fresh) {
    banner('Equipped', look('hub').gold)
    return
  }
  sfx.play('win')
  sfx.buzz([12, 30, 16, 40])
  banner('Unlocked!', look('hub').gold)
  const r = card.getBoundingClientRect()
  for (let i = 0; i < 8; i++) {
    const bit = document.createElement('span')
    bit.className = 'burst-coin'
    bit.textContent = '◆'
    bit.style.left = r.left + r.width / 2 + (i - 4) * 14 + 'px'
    bit.style.top = r.top + 8 + 'px'
    bit.style.color = look('hub').gold
    document.body.append(bit)
    setTimeout(() => bit.remove(), 800)
  }
}

function refreshHomeLook() {
  paintChrome()
  const coin = document.querySelector('#coins b')
  if (coin) coin.textContent = String(store.get('coins', 0))
}

function openShop() {
  const old = document.getElementById('skin-shop')
  if (old) old.remove()
  const sheet = document.createElement('div')
  sheet.id = 'skin-shop'
  sheet.className = 'overlay shop-layer on'
  const themes = THEME_SHOP.map((item, i) => {
    const owned = themeUnlocked(i)
    const on = themeIndex() === i
    const tag = on ? 'Equipped' : owned ? 'Equip' : item.cost + ' coins'
    return `<button class="skin-card ${on ? 'on' : ''}" data-kind="theme" data-i="${i}">
      <span><b>${esc(item.name)}</b><small>${esc(item.blurb)}</small>${swatches(item.swatches)}</span>
      <em>${tag}</em>
    </button>`
  }).join('')
  const games = GAMES.map((g) => {
    const cards = skinShop(g.id).map((item, i) => {
      const owned = skinUnlocked(g.id, i)
      const on = gameSkin(g.id) === i
      const tag = on ? 'On' : owned ? 'Equip' : item.cost + ''
      return `<button class="skin-card ${on ? 'on' : ''}" data-kind="skin" data-game="${g.id}" data-i="${i}">
        <span><b>${esc(item.name)}</b><small>${esc(item.blurb)}</small>${swatches(item.swatches)}</span>
        <em>${tag}</em>
      </button>`
    }).join('')
    return `<h3>${esc(g.name)}</h3><div class="skin-grid">${cards}</div>`
  }).join('')
  sheet.innerHTML = `<div class="sheet shop-sheet"><h3>Skins</h3><p>Themes recolor every game. Skins under a game change its pieces.</p><h3>Themes</h3><div class="skin-grid">${themes}</div>${games}<button class="go alt" id="closeShop">Back</button></div>`
  document.body.append(sheet)
  sheet.querySelector('#closeShop')!.addEventListener('click', () => sheet.remove())
  sheet.addEventListener('click', (e) => {
    const card = (e.target as HTMLElement).closest('.skin-card') as HTMLButtonElement | null
    if (!card) return
    const index = Number(card.dataset.i)
    const result = card.dataset.kind === 'theme' ? unlockTheme(index) : unlockGameSkin(card.dataset.game || '', index)
    if (result === 'poor') {
      const cost = card.dataset.kind === 'theme' ? THEME_SHOP[index].cost : skinShop(card.dataset.game || '')[index].cost
      banner('Need ' + cost, '#ff8a9a')
      sfx.play('bad')
      return
    }
    celebrate(card, result === 'unlocked')
    refreshHomeLook()
    openShop()
    const again = document.querySelector(`#skin-shop .skin-card[data-kind="${card.dataset.kind}"][data-i="${index}"]${card.dataset.game ? `[data-game="${card.dataset.game}"]` : ''}`) as HTMLElement | null
    again?.classList.add('just')
  })
}

function go(id: string) {
  try { history.replaceState(null, '', id ? '#' + id : location.pathname) } catch { /* ignore */ }
  route(id)
}

function route(id: string) {
  document.getElementById('skin-shop')?.remove()
  const g = GAMES.find((x) => x.id === id) || null
  if (g === current && g) return
  if (!g) {
    running?.stop()
    running = null
    stopMusic()
    current = null
    fade()
    render()
    return
  }
  stopMusic()
  fade()
  current = g
  const b = bestOf(g)
  app.innerHTML = `
  <section class="play" style="--accent:${look(g.id).accent}">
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
      if (g.lv) saveStars(g.id, n, stars)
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
  if (g.tutorial && !seenTutorial(g.id)) {
    const coach = document.createElement('div')
    coach.className = 'coach'
    coach.innerHTML = `<p>${esc(g.tutorial)}</p><button class="go" id="got">Got it</button>`
    stage.append(coach)
    document.getElementById('got')!.onclick = () => { markTutorial(g.id); coach.remove() }
  }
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
