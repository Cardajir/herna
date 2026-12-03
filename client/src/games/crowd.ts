import * as THREE from 'three'
import { sfx } from '../audio'
import { banner } from '../fx'
import { store } from '../storage'
import { Bin, cobbleTexture, grassTexture, glossyEnv, labelTexture, makeRenderer, plastic, redrawLabel, resize, RM } from '../three/kit'
import type { GameDef, HudApi } from './types'

type Op = { k: '+' | '×' | '−' | '÷'; n: number }
type Row =
  | { z: number; kind: 'gate'; L: Op; R: Op; done?: boolean }
  | { z: number; kind: 'enemy'; n: number; done?: boolean }

const MAX = 80
const PLAYER_Z = 3.2

function apply(o: Op, v: number) {
  if (o.k === '+') return v + o.n
  if (o.k === '×') return v * o.n
  if (o.k === '−') return Math.max(0, v - o.n)
  return Math.floor(v / Math.max(1, o.n))
}
const good = (lvl: number): Op =>
  Math.random() < 0.45 ? { k: '×', n: Math.random() < 0.75 ? 2 : 3 } : { k: '+', n: 5 + ((Math.random() * (8 + lvl * 3)) | 0) }
const bad = (lvl: number): Op =>
  Math.random() < 0.5 ? { k: '÷', n: 2 } : { k: '−', n: 5 + ((Math.random() * (10 + lvl * 4)) | 0) }

function buildLevel(lvl: number) {
  const rows: Row[] = []
  let best = 10
  const cnt = 5 + Math.min(lvl, 12)
  for (let i = 0; i < cnt; i++) {
    const z = -10 - i * 13
    if (i > 1 && i % 3 === 2) {
      const e = Math.max(3, Math.floor(best * (0.25 + Math.random() * 0.2)))
      rows.push({ z, kind: 'enemy', n: e })
      best = Math.max(0, best - e)
      continue
    }
    const pair: [Op, Op] = [good(lvl), Math.random() < 0.6 ? bad(lvl) : good(lvl)]
    if (Math.random() < 0.5) pair.reverse()
    best = Math.min(99999, Math.max(apply(pair[0], best), apply(pair[1], best)))
    rows.push({ z, kind: 'gate', L: pair[0], R: pair[1] })
  }
  const boss = Math.max(5, Math.floor(best * (0.5 + Math.min(lvl, 10) * 0.02)))
  const endZ = -10 - cnt * 13 - 8
  return { rows, boss, endZ }
}

interface Part {
  mesh: THREE.InstancedMesh
  local: (i: number, phase: number, root: THREE.Matrix4, out: THREE.Matrix4) => void
}

