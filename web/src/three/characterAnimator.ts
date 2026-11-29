import * as THREE from 'three'
import type { CharacterReaction } from '../domain/models'
import type { HeroRig } from './characterBuilder'

export class LivingCharacterController {
  private charX = 0
  private walkTargetX = 0
  private aiPhase: 'idle' | 'wave' | 'stroll' | 'hop' | 'look' = 'wave'
  private aiTimer = 2.4
  private blinkTimer = 2.8
  private activeReaction: CharacterReaction = 'idle'
  private reactionTimer = 0

  getCurrentPosition(): THREE.Vector3 {
    return new THREE.Vector3(this.charX, 1.1, 1.8)
  }

  triggerReaction(reaction: CharacterReaction, duration = 3.1): void {
    this.activeReaction = reaction
    this.reactionTimer = duration
  }

  update(heroGroup: THREE.Group | null, rig: HeroRig | null, dt: number, elapsed: number): void {
    if (!heroGroup || !rig) return

    this.blinkTimer -= dt
    let eyeScaleY = 1.15
    if (this.blinkTimer <= 0.14) {
      eyeScaleY = 0.08
      if (this.blinkTimer <= 0) this.blinkTimer = 2.2 + Math.random() * 2.4
    }
    rig.eyeL.scale.y = eyeScaleY
    rig.eyeR.scale.y = eyeScaleY

    let hopY = Math.abs(Math.sin(elapsed * 2.4)) * 0.035
    let bodyRotY = Math.sin(elapsed * 1.1) * 0.08
    let bodyTiltZ = 0
    let headRotY = Math.sin(elapsed * 1.4) * 0.14
    let headTiltZ = Math.sin(elapsed * 1.8) * 0.05
    let armLRotZ = 0
    let armRRotZ = 0
    let armLRotX = Math.sin(elapsed * 2.4) * 0.12
    let armRRotX = -Math.sin(elapsed * 2.4) * 0.12
    let legLRotX = 0
    let legRRotX = 0

    if (this.reactionTimer > 0) {
      this.reactionTimer -= dt
      if (this.activeReaction === 'wave') {
        armRRotZ = -2.15 + Math.sin(elapsed * 11) * 0.38
        headTiltZ = 0.12
        hopY = Math.abs(Math.sin(elapsed * 5)) * 0.07
      } else if (
        this.activeReaction === 'jump' ||
        this.activeReaction === 'celebrate' ||
        this.activeReaction === 'openGift'
      ) {
        hopY = Math.abs(Math.sin(elapsed * 7.5)) * 0.38
        armLRotZ = 2.1
        armRRotZ = -2.1
        bodyRotY = elapsed * 3.2
      } else if (this.activeReaction === 'dance') {
        bodyTiltZ = Math.sin(elapsed * 7.5) * 0.2
        bodyRotY = Math.sin(elapsed * 3.75) * 0.55
        hopY = Math.abs(Math.sin(elapsed * 7.5)) * 0.16
        armLRotZ = 1.4 + Math.sin(elapsed * 7.5) * 0.6
        armRRotZ = -1.4 + Math.cos(elapsed * 7.5) * 0.6
      } else if (this.activeReaction === 'shiver') {
        bodyTiltZ = Math.sin(elapsed * 28) * 0.06
        armLRotZ = -0.35
        armRRotZ = 0.35
      }
      if (this.reactionTimer <= 0) this.activeReaction = 'idle'
    } else {
      this.aiTimer -= dt
      if (this.aiTimer <= 0) {
        const choices: ('wave' | 'stroll' | 'hop' | 'look')[] = ['wave', 'stroll', 'hop', 'look']
        this.aiPhase = choices[Math.floor(Math.random() * choices.length)]
        if (this.aiPhase === 'stroll') {
          this.walkTargetX = (Math.random() - 0.5) * 1.35
          this.aiTimer = 3.0
        } else {
          this.aiTimer = 2.2
        }
      }

      if (this.aiPhase === 'wave') {
        armRRotZ = -2.05 + Math.sin(elapsed * 9.5) * 0.34
        headTiltZ = 0.1
        hopY = Math.abs(Math.sin(elapsed * 4.2)) * 0.055
      } else if (this.aiPhase === 'stroll') {
        const diff = this.walkTargetX - this.charX
        if (Math.abs(diff) > 0.04) {
          this.charX += Math.sign(diff) * Math.min(Math.abs(diff), dt * 0.68)
          bodyRotY = diff > 0 ? 0.38 : -0.38
          const stride = elapsed * 9.0
          hopY = Math.abs(Math.sin(stride)) * 0.075
          bodyTiltZ = Math.sin(stride) * 0.09
          legLRotX = Math.sin(stride) * 0.45
          legRRotX = -Math.sin(stride) * 0.45
          armLRotX = -Math.sin(stride) * 0.42
          armRRotX = Math.sin(stride) * 0.42
        } else {
          this.aiPhase = 'look'
        }
      } else if (this.aiPhase === 'hop') {
        const h = Math.abs(Math.sin(elapsed * 6.8))
        hopY = h * 0.24
        armLRotZ = h * 1.5
        armRRotZ = -h * 1.5
      } else {
        headRotY = Math.sin(elapsed * 1.8) * 0.32
        headTiltZ = Math.cos(elapsed * 1.5) * 0.09
      }
    }

    heroGroup.position.x = this.charX
    rig.mover.position.y = hopY
    rig.mover.rotation.y = bodyRotY
    rig.torsoGroup.rotation.z = bodyTiltZ
    rig.headGroup.rotation.y = headRotY
    rig.headGroup.rotation.z = headTiltZ
    rig.armL.rotation.z = armLRotZ
    rig.armR.rotation.z = armRRotZ
    rig.armL.rotation.x = armLRotX
    rig.armR.rotation.x = armRRotX
    rig.legL.position.z = 0.03 + Math.sin(legLRotX) * 0.1
    rig.legR.position.z = 0.03 + Math.sin(legRRotX) * 0.1
  }
}
