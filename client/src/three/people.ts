import * as THREE from 'three'
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js'
import type { KnightColors } from '../look'
import { crowdCap } from '../meta'

export interface Unit {
  x: number
  z: number
  phase: number
  team: 'ally' | 'foe'
  pose?: 'run' | 'fight' | 'cheer' | 'dead'
  scale?: number
}

const limbGeo = new THREE.CapsuleGeometry(0.07, 0.28, 3, 6)
const torsoGeo = new THREE.CapsuleGeometry(0.16, 0.36, 3, 8)
const headGeo = new THREE.SphereGeometry(0.13, 8, 6)
const helmGeo = new THREE.SphereGeometry(0.16, 8, 6, 0, Math.PI * 2, 0, Math.PI * 0.55)
const plumeGeo = new THREE.ConeGeometry(0.05, 0.28, 5)
const bootGeo = new THREE.SphereGeometry(0.08, 6, 5)
const shieldGeo = new THREE.BoxGeometry(0.07, 0.36, 0.26)
const spearGeo = new THREE.CylinderGeometry(0.018, 0.018, 1.05, 4)
const tipGeo = new THREE.ConeGeometry(0.045, 0.14, 4)

function paint(geo: THREE.BufferGeometry, color: THREE.Color) {
  const n = geo.getAttribute('position').count
  const arr = new Float32Array(n * 3)
  for (let i = 0; i < n; i++) {
    arr[i * 3] = color.r
    arr[i * 3 + 1] = color.g
    arr[i * 3 + 2] = color.b
  }
  geo.setAttribute('color', new THREE.BufferAttribute(arr, 3))
  return geo
}

function put(src: THREE.BufferGeometry, color: string, x: number, y: number, z: number, rx = 0, ry = 0, rz = 0) {
  const g = src.clone()
  g.applyMatrix4(new THREE.Matrix4().compose(
    new THREE.Vector3(x, y, z),
    new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz)),
    new THREE.Vector3(1, 1, 1),
  ))
  return paint(g, new THREE.Color(color))
}

function limb(swing: number, side: number, y: number, z: number, color: string) {
  const g = limbGeo.clone()
  const M = new THREE.Matrix4().makeTranslation(side, y, z)
  M.multiply(new THREE.Matrix4().makeRotationX(swing))
  M.multiply(new THREE.Matrix4().makeTranslation(0, -0.2, 0))
  g.applyMatrix4(M)
  return paint(g, new THREE.Color(color))
}

type Pose = { leg: number; arm: number; bob: number; lean: number }

const RUN: Pose[] = Array.from({ length: 8 }, (_, i) => {
  const s = Math.sin((i / 8) * Math.PI * 2)
  return { leg: s * 0.95, arm: -s * 0.75, bob: Math.abs(Math.cos((i / 8) * Math.PI * 2)) * 0.07, lean: 0.18 }
})

function character(team: 'ally' | 'foe', pose: Pose, mode: 'run' | 'fight' | 'cheer', colors: KnightColors) {
  const tunic = team === 'ally' ? colors.ally : colors.foe
  const metal = colors.metal
  const cloth = team === 'ally' ? colors.clothAlly : colors.clothFoe
  const plume = colors.plume
  const arm = mode === 'cheer' ? -2.2 : mode === 'fight' ? 1.15 : pose.arm
  const leg = mode === 'fight' ? 0.7 : pose.leg
  const lean = mode === 'fight' ? 0.55 : mode === 'cheer' ? -0.15 : pose.lean
  const parts = [
    put(torsoGeo, tunic, 0, 0.92 + pose.bob, 0, lean),
    limb(leg, -0.1, 0.62, 0, tunic),
    limb(-leg, 0.1, 0.62, 0, tunic),
    put(bootGeo, '#3a2a1c', -0.1, 0.22, Math.sin(leg) * 0.12),
    put(bootGeo, '#3a2a1c', 0.1, 0.22, Math.sin(-leg) * 0.12),
    limb(arm, -0.26, 1.05, 0, tunic),
    limb(-arm * 0.6, 0.26, 1.05, 0, tunic),
    put(headGeo, '#f0c7a4', 0, 1.32 + pose.bob, 0),
    put(helmGeo, metal, 0, 1.4 + pose.bob, 0),
    put(plumeGeo, plume, 0, 1.62 + pose.bob, -0.02, 0.5),
    put(shieldGeo, cloth, -0.3, 0.95, 0.06),
    put(spearGeo, '#cbb892', 0.28, 1.15, 0.08, 0.2),
    put(tipGeo, metal, 0.32, 1.7, 0.02),
  ]
  const merged = mergeGeometries(parts, false)!
  parts.forEach((p) => p.dispose())
  merged.computeVertexNormals()
  return merged
}