function makeCrowd(bin: Bin, scene: THREE.Scene, team: 'ally' | 'foe') {
  const ally = team === 'ally'
  const tunic = plastic(bin, ally ? '#3d6bff' : '#e11d48', 0.4, 0.05)
  const metal = plastic(bin, ally ? '#e7eef8' : '#b7c0cc', 0.28, 0.45)
  const cloth = plastic(bin, ally ? '#1d4ed8' : '#9f1239', 0.55, 0)
  const skin = plastic(bin, '#f0c7a4', 0.5, 0)
  const gold = plastic(bin, ally ? '#ffd56a' : '#fb923c', 0.35, 0.2)
  const dark = plastic(bin, ally ? '#142868' : '#4c0519', 0.45, 0.1)
  const wood = plastic(bin, '#c4b48a', 0.6, 0.05)
  const bootM = plastic(bin, '#3a2a1c', 0.6, 0.05)

  const torso = bin.geo(new THREE.CapsuleGeometry(0.16, 0.42, 4, 8))
  const limb = bin.geo(new THREE.CapsuleGeometry(0.075, 0.26, 3, 6))
  const boot = bin.geo(new THREE.SphereGeometry(0.09, 8, 6))
  const head = bin.geo(new THREE.SphereGeometry(0.15, 12, 10))
  const helm = bin.geo(new THREE.SphereGeometry(0.175, 12, 8, 0, Math.PI * 2, 0, Math.PI * 0.52))
  const plume = bin.geo(new THREE.ConeGeometry(0.055, 0.32, 6))
  const shield = bin.geo(new THREE.BoxGeometry(0.08, 0.42, 0.3))
  const cape = bin.geo(new THREE.BoxGeometry(0.06, 0.5, 0.32))
  const spear = bin.geo(new THREE.CylinderGeometry(0.02, 0.02, 1.15, 5))
  const tip = bin.geo(new THREE.ConeGeometry(0.05, 0.16, 5))
  const shadow = bin.geo(new THREE.PlaneGeometry(0.7, 0.42))
  shadow.rotateX(-Math.PI / 2)

  const T = new THREE.Matrix4()
  const R = new THREE.Matrix4()
  const S = new THREE.Matrix4()
  const tmp = new THREE.Matrix4()

  const at = (out: THREE.Matrix4, root: THREE.Matrix4, x: number, y: number, z: number, rx = 0, ry = 0, rz = 0, sx = 1, sy = 1, sz = 1) => {
    T.makeTranslation(x, y, z)
    R.makeRotationFromEuler(new THREE.Euler(rx, ry, rz))
    S.makeScale(sx, sy, sz)
    tmp.copy(T).multiply(R).multiply(S)
    out.copy(root).multiply(tmp)
  }

  const specs: { geo: THREE.BufferGeometry; mat: THREE.Material; local: Part['local'] }[] = [
    { geo: torso, mat: tunic, local: (i, ph, root, out) => at(out, root, 0, 0.95 + Math.abs(Math.sin(ph)) * 0.05, 0) },
    { geo: limb, mat: tunic, local: (i, ph, root, out) => at(out, root, -0.1, 0.62, 0, Math.sin(ph) * 0.7) },
    { geo: limb, mat: tunic, local: (i, ph, root, out) => at(out, root, 0.1, 0.62, 0, -Math.sin(ph) * 0.7) },
    { geo: boot, mat: bootM, local: (i, ph, root, out) => at(out, root, -0.1, 0.28, Math.sin(ph) * 0.16) },
    { geo: boot, mat: bootM, local: (i, ph, root, out) => at(out, root, 0.1, 0.28, -Math.sin(ph) * 0.16) },
    { geo: limb, mat: tunic, local: (i, ph, root, out) => at(out, root, -0.24, 1.02, 0, -Math.sin(ph) * 0.5, 0, 0.4) },
    { geo: limb, mat: tunic, local: (i, ph, root, out) => at(out, root, 0.24, 1.02, 0, Math.sin(ph) * 0.5, 0, -0.4) },
    { geo: head, mat: skin, local: (i, ph, root, out) => at(out, root, 0, 1.38, 0) },
    { geo: helm, mat: metal, local: (i, ph, root, out) => at(out, root, 0, 1.46, 0) },
    { geo: plume, mat: gold, local: (i, ph, root, out) => at(out, root, 0, 1.68, 0.04, 0.4, Math.sin(ph * 0.5) * 0.2) },
    { geo: shield, mat: dark, local: (i, ph, root, out) => at(out, root, -0.28, 0.95, 0.05, 0, 0.3) },
    { geo: cape, mat: cloth, local: (i, ph, root, out) => at(out, root, 0, 0.95, 0.16, 0.15 + Math.sin(ph) * 0.08) },
    { geo: spear, mat: wood, local: (i, ph, root, out) => at(out, root, 0.22, 1.15, 0.05, 0.15, 0, 0.1) },
    { geo: tip, mat: metal, local: (i, ph, root, out) => at(out, root, 0.26, 1.72, 0.02) },
  ]

  const parts: Part[] = specs.map((s) => {
    const mesh = new THREE.InstancedMesh(s.geo, s.mat, MAX)
    mesh.count = 0
    mesh.frustumCulled = false
    scene.add(mesh)
    return { mesh, local: s.local }
  })

  const shadeMat = bin.mat(new THREE.MeshBasicMaterial({
    color: 0x000000,
    transparent: true,
    opacity: 0.28,
    depthWrite: false,
  }))
  const shades = new THREE.InstancedMesh(shadow, shadeMat, MAX)
  shades.count = 0
  shades.frustumCulled = false
  scene.add(shades)

  const root = new THREE.Matrix4()
  const out = new THREE.Matrix4()
  const pos = new THREE.Vector3()
  const quat = new THREE.Quaternion()
  const scl = new THREE.Vector3()
  const yaw = ally ? Math.PI : 0

  return {
    parts,
    shades,
    sync(slots: { x: number; z: number }[], time: number, run: boolean) {
      const n = Math.min(slots.length, MAX)
      parts.forEach((p) => { p.mesh.count = n })
      shades.count = n
      for (let i = 0; i < n; i++) {
        const sl = slots[i]
        const phase = time * (run ? 9 : 2) + i * 0.7
        pos.set(sl.x, 0, sl.z)
        quat.setFromEuler(new THREE.Euler(0, yaw, 0))
        scl.set(0.78, 0.78, 0.78)
        root.compose(pos, quat, scl)
        for (const p of parts) {
          p.local(i, phase, root, out)
          p.mesh.setMatrixAt(i, out)
        }
        pos.y = 0.02
        scl.set(0.9, 1, 0.7)
        quat.identity()
        root.compose(pos, quat, scl)
        shades.setMatrixAt(i, root)
      }
      parts.forEach((p) => { p.mesh.instanceMatrix.needsUpdate = true })
      shades.instanceMatrix.needsUpdate = true
    },
  }
}

