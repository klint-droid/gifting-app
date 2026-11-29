import * as THREE from 'three'
import { WorldCatalog } from '../domain/catalog'
import type {
  CharacterCustomization,
  CharacterReaction,
  EnvironmentSettings,
  GiftItem,
} from '../domain/models'
import { LivingCharacterController } from './characterAnimator'
import { CharacterBuilder, type HeroRig } from './characterBuilder'
import { EnvironmentBuilder } from './environmentBuilder'
import { GiftMeshBuilder } from './giftBuilder'
import { ClayMaterialFactory } from './materials'
import { ConfettiBurstSystem, SnowfallSystem, SparkleSystem } from './particleEffects'

export interface SceneCallbacks {
  onCharacterClick?: () => void
  onGiftClick?: (gift: GiftItem) => void
}

export class WinterSceneEngine {
  private readonly container: HTMLDivElement
  private readonly renderer: THREE.WebGLRenderer
  private readonly scene = new THREE.Scene()
  private readonly camera = new THREE.PerspectiveCamera(38, 1, 0.1, 80)
  private readonly clock = new THREE.Clock()
  private readonly raycaster = new THREE.Raycaster()
  private readonly resizeObserver: ResizeObserver

  private readonly envGroup = new THREE.Group()
  private readonly charWrapper = new THREE.Group()
  private readonly giftsGroup = new THREE.Group()

  private readonly envBuilder = new EnvironmentBuilder()
  private readonly charBuilder = new CharacterBuilder()
  private readonly giftBuilder = new GiftMeshBuilder()
  private readonly charAnimator = new LivingCharacterController()

  private readonly snowfall: SnowfallSystem
  private readonly sparkles: SparkleSystem
  private readonly confetti: ConfettiBurstSystem

  private treeStars: THREE.Mesh[] = []
  private ridgeSnowman: THREE.Group | null = null
  private heroGroup: THREE.Group | null = null
  private heroRig: HeroRig | null = null
  private giftMeshes: THREE.Group[] = []

  private mode: 'landing' | 'world'
  private interactive: boolean
  private callbacks: SceneCallbacks

  private yaw: number
  private pitch = 0.22
  private distance: number
  private targetYaw: number
  private targetPitch = 0.22
  private targetDistance: number

  private dragging = false
  private moved = false
  private lastX = 0
  private lastY = 0
  private disposed = false
  private rafId = 0

