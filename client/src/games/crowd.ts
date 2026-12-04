import * as THREE from 'three'
import { sfx, startMusic, stopMusic } from '../audio'
import { banner } from '../fx'
import { saveStars } from '../meta'
import { store } from '../storage'
import { createPresenter } from '../three/grade'
import { Bin, cobbleTexture, glossyEnv, grassTexture, labelTexture, makeRenderer, plastic, redrawLabel, resize } from '../three/kit'
import { look } from '../look'
import { loadDressing } from '../three/dressing'
import { createPeople, type Unit } from '../three/people'
import type { GameDef } from './types'

type Op = { k: '+' | '×' | '−' | '÷'; n: number }
type Row =
  | { z: number; kind: 'gate'; L: Op; R: Op; done?: boolean }
  | { z: number; kind: 'enemy'; n: number; done?: boolean; boss?: boolean }
  | { z: number; kind: 'blade' | 'pit' | 'log'; x: number; done?: boolean }

const PLAYER_Z = 3.2
const BIOMES = [
  { sky: '#8eb7ea', fog: 0xffe3c4, grass: '#3f8f3a', name: 'Meadow' },
  { sky: '#6a4a86', fog: 0xc48a6a, grass: '#3d6a38', name: 'Dusk siege' },
  { sky: '#d7e7f6', fog: 0xe7f1f8, grass: '#e8eef2', name: 'Snow pass' },
  { sky: '#4a2218', fog: 0xff8a3a, grass: '#5a3020', name: 'Ember road' },
]

function apply(o: Op, v: number) {
  if (o.k === '+') return v + o.n
  if (o.k === '×') return v * o.n
  if (o.k === '−') return Math.max(0, v - o.n)
  return Math.floor(v / Math.max(1, o.n))
}
const good = (lvl: number): Op => Math.random() < 0.45 ? { k: '×', n: Math.random() < 0.75 ? 2 : 3 } : { k: '+', n: 4 + ((Math.random() * (6 + lvl * 2)) | 0) }
const bad = (lvl: number, lucky: boolean): Op => {
  if (Math.random() < 0.5) return { k: '÷', n: 2 }
  return { k: '−', n: (lucky ? 3 : 6) + ((Math.random() * (lucky ? 6 : 12 + lvl * 2)) | 0) }
}

function formation(count: number, cx: number, cz: number, team: 'ally' | 'foe', pose: Unit['pose'] = 'run'): Unit[] {
  const n = Math.min(count, 160)
    const spread = 0.5
  const out: Unit[] = []
  for (let i = 0; i < n; i++) {
    const a = i * 2.399963
    const rad = spread * Math.sqrt(i)
    out.push({ x: cx + Math.cos(a) * rad * 1.1, z: cz + Math.sin(a) * rad * 0.5, phase: i * 0.4, team, pose })
  }
  return out
}

