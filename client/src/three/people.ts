import * as THREE from 'three'
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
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

const KEEP = new Set([
  'Knight_ArmLeft', 'Knight_ArmRight', 'Knight_Body', 'Knight_Head',
  'Knight_LegLeft', 'Knight_LegRight', '1H_Sword', 'Rectangle_Shield',
  'Knight_Helmet', 'Knight_Cape',
])
const RUN_FRAMES = 8

function bake(root: THREE.Object3D) {
  root.updateMatrixWorld(true)
  const parts: THREE.BufferGeometry[] = []
  const v = new THREE.Vector3()
  root.traverse((obj) => {
    const mesh = obj as THREE.Mesh
    if (!mesh.isMesh || !KEEP.has(mesh.name)) return
    const src = mesh.geometry
    const pos = src.getAttribute('position')
    const out = new Float32Array(pos.count * 3)
    for (let i = 0; i < pos.count; i++) {
      if ((mesh as THREE.SkinnedMesh).isSkinnedMesh) {
        v.fromBufferAttribute(pos, i)
        ;(mesh as THREE.SkinnedMesh).applyBoneTransform(i, v)
      } else {
        v.fromBufferAttribute(pos, i)
      }
      v.applyMatrix4(mesh.matrixWorld)
      out[i * 3] = v.x
      out[i * 3 + 1] = v.y
      out[i * 3 + 2] = v.z
    }
    const g = new THREE.BufferGeometry()
    g.setAttribute('position', new THREE.BufferAttribute(out, 3))
    const uv = src.getAttribute('uv')
    if (uv) g.setAttribute('uv', uv.clone())
    else g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(pos.count * 2), 2))
    if (src.index) g.setIndex(src.index.clone())
    const flat = g.index ? g.toNonIndexed() : g
    if (flat !== g) g.dispose()
    parts.push(flat)
  })
  const merged = mergeGeometries(parts, false)
  parts.forEach((p) => p.dispose())
  if (!merged) return null
  merged.computeVertexNormals()
  return merged
}

function pose(mixer: THREE.AnimationMixer, clip: THREE.AnimationClip, time: number) {
  mixer.stopAllAction()
  const action = mixer.clipAction(clip)
  action.reset().play()
  action.paused = true
  action.time = time
  mixer.update(0)
}

