import { store } from './storage'

export interface KnightColors {
  ally: string
  foe: string
  metal: string
  plume: string
  clothAlly: string
  clothFoe: string
}

export interface Look {
  name: string
  pieces: string[]
  liquids: string[]
  accent: string
  gold: string
  night: string
  ink: string
  blocks: { sky: string; board: string; socket: string; rim: string }
  water: { sky: string; table: string; shelf: string }
  cars: { sky: string; lot: string; line: string; paints: string[] }
  mahjong: { sky: string; felt: string; tray: string; tile: string; ink: string; locked: string }
  crowd: KnightColors & { sky: string; grass: string; fog: string }
  g2048: { sky: string; board: string; slot: string }
  snake: { sky: string; wood: string; body: string; head: string; apple: string; grassA: string; grassB: string }
  bird: { sky: string; fog: string; ground: string; grass: string; body: string; belly: string; wing: string; beak: string; pipe: string }
  memory: { sky: string; table: string; back: string; star: string; edge: string; ink: string }
}

export interface ShopItem {
  name: string
  blurb: string
  cost: number
  swatches: string[]
}

const CLASSIC: Look = {
  name: 'Classic',
  pieces: ['#ff3b5c', '#2f7bff', '#ffc21a', '#1fd08f', '#ff7a1a', '#a259ff', '#ff5fc8', '#19c6e6'],
  liquids: ['#ff3b5c', '#2f7bff', '#ffc21a', '#1fd08f', '#ff5fc8', '#a259ff', '#ff7a1a', '#8a5a3a', '#19c6e6', '#b5e61d'],
  accent: '#3d62e8',
  gold: '#ffd23f',
  night: '#0b1233',
  ink: '#1a1440',
  blocks: { sky: '#1a2378', board: '#12183f', socket: '#0b102c', rim: '#8eabff' },
  water: { sky: '#12362f', table: '#c4924e', shelf: '#6b3a1c' },
  cars: { sky: '#1c2230', lot: '#3c4454', line: '#f5d76e', paints: ['#ff3b5c', '#2f7bff', '#ffc21a', '#1fd08f', '#ff7a1a', '#a259ff', '#ff5fc8', '#19c6e6'] },
  mahjong: { sky: '#0e3d30', felt: '#146b48', tray: '#8a4e24', tile: '#fff8ea', ink: '#1a1440', locked: '#9a907c' },
  crowd: { ally: '#3d6bff', foe: '#e11d48', metal: '#e8eef8', plume: '#ffd56a', clothAlly: '#1e3a8a', clothFoe: '#7f1d1d', sky: '#8eb7ea', grass: '#3f8f3a', fog: '#ffe3c4' },
  g2048: { sky: '#c45a22', board: '#8d3d14', slot: '#5c240e' },
  snake: { sky: '#8fd06a', wood: '#6b4120', body: '#ff8a1a', head: '#ffb04a', apple: '#e0232d', grassA: '#8ed45a', grassB: '#6fbe45' },
  bird: { sky: '#ff8a5a', fog: '#ffb07a', ground: '#e0a85a', grass: '#67b84a', body: '#ffc21a', belly: '#fff3c8', wing: '#ffe14a', beak: '#ff5a3c', pipe: '#3dce6a' },
  memory: { sky: '#4a1860', table: '#3a1248', back: '#4c1d95', star: '#ffd56a', edge: '#ffd56a', ink: '#1a1440' },
}