  constructor(
    container: HTMLDivElement,
    options: { mode: 'landing' | 'world'; interactive: boolean; callbacks: SceneCallbacks },
  ) {
    this.container = container
    this.mode = options.mode
    this.interactive = options.interactive
    this.callbacks = options.callbacks

    this.yaw = this.mode === 'landing' ? -0.18 : 0.0
    this.distance = this.mode === 'landing' ? 6.6 : 6.45
    this.targetYaw = this.yaw
    this.targetDistance = this.distance

    this.renderer = new THREE.WebGLRenderer({
      alpha: true,
      antialias: true,
      powerPreference: 'high-performance',
    })
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2))
    this.renderer.outputColorSpace = THREE.SRGBColorSpace
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping
    this.renderer.toneMappingExposure = 1.06
    this.renderer.shadowMap.enabled = true
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap
    this.renderer.domElement.style.width = '100%'
    this.renderer.domElement.style.height = '100%'
    this.renderer.domElement.style.display = 'block'
    this.container.replaceChildren(this.renderer.domElement)

    this.setupLighting()
    this.scene.add(this.envGroup, this.charWrapper, this.giftsGroup)

    this.snowfall = new SnowfallSystem(this.scene)
    this.sparkles = new SparkleSystem(this.scene)
    this.confetti = new ConfettiBurstSystem(this.scene)

    this.resizeObserver = new ResizeObserver(() => this.handleResize())
    this.resizeObserver.observe(this.container)
    this.handleResize()

    this.bindPointerEvents()
    this.animate()
  }

  setCallbacks(callbacks: SceneCallbacks): void {
    this.callbacks = callbacks
  }

  syncWorld(
    character: CharacterCustomization,
    environment: EnvironmentSettings,
    gifts: readonly GiftItem[],
    giftUnlockAt?: string | null,
  ): void {
    const preset = WorldCatalog.environmentById(environment.environmentId)
    this.scene.background =
      this.mode === 'landing' ? null : ClayMaterialFactory.makeSkyTexture(preset.skyTopHex, preset.skyBottomHex)
    this.scene.fog = new THREE.FogExp2(preset.skyBottomHex, this.mode === 'landing' ? 0.015 : 0.028)
    this.snowfall.setIntensity(environment.snowIntensity ?? 0.7)

    const builtEnv = this.envBuilder.buildInto(this.envGroup, environment, preset, gifts.length)
    this.treeStars = builtEnv.treeStars
    this.ridgeSnowman = builtEnv.ridgeSnowman

    this.charWrapper.clear()
    const builtChar = this.charBuilder.build(character)
    this.heroGroup = builtChar.group
    this.heroRig = builtChar.rig
    this.heroGroup.position.set(0, 0.04, 1.68)
    this.heroGroup.scale.setScalar(1.22)
    this.charWrapper.add(this.heroGroup)

    this.giftMeshes = this.giftBuilder.populateGroup(this.giftsGroup, gifts, giftUnlockAt)
  }

  triggerReaction(reaction: CharacterReaction): void {
    if (reaction === 'idle') return
    this.charAnimator.triggerReaction(reaction)
    if (reaction === 'celebrate' || reaction === 'openGift' || reaction === 'jump') {
      this.confetti.spawn(this.charAnimator.getCurrentPosition())
    }
  }

  zoom(delta: number): void {
    this.targetDistance = Math.max(3.9, Math.min(9.4, this.targetDistance + delta))
  }

  resetCamera(): void {
    this.targetYaw = this.mode === 'landing' ? -0.18 : 0.0
    this.targetPitch = 0.22
    this.targetDistance = this.mode === 'landing' ? 6.6 : 6.45
  }

  dispose(): void {
    this.disposed = true
    window.cancelAnimationFrame(this.rafId)
    this.resizeObserver.disconnect()
    this.unbindPointerEvents()
    this.giftBuilder.disposeLabels()
    this.renderer.dispose()
    this.renderer.forceContextLoss()
    this.container.replaceChildren()
  }

  private setupLighting(): void {
    const hemi = new THREE.HemisphereLight(0xffffff, 0xc8e2f0, 1.38)
    hemi.position.set(0, 12, 0)
    this.scene.add(hemi)

    const sun = new THREE.DirectionalLight(0xfffaf0, 1.42)
    sun.position.set(5.5, 9.5, 6.5)
    sun.castShadow = true
    sun.shadow.mapSize.set(2048, 2048)
    sun.shadow.camera.left = -6.5
    sun.shadow.camera.right = 6.5
    sun.shadow.camera.top = 6.5
    sun.shadow.camera.bottom = -6.5
    sun.shadow.bias = -0.0008
    this.scene.add(sun)

    const fill = new THREE.DirectionalLight(0xe0f2fe, 0.6)
    fill.position.set(-5, 4, 5)
    this.scene.add(fill)
  }

  private handleResize = (): void => {
    const w = Math.max(this.container.clientWidth, 1)
    const h = Math.max(this.container.clientHeight, 1)
    this.camera.aspect = w / h
    this.camera.fov = w < h ? 46 : 38
    this.camera.updateProjectionMatrix()
    this.renderer.setSize(w, h, false)
  }

  private onPointerDown = (e: PointerEvent): void => {
    if (!this.interactive) return
    this.dragging = true
    this.moved = false
    this.lastX = e.clientX
    this.lastY = e.clientY
  }

  private onPointerMove = (e: PointerEvent): void => {
    if (!this.interactive || !this.dragging) return
    const dx = e.clientX - this.lastX
    const dy = e.clientY - this.lastY
    if (Math.hypot(dx, dy) > 4) this.moved = true
    this.lastX = e.clientX
    this.lastY = e.clientY
    this.targetYaw -= dx * 0.0075
    this.targetPitch = Math.max(0.08, Math.min(0.72, this.targetPitch + dy * 0.0055))
  }

  private onPointerUp = (e: PointerEvent): void => {
    if (!this.interactive) return
    const wasClick = this.dragging && !this.moved
    this.dragging = false
    if (!wasClick) return

    const rect = this.renderer.domElement.getBoundingClientRect()
    const ndc = new THREE.Vector2(
      ((e.clientX - rect.left) / rect.width) * 2 - 1,
      -((e.clientY - rect.top) / rect.height) * 2 + 1,
    )
    this.raycaster.setFromCamera(ndc, this.camera)

    for (const gm of this.giftMeshes) {
      if (this.raycaster.intersectObject(gm, true).length > 0) {
        this.confetti.spawn(gm.position.clone().add(new THREE.Vector3(0, 0.45, 0)))
        this.callbacks.onGiftClick?.(gm.userData.gift as GiftItem)
        return
      }
    }

    if (this.heroGroup && this.raycaster.intersectObject(this.heroGroup, true).length > 0) {
      this.charAnimator.triggerReaction('celebrate', 2.6)
      this.confetti.spawn(this.charAnimator.getCurrentPosition())
      this.callbacks.onCharacterClick?.()
    }
  }

  private onWheel = (e: WheelEvent): void => {
    if (!this.interactive) return
    e.preventDefault()
    this.zoom(e.deltaY * 0.0035)
  }

  private bindPointerEvents(): void {
    const dom = this.renderer.domElement
    dom.addEventListener('pointerdown', this.onPointerDown)
    window.addEventListener('pointermove', this.onPointerMove)
    window.addEventListener('pointerup', this.onPointerUp)
    dom.addEventListener('wheel', this.onWheel, { passive: false })
  }

  private unbindPointerEvents(): void {
    const dom = this.renderer.domElement
    dom.removeEventListener('pointerdown', this.onPointerDown)
    window.removeEventListener('pointermove', this.onPointerMove)
    window.removeEventListener('pointerup', this.onPointerUp)
    dom.removeEventListener('wheel', this.onWheel)
  }

  private animate = (): void => {
    if (this.disposed) return
    this.rafId = window.requestAnimationFrame(this.animate)

    const dt = Math.min(0.05, this.clock.getDelta())
    const elapsed = this.clock.elapsedTime

    if (this.mode === 'landing' && !this.dragging) {
      this.targetYaw = -0.18 + Math.sin(elapsed * 0.25) * 0.22
    }

    this.yaw += (this.targetYaw - this.yaw) * Math.min(1, dt * 10)
    this.pitch += (this.targetPitch - this.pitch) * Math.min(1, dt * 10)
    this.distance += (this.targetDistance - this.distance) * Math.min(1, dt * 10)

    const lookTarget = new THREE.Vector3(0, 0.95, 0.15)
    this.camera.position.set(
      lookTarget.x + Math.sin(this.yaw) * Math.cos(this.pitch) * this.distance,
      lookTarget.y + Math.sin(this.pitch) * this.distance,
      lookTarget.z + Math.cos(this.yaw) * Math.cos(this.pitch) * this.distance,
    )
    this.camera.lookAt(lookTarget)

    this.charAnimator.update(this.heroGroup, this.heroRig, dt, elapsed)

    if (this.ridgeSnowman?.userData.armR) {
      ;(this.ridgeSnowman.userData.armR as THREE.Group).rotation.z = Math.sin(elapsed * 2.2) * 0.12
      this.ridgeSnowman.rotation.z = Math.sin(elapsed * 1.4) * 0.025
    }

    this.treeStars.forEach((st, idx) => {
      st.rotation.y = elapsed * 0.8 + idx
      if (st.material instanceof THREE.MeshStandardMaterial) {
        st.material.emissiveIntensity = 0.36 + Math.sin(elapsed * 3.0 + idx) * 0.22
      }
    })

    for (const gm of this.giftMeshes) {
      const g = gm.userData.gift as GiftItem
      if (!g.isOpened) {
        gm.position.y =
          (gm.userData.baseY as number) + Math.abs(Math.sin(elapsed * 2.6 + (gm.userData.phase as number))) * 0.055
        if (gm.userData.halo) {
          const s = 0.95 + Math.sin(elapsed * 3.8 + (gm.userData.phase as number)) * 0.12
          ;(gm.userData.halo as THREE.Mesh).scale.setScalar(s)
        }
      }
    }

    this.snowfall.update(dt, elapsed)
    this.sparkles.update(dt, elapsed)
    this.confetti.update(dt)

    this.renderer.render(this.scene, this.camera)
  }
}
