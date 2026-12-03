import * as THREE from 'three'
import { sfx, startMusic, stopMusic } from '../audio'
import { look } from '../look'
import { Bin, glossyEnv, makeRenderer, plastic, resize } from '../three/kit'
import { createPresenter } from '../three/grade'
import type { GameDef } from './types'

export const birdieGame: GameDef = {
  id: 'birdie',
  name: 'Birdie',
  theme: 'Sunset Glide',
  tag: '3D',
  accent: '#3a2a86',
  leftLabel: 'Score',
  rightLabel: 'Best',
  tutorial: 'Tap to flap. Slip through the gaps between the pipes. Do not touch them or the ground.',
  mount(stage, api) {
    const canvas = document.createElement('canvas')
    canvas.className = 'glview'
    stage.append(canvas)
    const hint = document.createElement('div')
    hint.className = 'ready'
    hint.innerHTML = '<b>Tap to fly</b>'
    stage.append(hint)
    const bin = new Bin()
    const renderer = makeRenderer(canvas)
    const theme = look('birdie')
    const scene = new THREE.Scene()
    scene.background = new THREE.Color(theme.bird.sky)
    scene.fog = new THREE.Fog(theme.bird.fog, 18, 48)
    glossyEnv(renderer, scene, bin)
    scene.add(new THREE.HemisphereLight(0xffd0a8, 0x6a4a28, 0.9))
    const sunL = new THREE.DirectionalLight(0xfff0d0, 1.4)
    sunL.position.set(-4, 10, 6)
    scene.add(sunL)
    const camera = new THREE.PerspectiveCamera(52, 1, 0.1, 80)
    camera.position.set(0, 2.1, 8.2)
    camera.lookAt(0, 1.4, 0)
    const present = createPresenter(renderer, scene, camera)
    const sun = new THREE.Mesh(bin.geo(new THREE.SphereGeometry(1.1, 16, 12)), bin.mat(new THREE.MeshBasicMaterial({ color: 0xfff6d0 })))
    sun.position.set(4.5, 6.5, -6)
    scene.add(sun)
    const ground = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(40, 1.2, 8)), plastic(bin, theme.bird.ground, 0.8))
    ground.position.set(0, -1.3, 0)
    scene.add(ground)
    const grass = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(40, 0.25, 8)), plastic(bin, theme.bird.grass, 0.9))
    grass.position.set(0, -0.6, 0)
    scene.add(grass)
    const bird = new THREE.Group()
    const body = new THREE.Mesh(bin.geo(new THREE.SphereGeometry(0.38, 16, 12)), plastic(bin, theme.bird.body, 0.32))
    const belly = new THREE.Mesh(bin.geo(new THREE.SphereGeometry(0.24, 12, 10)), plastic(bin, theme.bird.belly, 0.4))
    belly.position.set(0, -0.08, 0.12)
    belly.scale.set(1, 0.7, 0.6)
    const beak = new THREE.Mesh(bin.geo(new THREE.ConeGeometry(0.1, 0.32, 6)), plastic(bin, theme.bird.beak, 0.35))
    beak.rotation.z = -Math.PI / 2
    beak.position.set(0.42, 0.02, 0)
    const eye = new THREE.Mesh(bin.geo(new THREE.SphereGeometry(0.08, 8, 8)), plastic(bin, '#1a1440', 0.3))
    eye.position.set(0.2, 0.12, 0.22)
    const wing = new THREE.Mesh(bin.geo(new THREE.BoxGeometry(0.36, 0.08, 0.22)), plastic(bin, theme.bird.wing, 0.4))
    wing.position.set(-0.05, 0, 0.2)
    const tail = new THREE.Mesh(bin.geo(new THREE.ConeGeometry(0.12, 0.36, 6)), plastic(bin, theme.bird.wing, 0.4))
    tail.rotation.z = Math.PI / 2
    tail.position.set(-0.48, 0.02, 0)
    bird.add(body, belly, beak, eye, wing, tail)
    bird.scale.setScalar(1.65)
    bird.position.set(-0.2, 2.6, 0)
    scene.add(bird)
    const pipeGeo = bin.geo(new THREE.CylinderGeometry(0.55, 0.62, 1, 12))
    const capGeo = bin.geo(new THREE.CylinderGeometry(0.72, 0.72, 0.28, 12))
    const pipeMat = plastic(bin, theme.bird.pipe, 0.35)
    type Pipe = { group: THREE.Group; gapY: number; scored: boolean }
    const pipes: Pipe[] = []
    let y = 2.2
    let v = 0
    let state: 'ready' | 'play' | 'dead' = 'ready'
    let score = 0
    let spawn = 0
    api.score(0)
    startMusic('play')
    function addPipe() {
      const group = new THREE.Group()
      const gapY = 1.2 + Math.random() * 2.4
      const top = new THREE.Mesh(pipeGeo, pipeMat)
      top.scale.y = 6
      top.position.y = gapY + 1.15 + 3
      const bot = new THREE.Mesh(pipeGeo, pipeMat)
      bot.scale.y = 6
      bot.position.y = gapY - 1.15 - 3
      const c1 = new THREE.Mesh(capGeo, pipeMat)
      c1.position.y = gapY + 1.05
      const c2 = new THREE.Mesh(capGeo, pipeMat)
      c2.position.y = gapY - 1.05
      group.add(top, bot, c1, c2)
      group.position.x = 8
      scene.add(group)
      pipes.push({ group, gapY, scored: false })
    }
    function flap() {
      if (state === 'dead') return
      if (state === 'ready') { state = 'play'; hint.remove() }
      v = 4.4
      sfx.play('flap')
    }
    function die() {
      if (state === 'dead') return
      state = 'dead'
      setTimeout(() => api.over(score, 'The bird hit a pipe.'), 450)
    }
    canvas.addEventListener('pointerdown', (e) => { e.preventDefault(); flap() })
    const ro = new ResizeObserver(() => { resize(renderer, camera, stage); present.resize(stage.clientWidth, stage.clientHeight) })
    ro.observe(stage)
    resize(renderer, camera, stage)
    let raf = 0
    let last = performance.now()
    const loop = (now: number) => {
      const dt = Math.min(0.033, (now - last) / 1000 || 0)
      last = now
      if (state === 'ready') bird.position.y = 2.2 + Math.sin(now / 300) * 0.15
      else {
        v -= 9.5 * dt
        y += v * dt
        bird.position.y = y
        bird.rotation.z = Math.max(-0.8, Math.min(0.9, v * 0.12))
        wing.rotation.z = Math.sin(now / 40) * 0.6
      }
      if (state === 'play') {
        spawn -= dt
        if (spawn <= 0) { spawn = 1.45; addPipe() }
        for (const p of pipes) {
          p.group.position.x -= 3.1 * dt
          if (!p.scored && p.group.position.x < bird.position.x) {
            p.scored = true
            score++
            api.score(score)
            sfx.play('pop')
          }
          const dx = Math.abs(p.group.position.x - bird.position.x)
          if (dx < 0.7 && (y > p.gapY + 0.85 || y < p.gapY - 0.85)) die()
        }
        if (y < 0.2 || y > 6.5) die()
      }
      for (let i = pipes.length - 1; i >= 0; i--) if (pipes[i].group.position.x < -10) {
        scene.remove(pipes[i].group)
        pipes.splice(i, 1)
      }
      present.render(dt)
      raf = requestAnimationFrame(loop)
    }
    raf = requestAnimationFrame(loop)
    return {
      key(k: string) { if (k === ' ' || k === 'ArrowUp' || k === 'w') flap() },
      stop() { cancelAnimationFrame(raf); ro.disconnect(); stopMusic(); present.dispose(); bin.dispose(); renderer.dispose(); renderer.forceContextLoss() },
    }
  },
}