const SUNSET: Look = {
  name: 'Sunset',
  pieces: ['#ff6b3d', '#ffb020', '#ffe08a', '#ff8f6b', '#e85d04', '#ffd6a8', '#f43f5e', '#fb923c'],
  liquids: ['#ff6b3d', '#ffb020', '#ffe08a', '#e85d04', '#f43f5e', '#fb923c', '#ffd6a8', '#c2410c', '#fbbf24', '#fda4af'],
  accent: '#e85d04',
  gold: '#ffb020',
  night: '#2a1208',
  ink: '#3b1608',
  blocks: { sky: '#7a2e12', board: '#4a1c0c', socket: '#2a1008', rim: '#ffb070' },
  water: { sky: '#3a2018', table: '#e0a05a', shelf: '#7a3b16' },
  cars: { sky: '#2a1810', lot: '#5a3a28', line: '#ffb020', paints: ['#ff6b3d', '#ffb020', '#ffe08a', '#e85d04', '#f43f5e', '#fb923c', '#ffd6a8', '#c2410c'] },
  mahjong: { sky: '#4a2414', felt: '#8a3d18', tray: '#c47a2a', tile: '#ffe7c2', ink: '#4a1c0c', locked: '#b08968' },
  crowd: { ally: '#e8a317', foe: '#9a3412', metal: '#fff1c2', plume: '#ff5a1f', clothAlly: '#a16207', clothFoe: '#7c2d12', sky: '#f0a060', grass: '#c4a15a', fog: '#ffd0a0' },
  g2048: { sky: '#e07a2f', board: '#c47a2a', slot: '#8a4b12' },
  snake: { sky: '#f0b060', wood: '#8a4b12', body: '#f43f5e', head: '#fb7185', apple: '#facc15', grassA: '#d4e07a', grassB: '#b5c45a' },
  bird: { sky: '#ff7a3c', fog: '#ffb080', ground: '#e8b06a', grass: '#c6d35a', body: '#f43f5e', belly: '#ffe4d6', wing: '#fb7185', beak: '#fbbf24', pipe: '#e08a2f' },
  memory: { sky: '#6a2418', table: '#4a1810', back: '#9a3412', star: '#ffe08a', edge: '#ffb020', ink: '#3b1608' },
}

const ROYAL: Look = {
  name: 'Royal',
  pieces: ['#c4b5fd', '#8fb4ff', '#e7c27a', '#f5d0fe', '#a5b4fc', '#fde68a', '#ddd6fe', '#93c5fd'],
  liquids: ['#c4b5fd', '#8fb4ff', '#e7c27a', '#f5d0fe', '#a5b4fc', '#fde68a', '#ddd6fe', '#6d28d9', '#93c5fd', '#fbcfe8'],
  accent: '#6d4aff',
  gold: '#e7c27a',
  night: '#12081c',
  ink: '#1a1030',
  blocks: { sky: '#241448', board: '#160c30', socket: '#0c0818', rim: '#c4b5fd' },
  water: { sky: '#1a1030', table: '#6b4a2a', shelf: '#3b2458' },
  cars: { sky: '#12101c', lot: '#2a2440', line: '#e7c27a', paints: ['#c4b5fd', '#8fb4ff', '#e7c27a', '#f5d0fe', '#a5b4fc', '#fde68a', '#ddd6fe', '#93c5fd'] },
  mahjong: { sky: '#14283f', felt: '#14304a', tray: '#6b5430', tile: '#f4efe4', ink: '#1a1448', locked: '#8a8478' },
  crowd: { ally: '#8fb4ff', foe: '#6b2148', metal: '#f5f0e6', plume: '#e7c27a', clothAlly: '#312e81', clothFoe: '#4a1230', sky: '#9aa7d4', grass: '#3d5a48', fog: '#d7d0ea' },
  g2048: { sky: '#3a2a6a', board: '#241448', slot: '#140c28' },
  snake: { sky: '#6a5ac8', wood: '#3b2458', body: '#7c3aed', head: '#c4b5fd', apple: '#facc15', grassA: '#7d9a62', grassB: '#5d7a48' },
  bird: { sky: '#6a5ac8', fog: '#b0a0e0', ground: '#c4a574', grass: '#6a9a58', body: '#3b82f6', belly: '#e0f2fe', wing: '#1e3a8a', beak: '#f59e0b', pipe: '#7c6bb5' },
  memory: { sky: '#1a1038', table: '#140c28', back: '#312e81', star: '#e7c27a', edge: '#e7c27a', ink: '#1a1030' },
}