function impostor(team: 'ally' | 'foe', colors: KnightColors) {
  const tunic = team === 'ally' ? colors.ally : colors.foe
  const parts = [
    put(torsoGeo, tunic, 0, 0.9, 0),
    put(headGeo, '#f0c7a4', 0, 1.3, 0),
    put(helmGeo, colors.metal, 0, 1.38, 0),
  ]
  const merged = mergeGeometries(parts, false)!
  parts.forEach((p) => p.dispose())
  return merged
}

export function createPeople(scene: THREE.Scene, colors: KnightColors) {
  const mat = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.42, metalness: 0.08 })
  const max = 180
  const teams: ('ally' | 'foe')[] = ['ally', 'foe']
  const modes = ['run', 'fight', 'cheer'] as const
  const buckets = new Map<string, THREE.InstancedMesh>()
  const key = (team: string, mode: string, frame: number) => `${team}:${mode}:${frame}`

  for (const team of teams) {
    RUN.forEach((pose, frame) => {
      const mesh = new THREE.InstancedMesh(character(team, pose, 'run', colors), mat, max)
      mesh.count = 0
      mesh.frustumCulled = false
      mesh.castShadow = false
      scene.add(mesh)
      buckets.set(key(team, 'run', frame), mesh)
    })
    for (const mode of ['fight', 'cheer'] as const) {
      const mesh = new THREE.InstancedMesh(character(team, RUN[0], mode, colors), mat, max)
      mesh.count = 0
      mesh.frustumCulled = false
      scene.add(mesh)
      buckets.set(key(team, mode, 0), mesh)
    }
    const imp = new THREE.InstancedMesh(impostor(team, colors), mat, max)
    imp.count = 0
    imp.frustumCulled = false
    scene.add(imp)
    buckets.set(key(team, 'far', 0), imp)
  }

  const shadowGeo = new THREE.PlaneGeometry(0.55, 0.32)
  shadowGeo.rotateX(-Math.PI / 2)
  const shadows = new THREE.InstancedMesh(
    shadowGeo,
    new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.28, depthWrite: false }),
    max * 2,
  )
  shadows.frustumCulled = false
  scene.add(shadows)

  const dummy = new THREE.Object3D()
  const counts = new Map<string, number>()

  return {
    sync(units: Unit[], time: number) {
      counts.clear()
      buckets.forEach((_, k) => counts.set(k, 0))
      const cap = Math.min(units.length, crowdCap())
      let shade = 0
      for (let i = 0; i < cap; i++) {
        const u = units[i]
        if (u.pose === 'dead') continue
        const far = u.z < -16
        const mode = u.pose && u.pose !== 'run' ? u.pose : 'run'
        const frame = mode === 'run' && !far ? Math.floor(time * 12 + u.phase) % RUN.length : 0
        let k = far ? key(u.team, 'far', 0) : key(u.team, mode, frame)
        if (!buckets.has(k)) k = key(u.team, 'run', 0)
        const mesh = buckets.get(k)
        if (!mesh) continue
        const idx = counts.get(k) ?? 0
        if (idx >= max) continue
        counts.set(k, idx + 1)
        dummy.position.set(u.x, 0, u.z)
        dummy.rotation.set(0, u.team === 'ally' ? Math.PI : 0, 0)
        dummy.scale.setScalar(u.scale ?? 0.82)
        dummy.updateMatrix()
        mesh.setMatrixAt(idx, dummy.matrix)
        dummy.position.y = 0.02
        dummy.rotation.set(0, 0, 0)
        dummy.scale.set(1, 1, 0.8)
        dummy.updateMatrix()
        shadows.setMatrixAt(shade++, dummy.matrix)
      }
      buckets.forEach((mesh, k) => {
        mesh.count = counts.get(k) || 0
        mesh.instanceMatrix.needsUpdate = true
      })
      shadows.count = shade
      shadows.instanceMatrix.needsUpdate = true
    },
    dispose() {
      mat.dispose()
      shadows.geometry.dispose()
      ;(shadows.material as THREE.Material).dispose()
      buckets.forEach((m) => m.geometry.dispose())
    },
  }
}
