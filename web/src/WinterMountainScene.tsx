import { useEffect, useRef, useState } from 'react'
import * as THREE from 'three'
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js'

type ModelPlacement = {
  path: string
  fit: 'height' | 'width'
  size: number
  position: [number, number, number]
  rotation?: number
}

const placements: ModelPlacement[] = [
  {
    path: '/assets/models/environment/mountain_base.glb',
    fit: 'width',
    size: 8.1,
    position: [0, -0.28, 0],
  },
  {
    path: '/assets/models/environment/cozy_cabin.glb',
    fit: 'height',
    size: 1.55,
    position: [-2.45, 0.2, -1.25],
    rotation: 0.4,
  },
  {
    path: '/assets/models/environment/pine_tree.glb',
    fit: 'height',
    size: 2.35,
    position: [-3.15, -0.05, -1.2],
    rotation: -0.2,
  },
  {
    path: '/assets/models/environment/pine_tree.glb',
    fit: 'height',
    size: 2.05,
    position: [3.15, -0.05, -1.1],
    rotation: 0.5,
  },
  {
    path: '/assets/models/environment/pine_tree.glb',
    fit: 'height',
    size: 1.65,
    position: [-3.65, -0.05, 0.35],
    rotation: 0.15,
  },
  {
    path: '/assets/models/environment/pine_tree.glb',
    fit: 'height',
    size: 1.75,
    position: [3.65, -0.05, 0.4],
    rotation: -0.35,
  },
]

function addSnowmanPart(
  group: THREE.Group,
  geometry: THREE.BufferGeometry,
  material: THREE.Material,
  position: [number, number, number],
  scale?: [number, number, number],
): THREE.Mesh {
  const mesh = new THREE.Mesh(geometry, material)
  mesh.position.set(...position)
  if (scale) mesh.scale.set(...scale)
  mesh.castShadow = true
  mesh.receiveShadow = true
  group.add(mesh)
  return mesh
}

function addStick(
  group: THREE.Group,
  from: THREE.Vector3,
  to: THREE.Vector3,
  material: THREE.Material,
  radius: number,
): void {
  const direction = new THREE.Vector3().subVectors(to, from)
  const stick = new THREE.Mesh(
    new THREE.CylinderGeometry(radius * 0.72, radius, direction.length(), 10),
    material,
  )
  stick.position.copy(from).add(to).multiplyScalar(0.5)
  stick.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), direction.normalize())
  stick.castShadow = true
  group.add(stick)
}

