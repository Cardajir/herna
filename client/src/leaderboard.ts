import { playerId, store } from './storage'

/** Paste the project URL and anon key when Supabase is connected. Writes go through submit_score. */
export const CFG = { url: '', key: '' }

export function onlineEnabled() {
  return !!(CFG.url && CFG.key)
}

function sb(path: string, opt: RequestInit = {}) {
  return fetch(CFG.url + path, {
    ...opt,
    headers: {
      apikey: CFG.key,
      Authorization: 'Bearer ' + CFG.key,
      'Content-Type': 'application/json',
      ...(opt.headers || {}),
    },
  })
}

export async function submitScore(gameId: string, score: number) {
  const nick = store.get('nick', '')
  if (store.get('mode', 'offline') !== 'online' || !onlineEnabled() || !nick || !navigator.onLine) return null
  try {
    const r = await sb('/rest/v1/rpc/submit_score', {
      method: 'POST',
      body: JSON.stringify({ p_game: gameId, p_player: playerId(), p_name: nick, p_score: score }),
    })
    return r.ok
  } catch {
    return false
  }
}

export interface BoardRow {
  name: string
  score: number
  player_id: string
}

export async function loadScores(gameId: string, low: boolean): Promise<BoardRow[]> {
  const r = await sb(
    `/rest/v1/scores?game=eq.${encodeURIComponent(gameId)}&select=name,score,player_id&order=score.${low ? 'asc' : 'desc'}&limit=20`,
  )
  if (!r.ok) throw new Error('board')
  return r.json()
}
