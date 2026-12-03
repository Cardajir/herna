import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { sfx, startMusic, stopMusic } from '../audio'
import { banner } from '../fx'
import { look } from '../look'
import { Bin, glossyEnv, labelTexture, makeRenderer, plastic, resize } from '../three/kit'
import { createPresenter } from '../three/grade'
import type { GameDef } from './types'

const ICONS = ['♔', '⚔', '◆', '⚗', '🔑', '☾', '☀', '♥']

export const memoryGame: GameDef = {
  id: 'memory',
  name: 'Memory',
  theme: 'Relic Pairs',
  tag: '3D',
  low: true,
  unit: ' moves',
  accent: '#7a2d86',
  leftLabel: 'Moves',
  rightLabel: 'Best',
  tutorial: 'Flip two cards. Matching relics stay up. Find every pair in as few moves as you can.',
  mount(stage, api) {
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const theme = look('memory')
    const scene = new THREE.Scene()
    scene.background = new THREE.Color(theme.memory.sky)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xf0c8ff, 0x2a1038, 0.8))
    const key = new THREE.DirectionalLight(0xfff0ff, 1.3)
    key.position.set(3, 8, 6)
    scene.add(key)
    const camera = new THREE.PerspectiveCamera(40, 1, 0.1, 40)
    camera.position.set(0, 7.2, 7.4)
    camera.lookAt(0, 0, 0)
    const present = createPresenter(renderer, scene, camera)
    const table = new THREE.Mesh(bin.geo(new RoundedBoxGeometry(8.2, 0.3, 8.2, 3, 0.1)), plastic(bin, theme.memory.table, 0.55))
    table.position.y = -0.2
    scene.add(table)
    const deck = [...ICONS, ...ICONS]
    for (let i = deck.length - 1; i > 0; i--) {
      const j = (Math.random() * (i + 1)) | 0
      ;[deck[i], deck[j]] = [deck[j], deck[i]]
    }
    const faceGeo = bin.geo(new THREE.PlaneGeometry(1.25, 1.6))
    const backTex = bin.map(labelTexture('✦', theme.memory.back, theme.memory.star, 256, 320))
    const backMat = plastic(bin, '#ffffff', 0.35)
    backMat.map = backTex
    type Card = { mesh: THREE.Object3D; icon: string; open: boolean; matched: boolean }
    const cards: Card[] = deck.map((icon, i) => {
      const tex = bin.map(labelTexture(icon, '#fff4d8', theme.memory.ink, 256, 320))
      const frontMat = plastic(bin, '#ffffff', 0.3)
      frontMat.map = tex
      const group = new THREE.Group()
      const back = new THREE.Mesh(faceGeo, backMat)
      back.rotation.x = -Math.PI / 2
      back.position.y = 0.08
      const front = new THREE.Mesh(faceGeo, frontMat)
      front.rotation.x = Math.PI / 2
      front.position.y = -0.08
      const edge = new THREE.Mesh(bin.geo(new RoundedBoxGeometry(1.3, 0.08, 1.66, 2, 0.04)), plastic(bin, theme.memory.edge, 0.3))
      group.add(edge, back, front)
      const col = i % 4
      const row = (i / 4) | 0
      group.position.set((col - 1.5) * 1.7, 0.12, (row - 1.5) * 2)
      group.userData.i = i
      scene.add(group)
      return { mesh: group, icon, open: false, matched: false }
    })
    let first: Card | null = null
    let lock = false
    let moves = 0
    let done = 0
    let streak = 0
    api.score(0)
    startMusic('play')
    const ray = new THREE.Raycaster()
    const ndc = new THREE.Vector2()
    canvas.addEventListener('pointerdown', (e) => {
      if (lock) return
      const rect = canvas.getBoundingClientRect()
      ndc.x = ((e.clientX - rect.left) / rect.width) * 2 - 1
      ndc.y = -((e.clientY - rect.top) / rect.height) * 2 + 1
      ray.setFromCamera(ndc, camera)
      const hit = ray.intersectObjects(cards.map((c) => c.mesh))[0]
      if (!hit) return
      const card = cards[hit.object.userData.i as number]
      if (!card || card.open || card.matched) return
      card.open = true
      sfx.play('tap')
      if (!first) { first = card; return }
      moves++
      api.score(moves)
      const a = first
      first = null
      if (a.icon === card.icon) {
        streak++
        a.matched = card.matched = true
        sfx.play(streak > 1 ? 'combo' : 'clear')
        done += 2
        if (streak > 1) banner('COMBO ×' + streak)
        if (done === 16) setTimeout(() => api.over(moves, 'You found every pair.'), 400)
      } else {
        streak = 0
        lock = true
        sfx.play('bad')
        setTimeout(() => { a.open = card.open = false; lock = false }, 700)
      }
    })
    const ro = new ResizeObserver(() => { resize(renderer, camera, stage); present.resize(stage.clientWidth, stage.clientHeight) })
    ro.observe(stage)
    resize(renderer, camera, stage)
    let raf = 0
    let last = performance.now()
    const loop = (now: number) => {
      const dt = Math.min(0.05, (now - last) / 1000 || 0)
      last = now
      for (const c of cards) {
        const target = c.open || c.matched ? Math.PI : 0
        c.mesh.rotation.x += (target - c.mesh.rotation.x) * 0.2
        const s = c.matched ? 1.05 : 1
        c.mesh.scale.lerp(new THREE.Vector3(s, s, s), 0.2)
      }
      present.render(dt)
      raf = requestAnimationFrame(loop)
    }
    raf = requestAnimationFrame(loop)
    return { stop() { cancelAnimationFrame(raf); ro.disconnect(); stopMusic(); present.dispose(); bin.dispose(); renderer.dispose(); renderer.forceContextLoss() } }
  },
}
