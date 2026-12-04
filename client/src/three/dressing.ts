import * as THREE from 'three'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'

const FILES = ['wall', 'torch', 'banner', 'pillar', 'barrel', 'rubble'] as const

export function loadDressing(scene: THREE.Scene, castleZ: number) {
  const loader = new GLTFLoader()
  const base = import.meta.env.BASE_URL + 'models/'
  const geos = new Map<string, { geo: THREE.BufferGeometry; mat: THREE.Material }[]>()
  let left = FILES.length
  const done = () => {
    if (--left > 0) return
    const place = (name: string, x: number, y: number, z: number, ry = 0, s = 1) => {
      const parts = geos.get(name)
      if (!parts) return
      const dummy = new THREE.Object3D()
      dummy.position.set(x, y, z)
      dummy.rotation.y = ry
      dummy.scale.setScalar(s)
      dummy.updateMatrix()
      for (const part of parts) {
        const mesh = part as unknown as { mesh: THREE.InstancedMesh; n: number }
        mesh.mesh.setMatrixAt(mesh.n, dummy.matrix)
        mesh.n++
        mesh.mesh.count = mesh.n
        mesh.mesh.instanceMatrix.needsUpdate = true
      }
    }
    for (let i = 0; i < 14; i++) {
      const z = 4 - i * 3.2
      place('wall', -3.15, 0, z, Math.PI / 2, 0.62)
      place('wall', 3.15, 0, z, -Math.PI / 2, 0.62)
      if (i % 2 === 0) {
        place('torch', -2.35, 1.15, z, 0, 0.7)
        place('torch', 2.35, 1.15, z, 0, 0.7)
      }
    }
    for (let i = 0; i < 6; i++) {
      place('barrel', -4.3, 0, -2 - i * 7, i, 0.55)
      place('rubble', 4.4, 0, -5 - i * 6.5, i * 0.4, 0.35)
    }
    place('pillar', -2.4, 0, castleZ + 1.2, 0, 0.85)
    place('pillar', 2.4, 0, castleZ + 1.2, 0, 0.85)
    place('wall', 0, 0, castleZ + 0.4, 0, 0.9)
    place('banner', -1.1, 0.2, castleZ + 1.5, 0, 0.7)
    place('banner', 1.1, 0.2, castleZ + 1.5, 0, 0.7)
    place('torch', -1.6, 1.4, castleZ + 1.6, 0, 0.9)
    place('torch', 1.6, 1.4, castleZ + 1.6, 0, 0.9)
  }
  for (const name of FILES) {
    loader.load(base + name + '.glb', (gltf) => {
      const parts: { geo: THREE.BufferGeometry; mat: THREE.Material; mesh: THREE.InstancedMesh; n: number }[] = []
      gltf.scene.updateMatrixWorld(true)
      gltf.scene.traverse((obj) => {
        const mesh = obj as THREE.Mesh
        if (!mesh.isMesh) return
        const geo = mesh.geometry.clone()
        geo.applyMatrix4(mesh.matrixWorld)
        const mat = (mesh.material as THREE.Material).clone()
        const inst = new THREE.InstancedMesh(geo, mat, 40)
        inst.count = 0
        inst.frustumCulled = false
        scene.add(inst)
        parts.push({ geo, mat, mesh: inst, n: 0 })
      })
      geos.set(name, parts)
      done()
    }, undefined, () => done())
  }
}
