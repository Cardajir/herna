import * as THREE from 'three'
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js'
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js'
import { ShaderPass } from 'three/examples/jsm/postprocessing/ShaderPass.js'
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js'
import { effectiveQuality, noteFps } from '../meta'

const GradeShader = {
  uniforms: { tDiffuse: { value: null } },
  vertexShader: `
    varying vec2 vUv;
    void main() {
      vUv = uv;
      gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
    }`,
  fragmentShader: `
    uniform sampler2D tDiffuse;
    varying vec2 vUv;
    void main() {
      vec3 c = texture2D(tDiffuse, vUv).rgb;
      c = pow(max(c, 0.0), vec3(0.92));
      c = mix(c, c * vec3(1.06, 1.0, 0.9), 0.4);
      vec2 d = vUv - 0.5;
      float vig = smoothstep(0.85, 0.28, dot(d, d));
      c *= mix(0.62, 1.0, vig);
      gl_FragColor = vec4(c, 1.0);
    }`,
}

export function createPresenter(renderer: THREE.WebGLRenderer, scene: THREE.Scene, camera: THREE.Camera) {
  const tier = effectiveQuality()
  let composer: EffectComposer | null = null
  if (tier !== 'low') {
    composer = new EffectComposer(renderer)
    composer.addPass(new RenderPass(scene, camera))
    composer.addPass(new ShaderPass(GradeShader))
    if (tier === 'high') {
      composer.addPass(new UnrealBloomPass(new THREE.Vector2(256, 256), 0.06, 0.3, 0.95))
    }
  }
  let frames = 0
  let acc = 0
  let noted = false
  return {
    resize(w: number, h: number) {
      composer?.setSize(w, h)
    },
    render(dt: number) {
      frames++
      acc += dt
      if (!noted && frames >= 50 && acc > 0.4) {
        noted = true
        noteFps(frames / acc)
      }
      if (composer) composer.render()
      else renderer.render(scene, camera)
    },
    dispose() {
      composer?.dispose()
    },
  }
}