function createSnowman(): THREE.Group {
  const snowman = new THREE.Group()
  const snow = new THREE.MeshPhysicalMaterial({
    color: 0xf8fcff,
    roughness: 0.72,
    clearcoat: 0.16,
  })
  const coal = new THREE.MeshPhysicalMaterial({
    color: 0x18202a,
    roughness: 0.28,
    clearcoat: 0.45,
  })
  const hat = new THREE.MeshPhysicalMaterial({
    color: 0xb72630,
    roughness: 0.34,
    clearcoat: 0.24,
  })
  const scarf = new THREE.MeshPhysicalMaterial({
    color: 0xc8323b,
    roughness: 0.38,
    clearcoat: 0.2,
  })
  const scarfStripe = new THREE.MeshStandardMaterial({ color: 0xfff3e7, roughness: 0.48 })
  const carrot = new THREE.MeshStandardMaterial({
    color: 0xe87528,
    roughness: 0.62,
  })
  const wood = new THREE.MeshStandardMaterial({ color: 0x63402d, roughness: 0.9 })
  const cheek = new THREE.MeshStandardMaterial({
    color: 0xf2a6a0,
    transparent: true,
    opacity: 0.8,
    roughness: 0.88,
  })

  addSnowmanPart(snowman, new THREE.SphereGeometry(0.76, 64, 48), snow, [0, 0.72, 0])
  addSnowmanPart(snowman, new THREE.SphereGeometry(0.57, 64, 48), snow, [0, 1.7, 0])
  addSnowmanPart(snowman, new THREE.SphereGeometry(0.41, 64, 48), snow, [0, 2.45, 0])

  const scarfRing = addSnowmanPart(
    snowman,
    new THREE.TorusGeometry(0.49, 0.105, 20, 96),
    scarf,
    [0, 2.07, 0],
  )
  scarfRing.rotation.x = Math.PI / 2
  const scarfTail = addSnowmanPart(
    snowman,
    new THREE.BoxGeometry(0.18, 0.72, 0.09),
    scarf,
    [0.31, 1.72, 0.43],
  )
  scarfTail.rotation.z = -0.16
  const scarfBand = addSnowmanPart(
    snowman,
    new THREE.BoxGeometry(0.185, 0.055, 0.014),
    scarfStripe,
    [0.31, 1.79, 0.482],
  )
  scarfBand.rotation.z = -0.16

  addSnowmanPart(
    snowman,
    new THREE.CylinderGeometry(0.43, 0.43, 0.13, 48),
    scarfStripe,
    [0, 2.8, 0],
  )
  addSnowmanPart(
    snowman,
    new THREE.ConeGeometry(0.34, 0.57, 48),
    hat,
    [0, 3.13, 0],
  )
  addSnowmanPart(
    snowman,
    new THREE.SphereGeometry(0.13, 32, 24),
    snow,
    [0.04, 3.44, 0],
  )

  for (const side of [-1, 1]) {
    addSnowmanPart(
      snowman,
      new THREE.SphereGeometry(0.055, 24, 20),
      coal,
      [side * 0.145, 2.52, 0.365],
    )
    addSnowmanPart(
      snowman,
      new THREE.SphereGeometry(0.105, 24, 20),
      cheek,
      [side * 0.27, 2.34, 0.3],
    )
    addSnowmanPart(
      snowman,
      new THREE.SphereGeometry(0.065, 24, 20),
      coal,
      [side * 0.12, 1.77, 0.55],
    )

    for (let index = 0; index < 3; index += 1) {
      const x = (index - 1) * 0.105
      const y = 2.23 - Math.abs(index - 1) * 0.055
      addSnowmanPart(snowman, new THREE.SphereGeometry(0.034, 16, 12), coal, [x, y, 0.37])
    }

    const shoulder = new THREE.Vector3(side * 0.48, 1.96, 0)
    const elbow = new THREE.Vector3(side * 0.9, 2.14, 0)
    const hand = new THREE.Vector3(side * 1.18, 2.23, 0)
    addStick(snowman, shoulder, hand, wood, 0.055)
    addStick(
      snowman,
      elbow,
      new THREE.Vector3(side * 0.95, 2.48, 0),
      wood,
      0.035,
    )
  }

  const nose = addSnowmanPart(
    snowman,
    new THREE.ConeGeometry(0.12, 0.48, 32),
    carrot,
    [0, 2.42, 0.43],
  )
  nose.rotation.x = Math.PI / 2
  snowman.position.set(0.65, 0.15, -0.72)
  snowman.rotation.y = -0.12
  return snowman
}

function createGift(
  color: number,
  ribbonColor: number,
  dimensions: [number, number, number],
  position: [number, number, number],
  rotation: number,
): THREE.Group {
  const [width, height, depth] = dimensions
  const gift = new THREE.Group()
  gift.position.set(...position)
  gift.rotation.y = rotation

  const wrapping = new THREE.MeshPhysicalMaterial({
    color,
    roughness: 0.34,
    clearcoat: 0.28,
    clearcoatRoughness: 0.38,
  })
  const ribbon = new THREE.MeshPhysicalMaterial({
    color: ribbonColor,
    roughness: 0.26,
    metalness: 0.28,
    clearcoat: 0.42,
  })

  addSnowmanPart(gift, new THREE.BoxGeometry(width, height, depth), wrapping, [0, height / 2, 0])
  addSnowmanPart(
    gift,
    new THREE.BoxGeometry(width * 1.06, height * 0.13, depth * 1.06),
    wrapping,
    [0, height * 0.92, 0],
  )
  addSnowmanPart(
    gift,
    new THREE.BoxGeometry(width * 0.13, height * 0.95, depth * 1.075),
    ribbon,
    [0, height / 2, 0],
  )
  addSnowmanPart(
    gift,
    new THREE.BoxGeometry(width * 1.075, height * 0.95, depth * 0.13),
    ribbon,
    [0, height / 2, 0],
  )

  const bowY = height * 0.99
  const bowLoopLeft = addSnowmanPart(
    gift,
    new THREE.TorusGeometry(width * 0.13, width * 0.035, 12, 32),
    ribbon,
    [-width * 0.13, bowY, 0],
  )
  bowLoopLeft.rotation.x = Math.PI / 2
  const bowLoopRight = addSnowmanPart(
    gift,
    new THREE.TorusGeometry(width * 0.13, width * 0.035, 12, 32),
    ribbon,
    [width * 0.13, bowY, 0],
  )
  bowLoopRight.rotation.x = Math.PI / 2
  addSnowmanPart(
    gift,
    new THREE.SphereGeometry(width * 0.07, 20, 16),
    ribbon,
    [0, bowY, 0],
  )
  return gift
}