function formation(count: number, cx: number, cz: number) {
  const n = Math.min(count, MAX)
  const slots: { x: number; z: number }[] = []
  const spread = 0.34
  for (let i = 0; i < n; i++) {
    const a = i * 2.399963
    const rad = spread * Math.sqrt(i)
    slots.push({ x: cx + Math.cos(a) * rad * 1.15, z: cz + Math.sin(a) * rad * 0.55 })
  }
  return slots
}

function bannerMesh(bin: Bin, text: string, good: boolean) {
  const tex = bin.map(labelTexture(text, good ? '#2563eb' : '#e11d48'))
  const mat = plastic(bin, '#ffffff', 0.45, 0.02)
  mat.map = tex
  mat.emissive = new THREE.Color(good ? '#1d4ed8' : '#9f1239')
  mat.emissiveIntensity = 0.18
  const mesh = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(1.85, 1.35)), mat)
  return mesh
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
  mount(stage, api) {
    const lvl = store.get('lvl:crowd', 1)
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const ready = document.createElement('div')
    ready.className = 'ready'
    ready.innerHTML = `<b>LEVEL ${lvl}</b><span>Drag to steer your knights</span>`
    stage.append(ready)

    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const scene = new THREE.Scene()
    scene.fog = new THREE.Fog(0xffe3c4, 16, 48)
    scene.background = new THREE.Color(0x8eb7ea)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xc5dcff, 0x6a8a48, 0.85))
    const sun = new THREE.DirectionalLight(0xfff3dd, 1.55)
    sun.position.set(7, 16, 10)
    scene.add(sun)
    scene.add(new THREE.AmbientLight(0xffffff, 0.25))

    const camera = new THREE.PerspectiveCamera(58, 1, 0.1, 100)
    camera.position.set(0, 5.1, 9.4)

    const roadTex = bin.map(cobbleTexture())
    roadTex.repeat.set(1, 10)
    const road = new THREE.Mesh(
      bin.geo(new THREE.PlaneGeometry(4.6, 90)),
      bin.mat(new THREE.MeshStandardMaterial({ map: roadTex, roughness: 0.9, metalness: 0 })),
    )
    road.rotation.x = -Math.PI / 2
    road.position.set(0, 0, -28)
    scene.add(road)
    const grassTex = bin.map(grassTexture())
    const grassMat = bin.mat(new THREE.MeshStandardMaterial({ map: grassTex, roughness: 1 }))
    const grassL = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(18, 90)), grassMat)
    grassL.rotation.x = -Math.PI / 2
    grassL.position.set(-10, -0.02, -28)
    const grassR = grassL.clone()
    grassR.position.x = 10
    scene.add(grassL, grassR)

    const sky = document.createElement('canvas')
    sky.width = 8
    sky.height = 256
    const sg = sky.getContext('2d')!
    const grd = sg.createLinearGradient(0, 0, 0, 256)
    grd.addColorStop(0, '#6ea8e8')
    grd.addColorStop(0.45, '#f6c48a')
    grd.addColorStop(1, '#ffe7c4')
    sg.fillStyle = grd
    sg.fillRect(0, 0, 8, 256)
    const skyTex = bin.map(new THREE.CanvasTexture(sky))
    skyTex.colorSpace = THREE.SRGBColorSpace
    const dome = new THREE.Mesh(
      bin.geo(new THREE.SphereGeometry(70, 16, 12)),
      bin.mat(new THREE.MeshBasicMaterial({ map: skyTex, side: THREE.BackSide, depthWrite: false })),
    )
    scene.add(dome)
    const sunMesh = new THREE.Mesh(
      bin.geo(new THREE.SphereGeometry(3.2, 16, 12)),
      bin.mat(new THREE.MeshBasicMaterial({ color: 0xfff6d2 })),
    )
    sunMesh.position.set(12, 14, -30)
    scene.add(sunMesh)

    const torchGeo = bin.geo(new THREE.CylinderGeometry(0.06, 0.08, 1.3, 6))
    const flameGeo = bin.geo(new THREE.SphereGeometry(0.16, 8, 6))
    const wood = plastic(bin, '#5a3a22', 0.7)
    const flameMat = bin.mat(new THREE.MeshStandardMaterial({ color: 0xffb020, emissive: 0xff6a00, emissiveIntensity: 1.4, roughness: 0.4 }))
    const torches: THREE.Group[] = []
    for (let i = 0; i < 18; i++) {
      const g = new THREE.Group()
      const pole = new THREE.Mesh(torchGeo, wood)
      pole.position.y = 0.65
      const flame = new THREE.Mesh(flameGeo, flameMat)
      flame.position.y = 1.4
      g.add(pole, flame)
      g.position.set(i % 2 ? 2.7 : -2.7, 0, -i * 6)
      scene.add(g)
      torches.push(g)
      if (i % 2 === 1) {
        const flag = new THREE.Mesh(
          bin.geo(new THREE.PlaneGeometry(0.7, 0.45)),
          plastic(bin, i % 4 ? '#b42334' : '#2450d4', 0.5),
        )
        flag.position.set(0, 1.15, 0)
        g.add(flag)
      }
    }

    const allies = makeCrowd(bin, scene, 'ally')
    const foes = makeCrowd(bin, scene, 'foe')

    const level = buildLevel(lvl)
    const gateGroups: THREE.Group[] = []
    const woodMat = plastic(bin, '#6b4423', 0.65)
    const postGeo = bin.geo(new THREE.BoxGeometry(0.18, 2.5, 0.18))
    const beamGeo = bin.geo(new THREE.BoxGeometry(2.15, 0.18, 0.18))
    for (const row of level.rows) {
      if (row.kind !== 'gate') continue
      ;[row.L, row.R].forEach((op, side) => {
        const g = new THREE.Group()
        const goodOp = op.k === '+' || op.k === '×'
        const banner = bannerMesh(bin, op.k + op.n, goodOp)
        banner.position.y = 1.35
        const p1 = new THREE.Mesh(postGeo, woodMat)
        const p2 = new THREE.Mesh(postGeo, woodMat)
        p1.position.set(-0.95, 1.25, 0)
        p2.position.set(0.95, 1.25, 0)
        const beam = new THREE.Mesh(beamGeo, woodMat)
        beam.position.y = 2.45
        g.add(banner, p1, p2, beam)
        g.position.x = side ? 1.15 : -1.15
        scene.add(g)
        gateGroups.push(g)
        ;(g as THREE.Group & { row?: Row }).userData = { row, side }
      })
    }

    const castle = new THREE.Group()
    const stone = plastic(bin, '#cfc6b6', 0.72, 0.04)
    const stoneDark = plastic(bin, '#8d867a', 0.75, 0.04)
    const wall = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(4.2, 3.4, 1.3)), stone)
    wall.position.y = 1.7
    castle.add(wall)
    ;[-1, 1].forEach((s) => {
      const tower = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(1.25, 4.6, 1.25)), s < 0 ? stone : stoneDark)
      tower.position.set(s * 2.15, 2.3, 0)
      const roof = new THREE.Mesh(bin.geo(new THREE.ConeGeometry(0.95, 1.3, 4)), plastic(bin, s < 0 ? '#2450d4' : '#b42334', 0.45))
      roof.position.set(s * 2.15, 4.9, 0)
      roof.rotation.y = Math.PI / 4
      castle.add(tower, roof)
      const flagPole = new THREE.Mesh(bin.geo(new THREE.CylinderGeometry(0.03, 0.03, 0.9, 5)), woodMat)
      flagPole.position.set(s * 2.15, 5.8, 0)
      const flag = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(0.7, 0.4)), plastic(bin, s < 0 ? '#3d6bff' : '#e11d48', 0.5))
      flag.position.set(s * 2.15 + s * 0.35, 6.05, 0)
      flag.name = 'flag'
      castle.add(flagPole, flag)
    })
    for (let i = 0; i < 6; i++) {
      const mer = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(0.38, 0.4, 0.4)), stoneDark)
      mer.position.set(-1.5 + i * 0.6, 3.55, 0.55)
      castle.add(mer)
    }
    const gateHole = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(1.1, 1.5, 0.4)), bin.mat(new THREE.MeshStandardMaterial({ color: 0x1a120e, roughness: 1 })))
    gateHole.position.set(0, 0.75, 0.55)
    castle.add(gateHole)
    const bossTex = bin.map(labelTexture(String(level.boss), '#6e1c28', '#ffd23f'))
    const bossMat = plastic(bin, '#ffffff', 0.4)
    bossMat.map = bossTex
    const bossSign = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(1.8, 0.9)), bossMat)
    bossSign.position.set(0, 2.3, 0.72)
    castle.add(bossSign)
    scene.add(castle)

    const armyTex = bin.map(labelTexture('10', '#2450d8'))
    const armyMat = plastic(bin, '#ffffff', 0.35)
    armyMat.map = armyTex
    const armySign = new THREE.Mesh(bin.geo(new THREE.PlaneGeometry(1.5, 0.75)), armyMat)
    scene.add(armySign)

    let dist = 0
    let army = 10
    let shown = 10
    let steer = 0
    let target = 0
    let state: 'ready' | 'run' | 'end' = 'ready'
    let time = 0
    let shake = 0
    let dragging = false
    let dragX = 0
    let dragSteer = 0
    let lastArmy = 10
    api.score(army)
    api.right(lvl)

    const loopStop = { raf: 0 }
    let last = performance.now()

    function frame(now: number) {
      const dt = Math.min(0.033, (now - last) / 1000 || 0)
      last = now
      time += dt
      steer += (target - steer) * Math.min(1, dt * 8)
      shown += (army - shown) * Math.min(1, dt * 6)
      shake = Math.max(0, shake - dt)
      if (state === 'run') dist += (8.2 + Math.min(lvl, 12) * 0.28) * dt
      roadTex.offset.y = dist * 0.08

      const bob = state === 'run' && !RM ? Math.sin(time * 12) * 0.05 : 0
      const sx = shake && !RM ? (Math.random() - 0.5) * shake * 0.4 : 0
      camera.position.set(sx, 5.1 + bob, 9.4)
      camera.lookAt(steer * 0.25, 1.1, -2)

      allies.sync(formation(Math.round(shown), steer, PLAYER_Z), time, state === 'run')
      armySign.position.set(steer, 2.35, PLAYER_Z - 0.4)
      armySign.scale.setScalar(0.72)
      armySign.lookAt(camera.position)
      if ((shown | 0) !== lastArmy) {
        lastArmy = shown | 0
        redrawLabel(armyTex, String(lastArmy), '#2450d8')
        api.score(Math.max(0, army))
      }

      let foeDraw: { x: number; z: number }[] = []
      for (const row of level.rows) {
        const z = row.z + dist
        if (row.kind === 'enemy' && !row.done && z < PLAYER_Z + 1 && z > -30) {
          foeDraw = foeDraw.concat(formation(row.n, 0, z))
        }
        if (!row.done && z >= PLAYER_Z && state === 'run') {
          row.done = true
          if (row.kind === 'gate') {
            const op = steer < 0 ? row.L : row.R
            const next = Math.min(99999, apply(op, army))
            const up = next >= army
            army = next
            shake = up ? 0.15 : 0.28
            sfx.play(up ? 'gate' : 'bad')
            sfx.buzz(up ? 12 : 24)
            banner(op.k + op.n, up ? '#b6ff8a' : '#ff8a9a')
            if (army <= 0) { army = 0; finish(false) }
          } else {
            army = Math.max(0, army - row.n)
            shake = 0.4
            sfx.play('clash')
            sfx.buzz([12, 30, 18])
            banner('−' + row.n, '#ff8a9a')
            if (army <= 0) finish(false)
          }
        }
      }
      const ez = level.endZ + dist
      if (ez > -24 && ez < 8) foeDraw = foeDraw.concat(formation(Math.min(level.boss, 36), 0, ez + 2.2))
      foes.sync(foeDraw, time, false)

      let gi = 0
      for (const row of level.rows) {
        if (row.kind !== 'gate') continue
        const z = row.z + dist
        for (let s = 0; s < 2; s++) {
          const g = gateGroups[gi++]
          g.position.z = z
          g.visible = z < 10 && z > -40 && !row.done
        }
      }
      castle.position.set(0, 0, ez)
      castle.visible = ez > -40 && ez < 12
      castle.traverse((obj) => {
        if (obj.name === 'flag') obj.rotation.y = Math.sin(time * 4 + obj.position.x) * 0.4
      })
      if (state === 'run' && ez >= PLAYER_Z - 1) {
        const win = army > level.boss
        shake = 0.5
        finish(win)
      }
      torches.forEach((t, i) => {
        const z = (-i * 6 + dist % 108 + 108) % 108 - 90
        t.position.z = z
        const flame = t.children[1]
        flame.scale.setScalar(0.85 + Math.sin(time * 14 + i) * 0.2)
      })

      renderer.render(scene, camera)
      loopStop.raf = requestAnimationFrame(frame)
    }

    function finish(win: boolean) {
      if (state !== 'run') return
      state = 'end'
      setTimeout(() => {
        if (win) {
          store.set('lvl:crowd', lvl + 1)
          api.level(lvl, `Your knights (${army}) took a castle held by ${level.boss}.`, () => api.restart(), army > level.boss * 1.5 ? 3 : 2)
        } else {
          api.over(lvl, army <= 0 ? 'Your army was wiped out.' : `${army} wasn't enough to storm ${level.boss}.`)
        }
      }, 700)
    }

    function onDown(e: PointerEvent) {
      dragging = true
      dragX = e.clientX
      dragSteer = target
      if (state === 'ready') {
        state = 'run'
        ready.remove()
        sfx.play('gate')
        sfx.buzz(10)
      }
      canvas.setPointerCapture?.(e.pointerId)
    }
    function onMove(e: PointerEvent) {
      if (!dragging) return
      const w = canvas.clientWidth || 1
      target = Math.max(-1.55, Math.min(1.55, dragSteer + ((e.clientX - dragX) / (w * 0.34)) * 1.6))
    }
    function onUp() { dragging = false }

    canvas.addEventListener('pointerdown', onDown)
    canvas.addEventListener('pointermove', onMove)
    canvas.addEventListener('pointerup', onUp)
    canvas.addEventListener('pointercancel', onUp)

    const ro = new ResizeObserver(() => resize(renderer, camera, stage))
    ro.observe(stage)
    resize(renderer, camera, stage)
    loopStop.raf = requestAnimationFrame(frame)

    return {
      key(k: string) {
        if (k === 'ArrowLeft' || k === 'a') target = -1.2
        if (k === 'ArrowRight' || k === 'd') target = 1.2
        if (state === 'ready') { state = 'run'; ready.remove() }
      },
      stop() {
        cancelAnimationFrame(loopStop.raf)
        ro.disconnect()
        bin.dispose()
        renderer.dispose()
        renderer.forceContextLoss()
      },
    }
  },
}
