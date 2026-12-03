import * as THREE from 'three'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { pixelCap } from '../meta'

export class Bin {
  geos: THREE.BufferGeometry[] = []
  mats: THREE.Material[] = []
  tex: THREE.Texture[] = []
  targets: { dispose(): void }[] = []
  geo<T extends THREE.BufferGeometry>(g: T) {
    this.geos.push(g)
    return g
  }
  mat<T extends THREE.Material>(m: T) {
    this.mats.push(m)
    return m
  }
  map<T extends THREE.Texture>(t: T) {
    this.tex.push(t)
    return t
  }
  dispose() {
    this.geos.forEach((g) => g.dispose())
    this.mats.forEach((m) => m.dispose())
    this.tex.forEach((t) => t.dispose())
    this.targets.forEach((t) => t.dispose())
  }
}

export function makeRenderer(canvas: HTMLCanvasElement, alpha = false) {
  const renderer = new THREE.WebGLRenderer({
    canvas,
    antialias: true,
    alpha,
    powerPreference: 'high-performance',
  })
  renderer.outputColorSpace = THREE.SRGBColorSpace
  renderer.toneMapping = THREE.ACESFilmicToneMapping
  renderer.toneMappingExposure = 1.12
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, pixelCap()))
  return renderer
}

export function glossyEnv(renderer: THREE.WebGLRenderer, scene: THREE.Scene, bin: Bin) {
  const pmrem = new THREE.PMREMGenerator(renderer)
  const rt = pmrem.fromScene(new RoomEnvironment(), 0.04)
  scene.environment = rt.texture
  bin.targets.push(rt)
  pmrem.dispose()
}

export function plastic(bin: Bin, color: THREE.ColorRepresentation, rough = 0.34, metal = 0.06) {
  return bin.mat(new THREE.MeshStandardMaterial({
    color,
    roughness: rough,
    metalness: metal,
  }))
}

export function resize(renderer: THREE.WebGLRenderer, camera: THREE.PerspectiveCamera, el: HTMLElement) {
  const w = Math.max(1, el.clientWidth)
  const h = Math.max(1, el.clientHeight)
  camera.aspect = w / h
  camera.updateProjectionMatrix()
  renderer.setSize(w, h, false)
}

export function labelTexture(text: string, bg: string, fg = '#ffffff', w = 512, h = 256) {
  const c = document.createElement('canvas')
  c.width = w
  c.height = h
  const g = c.getContext('2d')!
  g.clearRect(0, 0, w, h)
  roundRect(g, 8, 16, w - 16, h - 32, 48)
  g.fillStyle = bg
  g.fill()
  g.lineWidth = 14
  g.strokeStyle = '#ffffff'
  g.stroke()
  g.font = '800 150px "Lilita One", system-ui'
  g.textAlign = 'center'
  g.textBaseline = 'middle'
  g.lineJoin = 'round'
  g.lineWidth = 18
  g.strokeStyle = '#1a1440'
  g.strokeText(text, w / 2, h / 2 + 6)
  g.fillStyle = fg
  g.fillText(text, w / 2, h / 2 + 6)
  const tex = new THREE.CanvasTexture(c)
  tex.colorSpace = THREE.SRGBColorSpace
  tex.anisotropy = 4
  return tex
}

export function redrawLabel(tex: THREE.CanvasTexture, text: string, bg: string, fg = '#ffffff') {
  const c = tex.image as HTMLCanvasElement
  const g = c.getContext('2d')!
  const w = c.width
  const h = c.height
  g.clearRect(0, 0, w, h)
  roundRect(g, 8, 16, w - 16, h - 32, 48)
  g.fillStyle = bg
  g.fill()
  g.lineWidth = 14
  g.strokeStyle = '#ffffff'
  g.stroke()
  g.font = '800 150px "Lilita One", system-ui'
  g.textAlign = 'center'
  g.textBaseline = 'middle'
  g.lineWidth = 18
  g.strokeStyle = '#1a1440'
  g.strokeText(text, w / 2, h / 2 + 6)
  g.fillStyle = fg
  g.fillText(text, w / 2, h / 2 + 6)
  tex.needsUpdate = true
}

function roundRect(g: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number) {
  g.beginPath()
  g.moveTo(x + r, y)
  g.arcTo(x + w, y, x + w, y + h, r)
  g.arcTo(x + w, y + h, x, y + h, r)
  g.arcTo(x, y + h, x, y, r)
  g.arcTo(x, y, x + w, y, r)
  g.closePath()
}

export function cobbleTexture() {
  const c = document.createElement('canvas')
  c.width = 256
  c.height = 512
  const g = c.getContext('2d')!
  g.fillStyle = '#8a8174'
  g.fillRect(0, 0, 256, 512)
  for (let y = 0; y < 512; y += 32) {
    const shift = (y / 32) % 2 ? 18 : 0
    for (let x = -40; x < 256; x += 46) {
      g.fillStyle = (x + y) % 90 < 40 ? '#9a9284' : '#7b7468'
      g.beginPath()
      g.roundRect(x + shift + 3, y + 3, 40, 26, 6)
      g.fill()
      g.strokeStyle = 'rgba(40,32,24,.35)'
      g.stroke()
    }
  }
  g.fillStyle = '#e7dfd2'
  g.fillRect(0, 0, 16, 512)
  g.fillRect(240, 0, 16, 512)
  g.fillStyle = '#6e675c'
  g.fillRect(16, 0, 6, 512)
  g.fillRect(234, 0, 6, 512)
  const tex = new THREE.CanvasTexture(c)
  tex.colorSpace = THREE.SRGBColorSpace
  tex.wrapS = tex.wrapT = THREE.RepeatWrapping
  tex.anisotropy = 8
  return tex
}

export function grassTexture() {
  const c = document.createElement('canvas')
  c.width = c.height = 128
  const g = c.getContext('2d')!
  g.fillStyle = '#3f8f3a'
  g.fillRect(0, 0, 128, 128)
  for (let i = 0; i < 80; i++) {
    g.fillStyle = i % 2 ? '#4ea24a' : '#2f7330'
    g.fillRect(Math.random() * 128, Math.random() * 128, 2, 6 + Math.random() * 6)
  }
  const tex = new THREE.CanvasTexture(c)
  tex.colorSpace = THREE.SRGBColorSpace
  tex.wrapS = tex.wrapT = THREE.RepeatWrapping
  tex.repeat.set(8, 8)
  return tex
}

export const RM = matchMedia('(prefers-reduced-motion: reduce)').matches