function createSnowParticles(): THREE.Points {
  const count = 520
  const positions = new Float32Array(count * 3)

  for (let index = 0; index < count; index += 1) {
    positions[index * 3] = (Math.random() - 0.5) * 16
    positions[index * 3 + 1] = Math.random() * 8
    positions[index * 3 + 2] = (Math.random() - 0.5) * 12
  }

  const geometry = new THREE.BufferGeometry()
  geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3))

  const material = new THREE.PointsMaterial({
    color: 0xffffff,
    size: 0.055,
    transparent: true,
    opacity: 0.82,
    depthWrite: false,
    sizeAttenuation: true,
  })

  return new THREE.Points(geometry, material)
}

function fitModel(source: THREE.Object3D, placement: ModelPlacement): THREE.Group {
  const model = source.clone(true)
  const bounds = new THREE.Box3().setFromObject(model)
  const dimensions = bounds.getSize(new THREE.Vector3())
  const center = bounds.getCenter(new THREE.Vector3())
  const sourceSize = placement.fit === 'width'
    ? Math.max(dimensions.x, dimensions.z)
    : dimensions.y

  if (!Number.isFinite(sourceSize) || sourceSize <= 0) {
    throw new Error(`3D model has invalid dimensions: ${placement.path}`)
  }

  const scale = placement.size / sourceSize
  model.scale.setScalar(scale)
  model.position.set(-center.x * scale, -bounds.min.y * scale, -center.z * scale)
  model.traverse((object) => {
    if (object instanceof THREE.Mesh) {
      object.castShadow = true
      object.receiveShadow = true
    }
  })

  const instance = new THREE.Group()
  instance.position.set(...placement.position)
  instance.rotation.y = placement.rotation ?? 0
  instance.add(model)
  return instance
}