export const crowdGame: GameDef = {
  id: 'crowd',
  name: 'Crowd Run',
  theme: 'Castle Siege',
  tag: '3D',
  feat: true,
  accent: '#6ea8e8',
  leftLabel: 'Army',
  rightLabel: 'Level',
  tutorial: 'Drag left and right. Blue gates grow your army, red gates shrink it. Dodge blades, pits and logs, then break the castle.',
  mount(stage, api) {
    let lvl = store.get('lvl:crowd', 1)
    const perks = {
      army: store.get('perk:army', false),
      shield: store.get('perk:shield', false),
      lucky: store.get('perk:lucky', false),
    }
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const hud = document.createElement('div')
    hud.className = 'ready'
    const theme = look('crowd')
    const biome = {
      ...BIOMES[(lvl - 1) % BIOMES.length],
      sky: theme.crowd.sky,
      grass: theme.crowd.grass,
      fog: parseInt(theme.crowd.fog.slice(1), 16),
    }
    const stars = '★★★'.slice(0, store.get(`stars:crowd:${lvl}`, 0)).padEnd(3, '☆')
    hud.innerHTML = `<b>LEVEL ${lvl}</b><span>${biome.name} ${stars}</span><span>Drag to steer · blue grows, red hurts</span>`
    const shop = document.createElement('div')
    shop.className = 'shop'
    hud.append(shop)
    stage.append(hud)
    const cost = (id: string, price: number, label: string) =>
      `<button data-perk="${id}" ${perks[id as keyof typeof perks] ? 'disabled' : ''}>${perks[id as keyof typeof perks] ? 'Owned' : label + ' · ' + price}</button>`
    shop.innerHTML = cost('army', 80, '+5 start') + cost('shield', 120, 'Shield') + cost('lucky', 100, 'Lucky gates')

    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const scene = new THREE.Scene()
    scene.fog = new THREE.Fog(biome.fog, 14, 46)
    scene.background = new THREE.Color(biome.sky)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xd0e4ff, 0x6a8a48, 0.8))
    const sun = new THREE.DirectionalLight(0xfff3dd, 1.45)
    sun.position.set(6, 14, 8)
    scene.add(sun)
    scene.add(new THREE.AmbientLight(0xffffff, 0.28))
    const camera = new THREE.PerspectiveCamera(58, 1, 0.1, 90)
    camera.position.set(0, 5.1, 9.2)
    const present = createPresenter(renderer, scene, camera)

    const roadTex = bin.map(cobbleTexture())
    roadTex.repeat.set(1, 12)
    const road = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(4.8, 100)), bin.mat(new THREE.MeshStandardMaterial({ map: roadTex, roughness: 0.92 })))
    road.rotation.x = -Math.PI / 2
    road.position.set(0, 0, -30)
    scene.add(road)
    const grass = bin.map(grassTexture())
    const gmat = bin.mat(new THREE.MeshStandardMaterial({ map: grass, color: biome.grass, roughness: 1 }))
    ;[-1, 1].forEach((s) => {
      const m = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(16, 100)), gmat)
      m.rotation.x = -Math.PI / 2
      m.position.set(s * 9, -0.02, -30)
      scene.add(m)
    })

    const people = createPeople(scene, theme.crowd)
    const rows: Row[] = []
    let best = 10 + (perks.army ? 5 : 0)
    const cnt = 6 + Math.min(lvl, 10)
    for (let i = 0; i < cnt; i++) {
      const z = -9 - i * 12
      if (i > 0 && i % 4 === 0) {
        const kind = (['blade', 'pit', 'log'] as const)[i % 3]
        rows.push({ z, kind, x: (i % 2 ? 0.8 : -0.8) })
        continue
      }
      if (i > 1 && i % 3 === 2) {
        rows.push({ z, kind: 'enemy', n: Math.max(4, Math.floor(best * (0.28 + Math.random() * 0.15))) })
        continue
      }
      const pair: [Op, Op] = [good(lvl), Math.random() < 0.55 ? bad(lvl, perks.lucky) : good(lvl)]
      if (Math.random() < 0.5) pair.reverse()
      best = Math.max(apply(pair[0], best), apply(pair[1], best))
      rows.push({ z, kind: 'gate', L: pair[0], R: pair[1] })
    }
    const bossN = Math.max(8, Math.floor(best * 0.55))
    const endZ = -9 - cnt * 12 - 6
    rows.push({ z: endZ + 2, kind: 'enemy', n: bossN, boss: true })
    loadDressing(scene, endZ)

    const wood = plastic(bin, '#6b4423', 0.7)
    const post = bin.geo(new THREE.BoxGeometry(0.16, 2.4, 0.16))
    const beam = bin.geo(new THREE.BoxGeometry(2.05, 0.16, 0.16))
    const gates: { row: Row; group: THREE.Group }[] = []
    for (const row of rows) {
      if (row.kind !== 'gate') continue
      ;[row.L, row.R].forEach((op, side) => {
        const group = new THREE.Group()
        const goodOp = op.k === '+' || op.k === '×'
        const tex = bin.map(labelTexture(op.k + op.n, goodOp ? '#2563eb' : '#e11d48'))
        const mat = plastic(bin, '#ffffff', 0.4)
        mat.map = tex
        const bannerMesh = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(2.15, 1.45)), mat)
        bannerMesh.position.y = 1.3
        const a = new THREE.Mesh(post, wood)
        const b = new THREE.Mesh(post, wood)
        a.position.set(-0.92, 1.2, 0)
        b.position.set(0.92, 1.2, 0)
        const top = new THREE.Mesh(beam, wood)
        top.position.y = 2.4
        group.add(bannerMesh, a, b, top)
        group.position.x = side ? 1.15 : -1.15
        scene.add(group)
        gates.push({ row, group })
      })
    }
    const hazards: { row: Extract<Row, { kind: 'blade' | 'pit' | 'log' }>; obj: THREE.Object3D }[] = []
    for (const row of rows) {
      if (row.kind !== 'blade' && row.kind !== 'pit' && row.kind !== 'log') continue
      const obj = new THREE.Group()
      if (row.kind === 'blade') {
        const m = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(1.6, 0.08, 0.28)), plastic(bin, '#d7dde8', 0.25, 0.6))
        const m2 = m.clone()
        m2.rotation.y = Math.PI / 2
        obj.add(m, m2)
        obj.position.y = 0.7
      } else if (row.kind === 'pit') {
        const m = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(1.8, 0.05, 2.2)), bin.mat(new THREE.MeshStandardMaterial({ color: 0x120c08, roughness: 1 })))
        m.position.y = 0.03
        obj.add(m)
      } else {
        const m = new THREE.Mesh(bin.geo(new THREE.CylinderGeometry(0.35, 0.35, 1.6, 10)), plastic(bin, '#8a5a32', 0.7))
        m.rotation.z = Math.PI / 2
        m.position.y = 0.35
        obj.add(m)
      }
      obj.position.x = row.x
      scene.add(obj)
      hazards.push({ row, obj })
    }

    const castle = new THREE.Group()
    const stone = plastic(bin, '#d5cbb8', 0.75)
    const wall = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(4.4, 3.6, 1.4)), stone)
    wall.position.y = 1.8
    castle.add(wall)
    ;[-1, 1].forEach((s) => {
      const t = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(1.2, 4.8, 1.2)), stone)
      t.position.set(s * 2.2, 2.4, 0)
      const roof = new THREE.Mesh(bin.geo(new THREE.ConeGeometry(0.9, 1.2, 4)), plastic(bin, s < 0 ? theme.crowd.ally : theme.crowd.foe, 0.45))
      roof.position.set(s * 2.2, 5.1, 0)
      roof.rotation.y = Math.PI / 4
      castle.add(t, roof)
    })
    const signTex = bin.map(labelTexture(String(bossN), '#6e1c28', '#ffd23f'))
    const signMat = plastic(bin, '#fff', 0.4)
    signMat.map = signTex
    const sign = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(1.7, 0.85)), signMat)
    sign.position.set(0, 2.4, 0.8)
    castle.add(sign)
    scene.add(castle)

    const armyTex = bin.map(labelTexture(String(10 + (perks.army ? 5 : 0)), theme.crowd.ally))
    const armyMat = plastic(bin, '#fff', 0.35)
    armyMat.map = armyTex
    const armySign = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(1.3, 0.65)), armyMat)
    scene.add(armySign)

    let army = 10 + (perks.army ? 5 : 0)
    let dist = 0
    let steer = 0
    let target = 0
    let state: 'ready' | 'run' | 'end' = 'ready'
    let time = 0
    let shake = 0
    let drag = false
    let dragX = 0
    let dragSteer = 0
    let pose: Unit['pose'] = 'run'
    let poseT = 0
    let lastShown = army
    api.score(army)
    api.right(lvl)
    startMusic('crowd')

    shop.addEventListener('click', (e) => {
      const id = (e.target as HTMLElement).closest('button')?.getAttribute('data-perk')
      if (!id || state !== 'ready') return
      const price = id === 'army' ? 80 : id === 'shield' ? 120 : 100
      if (store.get('coins', 0) < price || store.get('perk:' + id, false)) return
      store.set('coins', store.get('coins', 0) - price)
      store.set('perk:' + id, true)
      sfx.play('clear')
      api.restart()
    })

    function hitObstacle(row: Extract<Row, { kind: 'blade' | 'pit' | 'log' }>) {
      const shield = perks.shield ? 0.5 : 1
      if (row.kind === 'blade' && Math.abs(steer - row.x) < 0.85) {
        const lost = Math.max(1, Math.ceil(army * 0.28 * shield))
        army = Math.max(0, army - lost)
        banner('−' + lost, '#ff8a9a')
        sfx.play('clash')
        shake = 0.35
      } else if (row.kind === 'pit' && Math.sign(steer) === Math.sign(row.x) && Math.abs(steer) > 0.35) {
        const lost = Math.max(1, Math.ceil(army * 0.22 * shield))
        army = Math.max(0, army - lost)
        banner('PIT −' + lost, '#ff8a9a')
        sfx.play('bad')
        shake = 0.3
      } else if (row.kind === 'log' && Math.abs(steer - Math.sin(time * 2) * 1.2) < 0.55) {
        const lost = Math.max(1, Math.ceil(4 * shield))
        army = Math.max(0, army - lost)
        banner('−' + lost, '#ff8a9a')
        sfx.play('crash')
        shake = 0.3
      }
      if (army <= 0) finish(false)
    }

    function finish(win: boolean) {
      if (state !== 'run') return
      state = 'end'
      pose = win ? 'cheer' : 'dead'
      setTimeout(() => {
        if (win) {
          const gained = army > bossN * 1.5 ? 3 : army > bossN * 1.15 ? 2 : 1
          saveStars('crowd', lvl, gained)
          store.set('lvl:crowd', Math.max(store.get('lvl:crowd', 1), lvl + 1))
          api.level(lvl, `Your army of ${army} broke a castle of ${bossN}.`, () => api.restart(), gained)
        } else api.over(lvl, army <= 0 ? 'Your army was wiped out.' : `${army} was not enough for ${bossN}.`)
      }, 650)
    }

    let raf = 0
    let last = performance.now()
    function frame(now: number) {
      const dt = Math.min(0.033, (now - last) / 1000 || 0)
      last = now
      time += dt
      steer += (target - steer) * Math.min(1, dt * 8)
      shake = Math.max(0, shake - dt)
      poseT = Math.max(0, poseT - dt)
      if (poseT === 0 && state === 'run') pose = 'run'
      if (state === 'run') dist += (8 + Math.min(lvl, 14) * 0.25) * dt
      roadTex.offset.y = dist * 0.08
      const sx = shake ? (Math.random() - 0.5) * shake * 0.45 : 0
      camera.position.set(sx, 5.05 + Math.sin(time * (state === 'run' ? 12 : 2)) * 0.04, 9.2)
      camera.lookAt(steer * 0.2, 1.05, -2)

      const units: Unit[] = formation(army, steer, PLAYER_Z, 'ally', pose)
      for (const row of rows) {
        const z = row.z + dist
        if ((row.kind === 'enemy') && !row.done && z < PLAYER_Z + 2 && z > -28) {
          units.push(...formation(row.n, 0, z, 'foe', row.boss && z > PLAYER_Z - 4 ? 'fight' : 'run').map((u) => ({ ...u, scale: row.boss ? 1.7 : 1 })))
        }
        if (!row.done && state === 'run' && z >= PLAYER_Z) {
          row.done = true
          if (row.kind === 'gate') {
            const op = steer < 0 ? row.L : row.R
            const next = Math.min(99999, apply(op, army))
            const up = next >= army
            army = next
            sfx.play(up ? 'gate' : 'bad')
            banner(op.k + String(op.n), up ? '#b6ff8a' : '#ff8a9a')
            shake = up ? 0.12 : 0.25
            if (army <= 0) finish(false)
          } else if (row.kind === 'enemy') {
            const loss = perks.shield ? Math.ceil(row.n * 0.65) : row.n
            army = Math.max(0, army - loss)
            pose = 'fight'
            poseT = 0.45
            sfx.play('clash')
            banner('−' + loss, '#ff8a9a')
            shake = 0.4
            if (row.boss) finish(army > 0)
            else if (army <= 0) finish(false)
          } else hitObstacle(row)
        }
      }
      people.sync(units, time)
      armySign.position.set(steer, 2.45, PLAYER_Z - 0.35)
      armySign.lookAt(camera.position)
      if ((army | 0) !== lastShown) {
        lastShown = army | 0
        redrawLabel(armyTex, String(Math.max(0, lastShown)), theme.crowd.ally)
        api.score(Math.max(0, army))
      }
      let gi = 0
      for (const row of rows) {
        if (row.kind !== 'gate') continue
        for (let s = 0; s < 2; s++) {
          const g = gates[gi++]
          if (!g) continue
          g.group.position.z = row.z + dist
          g.group.visible = !row.done && g.group.position.z < 8 && g.group.position.z > -36
        }
      }
      for (const h of hazards) {
        const z = h.row.z + dist
        h.obj.position.z = z
        h.obj.visible = !h.row.done && z < 8 && z > -36
        if (h.row.kind === 'blade') h.obj.rotation.y = time * 4
        if (h.row.kind === 'log') h.obj.position.x = Math.sin(time * 2) * 1.2
      }
      castle.position.set(0, 0, endZ + dist)
      castle.visible = endZ + dist > -40
      present.render(dt)
      raf = requestAnimationFrame(frame)
    }

    canvas.addEventListener('pointerdown', (e) => {
      drag = true
      dragX = e.clientX
      dragSteer = target
      if (state === 'ready') {
        state = 'run'
        hud.remove()
        shop.remove()
        sfx.play('gate')
      }
    })
    canvas.addEventListener('pointermove', (e) => {
      if (!drag) return
      const w = canvas.clientWidth || 1
      target = Math.max(-1.55, Math.min(1.55, dragSteer + ((e.clientX - dragX) / w) * 3.1))
    })
    const up = () => { drag = false }
    canvas.addEventListener('pointerup', up)
    canvas.addEventListener('pointercancel', up)
    const ro = new ResizeObserver(() => { resize(renderer, camera, stage); present.resize(stage.clientWidth, stage.clientHeight) })
    ro.observe(stage)
    resize(renderer, camera, stage)
    raf = requestAnimationFrame(frame)
    return {
      key(k: string) {
        if (k === 'ArrowLeft' || k === 'a') target = -1.2
        if (k === 'ArrowRight' || k === 'd') target = 1.2
        if (state === 'ready') { state = 'run'; hud.remove(); shop.remove() }
      },
      stop() {
        cancelAnimationFrame(raf)
        ro.disconnect()
        stopMusic()
        people.dispose()
        present.dispose()
        bin.dispose()
        renderer.dispose()
        renderer.forceContextLoss()
      },
    }
  },
}