export const THEMES: Look[] = [CLASSIC, SUNSET, ROYAL]

export const THEME_SHOP: ShopItem[] = [
  { name: 'Classic', blurb: 'Bright gems, blue knights, sunset bird.', cost: 0, swatches: CLASSIC.pieces.slice(0, 5) },
  { name: 'Sunset', blurb: 'Coral gems, gold armor, warm roads.', cost: 150, swatches: SUNSET.pieces.slice(0, 5) },
  { name: 'Royal', blurb: 'Ivory, lilac and silver across every game.', cost: 150, swatches: ROYAL.pieces.slice(0, 5) },
]

type Patch = { swatches: string[]; apply: (look: Look) => void }

const SKIN_PACKS: Record<string, { name: string; blurb: string; cost: number; patch: Patch }[]> = {
  crowd: [
    { name: 'Theme armor', blurb: 'Knights follow the arcade theme.', cost: 0, patch: { swatches: [], apply() {} } },
    { name: 'Gold guard', blurb: 'Gold allies, black foes, white plumes.', cost: 80, patch: { swatches: ['#f0c14a', '#1c1c1c', '#fff6d0'], apply(l) { l.crowd.ally = '#f0c14a'; l.crowd.foe = '#1c1c1c'; l.crowd.metal = '#fff6d0'; l.crowd.plume = '#ff5a3c'; l.crowd.clothAlly = '#a16207'; l.crowd.clothFoe = '#111' } } },
    { name: 'Forest watch', blurb: 'Green allies and brown foes.', cost: 80, patch: { swatches: ['#1f8a4c', '#5c3317', '#e8ff8a'], apply(l) { l.crowd.ally = '#1f8a4c'; l.crowd.foe = '#5c3317'; l.crowd.metal = '#d7e7c8'; l.crowd.plume = '#e8ff8a'; l.crowd.clothAlly = '#14532d'; l.crowd.clothFoe = '#3f2a1a' } } },
  ],
  parking: [
    { name: 'Theme paint', blurb: 'Cars follow the arcade theme.', cost: 0, patch: { swatches: [], apply() {} } },
    { name: 'Neon', blurb: 'Glow paints on the lot.', cost: 80, patch: { swatches: ['#39ff14', '#ff2bd6', '#00e5ff'], apply(l) { l.cars.paints = ['#39ff14', '#ff2bd6', '#00e5ff', '#ffe600', '#ff4d4d', '#7c5cff'] } } },
    { name: 'Pastel', blurb: 'Soft candy paint.', cost: 80, patch: { swatches: ['#ffd6e0', '#c5e1ff', '#fff3c4'], apply(l) { l.cars.paints = ['#ffd6e0', '#c5e1ff', '#fff3c4', '#d4f5d4', '#e9d5ff', '#bae6fd'] } } },
  ],
  mahjong: [
    { name: 'Theme tiles', blurb: 'Faces follow the arcade theme.', cost: 0, patch: { swatches: [], apply() {} } },
    { name: 'Jade', blurb: 'Green ivory and dark ink.', cost: 80, patch: { swatches: ['#d8f3e2', '#0d3b2e', '#146b48'], apply(l) { l.mahjong.tile = '#d8f3e2'; l.mahjong.ink = '#0d3b2e'; l.mahjong.locked = '#7d9a88' } } },
    { name: 'Lacquer', blurb: 'Black tiles, gold writing.', cost: 80, patch: { swatches: ['#1a0a0a', '#ffd56a', '#4a1010'], apply(l) { l.mahjong.tile = '#1a0a0a'; l.mahjong.ink = '#ffd56a'; l.mahjong.felt = '#4a1010'; l.mahjong.locked = '#3a2018' } } },
  ],
  birdie: [
    { name: 'Theme bird', blurb: 'The bird follows the arcade theme.', cost: 0, patch: { swatches: [], apply() {} } },
    { name: 'Blue jay', blurb: 'Blue body, cream belly.', cost: 80, patch: { swatches: ['#3b82f6', '#e0f2fe', '#1e3a8a'], apply(l) { l.bird.body = '#3b82f6'; l.bird.belly = '#e0f2fe'; l.bird.wing = '#1e3a8a'; l.bird.beak = '#f59e0b' } } },
    { name: 'Cardinal', blurb: 'Red body, pink belly.', cost: 80, patch: { swatches: ['#e11d48', '#fecdd3', '#9f1239'], apply(l) { l.bird.body = '#e11d48'; l.bird.belly = '#fecdd3'; l.bird.wing = '#9f1239'; l.bird.beak = '#fbbf24' } } },
  ],
  snake: [
    { name: 'Theme snake', blurb: 'The snake follows the arcade theme.', cost: 0, patch: { swatches: [], apply() {} } },
    { name: 'Emerald', blurb: 'Green snake, red apple.', cost: 80, patch: { swatches: ['#10b981', '#6ee7b7', '#f43f5e'], apply(l) { l.snake.body = '#10b981'; l.snake.head = '#6ee7b7'; l.snake.apple = '#f43f5e' } } },
    { name: 'Amethyst', blurb: 'Purple snake, gold apple.', cost: 80, patch: { swatches: ['#7c3aed', '#c4b5fd', '#facc15'], apply(l) { l.snake.body = '#7c3aed'; l.snake.head = '#c4b5fd'; l.snake.apple = '#facc15' } } },
  ],
  blocks: [
    { name: 'Theme gems', blurb: 'Gems follow the arcade theme.', cost: 0, patch: { swatches: [], apply() {} } },
    { name: 'Candy', blurb: 'Pink, mint and lemon gems.', cost: 80, patch: { swatches: ['#fb7185', '#34d399', '#fde68a'], apply(l) { l.pieces = ['#fb7185', '#34d399', '#fde68a', '#67e8f9', '#c084fc', '#fdba74', '#f9a8d4', '#86efac'] } } },
    { name: 'Jewel', blurb: 'Ruby, sapphire and emerald.', cost: 80, patch: { swatches: ['#be123c', '#1d4ed8', '#047857'], apply(l) { l.pieces = ['#be123c', '#1d4ed8', '#047857', '#b45309', '#6d28d9', '#0e7490', '#9f1239', '#365314'] } } },
  ],
  water: [
    { name: 'Theme potions', blurb: 'Liquids follow the arcade theme.', cost: 0, patch: { swatches: [], apply() {} } },
    { name: 'Jewel', blurb: 'Deep potion colours.', cost: 80, patch: { swatches: ['#be123c', '#1d4ed8', '#e7c27a'], apply(l) { l.liquids = ['#be123c', '#1d4ed8', '#e7c27a', '#047857', '#6d28d9', '#c2410c', '#0e7490', '#9f1239', '#365314', '#fde68a'] } } },
    { name: 'Neon', blurb: 'Glowing lab liquids.', cost: 80, patch: { swatches: ['#39ff14', '#ff2bd6', '#00e5ff'], apply(l) { l.liquids = ['#39ff14', '#ff2bd6', '#00e5ff', '#ffe600', '#ff4d4d', '#7c5cff', '#5cffc4', '#ff8a00', '#f5d0fe', '#a3e635'] } } },
  ],
  '2048': [
    { name: 'Theme tiles', blurb: 'Tiles follow the arcade theme.', cost: 0, patch: { swatches: [], apply() {} } },
    { name: 'Ember', blurb: 'Hot orange number tiles.', cost: 80, patch: { swatches: ['#ff6b3d', '#ffb020', '#7a2e12'], apply(l) { l.pieces = SUNSET.pieces; l.g2048 = SUNSET.g2048 } } },
    { name: 'Midnight', blurb: 'Navy board, pale tiles.', cost: 80, patch: { swatches: ['#241448', '#c4b5fd', '#e7c27a'], apply(l) { l.pieces = ROYAL.pieces; l.g2048 = ROYAL.g2048 } } },
  ],
  memory: [
    { name: 'Theme cards', blurb: 'Card backs follow the arcade theme.', cost: 0, patch: { swatches: [], apply() {} } },
    { name: 'Moon', blurb: 'Navy backs and a silver moon.', cost: 80, patch: { swatches: ['#0f172a', '#e2e8f0', '#94a3b8'], apply(l) { l.memory.back = '#0f172a'; l.memory.star = '#e2e8f0'; l.memory.edge = '#94a3b8'; l.memory.ink = '#0f172a' } } },
    { name: 'Rose', blurb: 'Pink backs and a gold heart.', cost: 80, patch: { swatches: ['#9d174d', '#fbcfe8', '#f59e0b'], apply(l) { l.memory.back = '#9d174d'; l.memory.star = '#fde68a'; l.memory.edge = '#f59e0b'; l.memory.ink = '#831843' } } },
  ],
}