export default function WinterMountainScene({
  characterModel,
}: {
  characterModel: string
}) {
  const containerRef = useRef<HTMLDivElement>(null)
  const [sceneError, setSceneError] = useState('')

  useEffect(() => {
    const container = containerRef.current
    if (!container) return

    let disposed = false
    let animationFrame = 0
    let renderer: THREE.WebGLRenderer

    const scene = new THREE.Scene()
    scene.fog = new THREE.Fog(0xd7e9ef, 17, 34)

    const camera = new THREE.PerspectiveCamera(36, 1, 0.1, 80)
    camera.position.set(0, 5.1, 13.2)
    camera.lookAt(0, 1.15, 0)

    try {
      renderer = new THREE.WebGLRenderer({
        alpha: true,
        antialias: true,
        powerPreference: 'high-performance',
      })
    } catch (error) {
      console.error('Could not initialize the Gift Mountain WebGL scene.', error)
      setSceneError('3D graphics are unavailable in this browser.')
      return
    }

    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.75))
    renderer.shadowMap.enabled = true
    renderer.shadowMap.type = THREE.PCFSoftShadowMap
    renderer.outputColorSpace = THREE.SRGBColorSpace
    renderer.toneMapping = THREE.ACESFilmicToneMapping
    renderer.toneMappingExposure = 1.12
    container.replaceChildren(renderer.domElement)

    const resize = () => {
      const width = Math.max(container.clientWidth, 1)
      const height = Math.max(container.clientHeight, 1)
      camera.aspect = width / height
      camera.fov = width < height
        ? 44
        : (2 * Math.atan(Math.tan(THREE.MathUtils.degToRad(36) / 2) / camera.aspect) * 180) / Math.PI
      camera.updateProjectionMatrix()
      renderer.setSize(width, height, false)
    }

    resize()
    window.addEventListener('resize', resize)

    scene.add(new THREE.HemisphereLight(0xe8f7ff, 0x526372, 2.05))

    const sunlight = new THREE.DirectionalLight(0xfff0d7, 3.1)
    sunlight.position.set(-4.5, 9, 6)
    sunlight.castShadow = true
    sunlight.shadow.mapSize.set(2048, 2048)
    sunlight.shadow.camera.left = -8
    sunlight.shadow.camera.right = 8
    sunlight.shadow.camera.top = 8
    sunlight.shadow.camera.bottom = -6
    sunlight.shadow.bias = -0.00015
    scene.add(sunlight)

    const coolFill = new THREE.DirectionalLight(0xb9e3ff, 1.35)
    coolFill.position.set(5, 5, -4)
    scene.add(coolFill)

    const warmCabinLight = new THREE.PointLight(0xffbd70, 5, 5, 2)
    warmCabinLight.position.set(-2.4, 1.05, -0.85)
    scene.add(warmCabinLight)

    const ground = new THREE.Mesh(
      new THREE.CircleGeometry(10, 96),
      new THREE.MeshPhysicalMaterial({
        color: 0xe9f5f8,
        roughness: 0.92,
        clearcoat: 0.08,
      }),
    )
    ground.rotation.x = -Math.PI / 2
    ground.position.y = -0.62
    ground.receiveShadow = true
    scene.add(ground)

    const snowDrift = new THREE.Mesh(
      new THREE.SphereGeometry(1, 48, 32),
      new THREE.MeshPhysicalMaterial({
        color: 0xf3fbff,
        roughness: 0.82,
        clearcoat: 0.12,
      }),
    )
    snowDrift.scale.set(5.2, 0.52, 4.6)
    snowDrift.position.set(0, -0.48, 0)
    snowDrift.receiveShadow = true
    scene.add(snowDrift)

    const diorama = new THREE.Group()
    scene.add(diorama)
    diorama.add(createSnowman())
    diorama.add(createGift(0xb72d36, 0xe8c36d, [1.08, 0.78, 0.88], [-2.2, 0.02, 1.25], -0.2))
    diorama.add(createGift(0x287a68, 0xe6bf6b, [0.72, 0.94, 0.68], [-2.82, 0.02, 0.5], 0.32))
    diorama.add(createGift(0x2d6872, 0xc9433d, [0.92, 0.84, 0.78], [2.25, 0.02, 1.2], 0.3))
    diorama.add(createGift(0xc08a35, 0xf0dfb8, [0.66, 0.68, 0.64], [2.95, 0.02, 0.48], -0.25))

    const snow = createSnowParticles()
    scene.add(snow)
    const snowPositions = snow.geometry.getAttribute('position') as THREE.BufferAttribute
    const baseSnowHeights = Float32Array.from(snowPositions.array as ArrayLike<number>)

    const loader = new GLTFLoader()
    const modelCache = new Map<string, Promise<THREE.Object3D | null>>()
    let failedModelCount = 0

    const loadModel = (path: string): Promise<THREE.Object3D | null> => {
      const cached = modelCache.get(path)
      if (cached) return cached

      const pending = loader.loadAsync(path)
        .then((gltf) => gltf.scene)
        .catch((error: unknown) => {
          failedModelCount += 1
          console.error(`Could not load 3D Gift Mountain asset: ${path}`, error)
          return null
        })

      modelCache.set(path, pending)
      return pending
    }

    const characterPlacement: ModelPlacement = {
      path: characterModel,
      fit: 'height',
      size: 1.72,
      position: [-0.5, 0.12, 1.62],
      rotation: 0.12,
    }
    const allPlacements = [...placements, characterPlacement]

    void Promise.all(allPlacements.map(async (placement) => {
      const source = await loadModel(placement.path)
      if (!source || disposed) return

      try {
        diorama.add(fitModel(source, placement))
      } catch (error) {
        failedModelCount += 1
        console.error(`Could not place 3D Gift Mountain asset: ${placement.path}`, error)
      }
    })).then(() => {
      if (!disposed && failedModelCount > 0) {
        setSceneError('Some 3D scene assets could not be loaded.')
      }
    })

    const clock = new THREE.Clock()
    const render = () => {
      if (disposed) return
      animationFrame = window.requestAnimationFrame(render)

      const elapsed = clock.getElapsedTime()
      diorama.rotation.y = Math.sin(elapsed * 0.12) * 0.018

      for (let index = 0; index < snowPositions.count; index += 1) {
        const heightIndex = index * 3 + 1
        const nextY = baseSnowHeights[heightIndex] - ((elapsed * 0.34 + index * 0.17) % 8)
        snowPositions.setY(index, nextY < 0 ? nextY + 8 : nextY)
        snowPositions.setX(index, baseSnowHeights[index * 3] + Math.sin(elapsed * 0.45 + index) * 0.12)
      }
      snowPositions.needsUpdate = true
      renderer.render(scene, camera)
    }

    render()
    setSceneError('')

    return () => {
      disposed = true
      window.cancelAnimationFrame(animationFrame)
      window.removeEventListener('resize', resize)
      renderer.dispose()
      renderer.forceContextLoss()
      scene.traverse((object) => {
        if (!(object instanceof THREE.Mesh || object instanceof THREE.Points)) return
        object.geometry.dispose()
        const materials = Array.isArray(object.material) ? object.material : [object.material]
        materials.forEach((material) => material.dispose())
      })
      container.replaceChildren()
    }
  }, [characterModel])

  return (
    <div
      ref={containerRef}
      className="winter-scene"
      role="img"
      aria-label="Three-dimensional snowy Gift Mountain with a snowman, trees, cabin, presents, and your character"
    >
      {sceneError && <span className="winter-scene-error" role="status">{sceneError}</span>}
    </div>
  )
}
