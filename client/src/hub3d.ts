import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { Bin, glossyEnv, makeRenderer, plastic } from './three/kit'
import { look } from './look'
import { createPeople } from './three/people'

export function mountHub(host: HTMLElement) {
  const canvas = document.createElement('canvas')
  canvas.className = 'hub3d'
  host.prepend(canvas)
  const bin = new Bin()
  const renderer = makeRenderer(canvas, true)
  const scene = new THREE.Scene()
  scene.background = null
  renderer.setClearColor(0x000000, 0)
  glossyEnv(renderer, scene, bin)
  scene.add(new THREE.HemisphereLight(0xd0dcff, 0x1a1440, 0.9))
  const key = new THREE.DirectionalLight(0xfff6dd, 1.3)
  key.position.set(4, 8, 6)
  scene.add(key)
  const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 40)
  camera.position.set(0, 2.4, 7.5)
  camera.lookAt(0, 0.6, 0)
  const theme = look('crowd')
  const people = createPeople(scene, theme.crowd)
  const gem = new THREE.Mesh(bin.geo(new RoundedBoxGeometry(0.7, 0.7, 0.7, 2, 0.12)), plastic(bin, theme.pieces[1], 0.25))
  gem.position.set(-2.2, 0.5, 0)
  const tube = new THREE.Mesh(bin.geo(new THREE.CylinderGeometry(0.22, 0.26, 1.3, 12, 1, true)), bin.mat(new THREE.MeshPhysicalMaterial({ color: 0xffffff, transparent: true, opacity: 0.35, roughness: 0.05 })))
  tube.position.set(2.2, 0.8, 0)
  const liquid = new THREE.Mesh(bin.geo(new THREE.CylinderGeometry(0.16, 0.18, 0.7, 12)), plastic(bin, theme.pieces[3], 0.2))
  liquid.position.set(2.2, 0.5, 0)
  scene.add(gem, tube, liquid)
  const fit = () => {
    const w = host.clientWidth || 1
    const h = Math.min(host.clientHeight || 1, 280)
    canvas.style.height = h + 'px'
    camera.aspect = w / Math.max(1, h)
    camera.updateProjectionMatrix()
    renderer.setSize(w, h, false)
  }
  const ro = new ResizeObserver(fit)
  ro.observe(host)
  fit()
  let raf = 0
  let last = performance.now()
  const loop = (now: number) => {
    const dt = Math.min(0.05, (now - last) / 1000 || 0)
    last = now
    const t = now / 1000
    gem.rotation.y = t * 0.6
    gem.position.y = 0.55 + Math.sin(t * 2) * 0.08
    people.sync([
      { x: -0.4, z: 0.2, phase: 0, team: 'ally', pose: 'run' },
      { x: 0.15, z: 0.55, phase: 1, team: 'ally', pose: 'cheer' },
      { x: 0.6, z: 0.1, phase: 2, team: 'foe', pose: 'fight' },
    ], t)
    renderer.render(scene, camera)
    raf = requestAnimationFrame(loop)
  }
  raf = requestAnimationFrame(loop)
  return {
    stop() {
      cancelAnimationFrame(raf)
      ro.disconnect()
      people.dispose()
      bin.dispose()
      renderer.dispose()
      renderer.forceContextLoss()
      canvas.remove()
    },
  }
}