function clone(look: Look): Look {
  return JSON.parse(JSON.stringify(look)) as Look
}

export function themeIndex() {
  const n = store.get('theme', 0)
  return n === 1 || n === 2 ? n : 0
}

export function themeUnlocked(index: number) {
  if (index <= 0) return true
  return store.get('theme:' + index, false)
}

export function gameSkin(id: string) {
  const n = store.get('gs:' + id, 0)
  const pack = SKIN_PACKS[id]
  return pack && n > 0 && n < pack.length ? n : 0
}

export function skinUnlocked(id: string, index: number) {
  if (index <= 0) return true
  return store.get(`gs:${id}:${index}`, false)
}

export function look(game: string): Look {
  const base = clone(THEMES[themeIndex()])
  const pack = SKIN_PACKS[game]
  const index = gameSkin(game)
  if (pack && index > 0) pack[index].patch.apply(base)
  return base
}

export function skinShop(id: string): ShopItem[] {
  return (SKIN_PACKS[id] || []).map((s) => ({
    name: s.name,
    blurb: s.blurb,
    cost: s.cost,
    swatches: s.patch.swatches.length ? s.patch.swatches : THEMES[themeIndex()].pieces.slice(0, 3),
  }))
}

export function paintChrome() {
  const l = look('hub')
  const root = document.documentElement
  root.style.setProperty('--gold', l.gold)
  root.style.setProperty('--ink', l.ink)
  root.style.setProperty('--night', l.night)
  root.style.setProperty('--accent', l.accent)
  document.body.style.background = `radial-gradient(120% 80% at 50% -10%, ${l.accent}, ${l.night} 55%)`
}

export function coins() {
  return store.get('coins', 0)
}

export function unlockTheme(index: number) {
  if (themeUnlocked(index)) {
    store.set('theme', index)
    paintChrome()
    return 'equipped' as const
  }
  const cost = THEME_SHOP[index]?.cost ?? 0
  if (coins() < cost) return 'poor' as const
  store.set('coins', coins() - cost)
  store.set('theme:' + index, true)
  store.set('theme', index)
  paintChrome()
  return 'unlocked' as const
}

export function unlockGameSkin(id: string, index: number) {
  if (skinUnlocked(id, index)) {
    store.set('gs:' + id, index)
    return 'equipped' as const
  }
  const cost = SKIN_PACKS[id]?.[index]?.cost ?? 0
  if (coins() < cost) return 'poor' as const
  store.set('coins', coins() - cost)
  store.set(`gs:${id}:${index}`, true)
  store.set('gs:' + id, index)
  return 'unlocked' as const
}