export function createPeople(scene: THREE.Scene, _colors: KnightColors) {
  const buckets = new Map<string, THREE.InstancedMesh>()
  const key = (team: string, mode: string, frame: number) => `${team}:${mode}:${frame}`
  const dummy = new THREE.Object3D()
  const counts = new Map<string, number>()
  const max = 160
  let ready = false
  const geos: THREE.BufferGeometry[] = []
  const mats: THREE.Material[] = []
  const shadowGeo = new THREE.PlaneGeometry(0.7, 0.4)
  shadowGeo.rotateX(-Math.PI / 2)
  const shadows = new THREE.InstancedMesh(
    shadowGeo,
    new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.35, depthWrite: false }),
    max * 2,
  )
  shadows.frustumCulled = false
  shadows.count = 0
  scene.add(shadows)

  const loader = new GLTFLoader()
  loader.load(import.meta.env.BASE_URL + 'models/knight.glb', (gltf) => {
    const clip = (name: string) => THREE.AnimationClip.findByName(gltf.animations, name)
    const mixer = new THREE.AnimationMixer(gltf.scene)
    const run = clip('Running_A')
    const fight = clip('1H_Melee_Attack_Chop')
    const cheer = clip('Cheer')
    const death = clip('Death_A')
    if (!run || !fight || !cheer || !death) return
    const frames: { mode: string; frame: number; geo: THREE.BufferGeometry }[] = []
    for (let i = 0; i < RUN_FRAMES; i++) {
      pose(mixer, run, (i / RUN_FRAMES) * run.duration)
      const geo = bake(gltf.scene)
      if (geo) frames.push({ mode: 'run', frame: i, geo })
    }
    pose(mixer, fight, fight.duration * 0.42)
    const fightGeo = bake(gltf.scene)
    if (fightGeo) frames.push({ mode: 'fight', frame: 0, geo: fightGeo })
    pose(mixer, cheer, cheer.duration * 0.45)
    const cheerGeo = bake(gltf.scene)
    if (cheerGeo) frames.push({ mode: 'cheer', frame: 0, geo: cheerGeo })
    pose(mixer, death, death.duration * 0.85)
    const deathGeo = bake(gltf.scene)
    if (deathGeo) frames.push({ mode: 'dead', frame: 0, geo: deathGeo })
    const base = frames[0]?.geo
    if (!base) return
    base.computeBoundingBox()
    const box = base.boundingBox!
    const height = Math.max(0.001, box.max.y - box.min.y)
    const scale = 1.35 / height
    const drop = -box.min.y
    for (const frame of frames) {
      frame.geo.translate(0, drop, 0)
      frame.geo.scale(scale, scale, scale)
      geos.push(frame.geo)
    }
    const source = gltf.scene.getObjectByName('Knight_Body') as THREE.Mesh | undefined
    const map = (source?.material as THREE.MeshStandardMaterial | undefined)?.map || null
    const allyMat = new THREE.MeshStandardMaterial({ map, color: 0xffffff, roughness: 0.62, metalness: 0.04 })
    const foeMat = new THREE.MeshStandardMaterial({ map, color: 0xffc8bc, roughness: 0.62, metalness: 0.04 })
    mats.push(allyMat, foeMat)
    for (const frame of frames) {
      for (const team of ['ally', 'foe'] as const) {
        const mesh = new THREE.InstancedMesh(frame.geo, team === 'ally' ? allyMat : foeMat, max)
        mesh.count = 0
        mesh.frustumCulled = false
        scene.add(mesh)
        buckets.set(key(team, frame.mode, frame.frame), mesh)
      }
    }
    ready = true
  })

  return {
    sync(units: Unit[], time: number) {
      if (!ready) return
      counts.clear()
      buckets.forEach((_, k) => counts.set(k, 0))
      const cap = Math.min(units.length, crowdCap())
      let shade = 0
      for (let i = 0; i < cap; i++) {
        const u = units[i]
        const far = u.z < -18
        const mode = u.pose === 'dead' ? 'dead' : u.pose && u.pose !== 'run' ? u.pose : 'run'
        const frame = mode === 'run' && !far ? Math.floor(time * 10 + u.phase) % RUN_FRAMES : 0
        let k = key(u.team, mode, frame)
        if (!buckets.has(k)) k = key(u.team, 'run', 0)
        const mesh = buckets.get(k)
        if (!mesh) continue
        const idx = counts.get(k) ?? 0
        if (idx >= max) continue
        counts.set(k, idx + 1)
        const s = (u.scale ?? 1) * (mode === 'dead' ? 0.92 : 1)
        dummy.position.set(u.x, mode === 'dead' ? 0.02 : 0, u.z)
        dummy.rotation.set(0, u.team === 'ally' ? Math.PI : 0, mode === 'dead' ? 0.4 : 0)
        dummy.scale.setScalar(s)
        dummy.updateMatrix()
        mesh.setMatrixAt(idx, dummy.matrix)
        if (mode !== 'dead') {
          dummy.position.y = 0.02
          dummy.rotation.set(0, 0, 0)
          dummy.scale.set(1.1, 1, 0.7)
          dummy.updateMatrix()
          shadows.setMatrixAt(shade++, dummy.matrix)
        }
      }
      buckets.forEach((mesh, k) => {
        mesh.count = counts.get(k) || 0
        mesh.instanceMatrix.needsUpdate = true
      })
      shadows.count = shade
      shadows.instanceMatrix.needsUpdate = true
    },
    dispose() {
      shadows.geometry.dispose()
      ;(shadows.material as THREE.Material).dispose()
      geos.forEach((g) => g.dispose())
      mats.forEach((m) => m.dispose())
    },
  }
}
