export const store = {
  get<T>(key: string, fallback: T): T {
    try {
      const raw = localStorage.getItem('herna:' + key)
      return raw == null ? fallback : (JSON.parse(raw) as T)
    } catch {
      return fallback
    }
  },
  set(key: string, value: unknown) {
    try {
      localStorage.setItem('herna:' + key, JSON.stringify(value))
    } catch {
      /* private mode */
    }
  },
}

export function playerId() {
  let id = store.get('pid', '')
  if (!id) {
    id = crypto.randomUUID?.() ?? 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, (c) => {
      const r = (Math.random() * 16) | 0
      return (c === 'x' ? r : (r & 0x3) | 0x8).toString(16)
    })
    store.set('pid', id)
  }
  return id
}
