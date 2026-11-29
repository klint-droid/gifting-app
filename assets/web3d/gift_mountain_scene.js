/**
 * Gift Mountain — Smooth-Shaded Three.js PBR 3D World Engine
 *
 * Features:
 * - Soft vinyl/clay PBR shading (MeshStandardMaterial + PCFSoftShadowMap + ACESFilmicToneMapping)
 * - Frosty Winter Daylight & festive world themes matching the studio diorama aesthetic
 * - Articulated, autonomously moving & acting 3D characters (breathing, blinking, waving,
 *   playful snow stroll/waddle, hopping, dancing, celebrating)
 * - Modular 3D hats, pom-pom beanies, glasses, antlers, crowns, scarves & sweaters
 * - Multi-layer 3D falling snow, rising golden sparkles, twinkling tree garlands,
 *   chimney puffs, and celebratory confetti bursts
 * - Real-time 3D gift placement & raycast hit-testing (zero hardcoded gifts)
 */
(function () {
  if (window.GiftMountain3D) return;

  const instances = new Map();

  function makeCircleSprite(innerRgba, outerRgba) {
    const c = document.createElement('canvas');
    c.width = 64;
    c.height = 64;
    const ctx = c.getContext('2d');
    const g = ctx.createRadialGradient(32, 32, 2, 32, 32, 30);
    g.addColorStop(0, innerRgba);
    g.addColorStop(0.55, innerRgba);
    g.addColorStop(1, outerRgba);
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, 64, 64);
    const tex = new THREE.CanvasTexture(c);
    tex.needsUpdate = true;
    return tex;
  }

  function makeSkyTexture(topHex, bottomHex) {
    const c = document.createElement('canvas');
    c.width = 16;
    c.height = 256;
    const ctx = c.getContext('2d');
    const grad = ctx.createLinearGradient(0, 0, 0, 256);
    grad.addColorStop(0, topHex);
    grad.addColorStop(0.68, bottomHex);
    grad.addColorStop(1, '#F6FAFD');
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, 16, 256);
    const tex = new THREE.CanvasTexture(c);
    tex.colorSpace = THREE.SRGBColorSpace;
    return tex;
  }

  function clayMat(hexOrInt, opts) {
    const o = opts || {};
    return new THREE.MeshStandardMaterial({
      color: new THREE.Color(hexOrInt),
      roughness: o.roughness !== undefined ? o.roughness : 0.52,
      metalness: o.metalness !== undefined ? o.metalness : 0.04,
      emissive: o.emissive ? new THREE.Color(o.emissive) : new THREE.Color(0x000000),
      emissiveIntensity: o.emissiveIntensity !== undefined ? o.emissiveIntensity : 0.0,
      transparent: !!o.transparent,
      opacity: o.opacity !== undefined ? o.opacity : 1.0,
    });
  }

  function makeStarGeometry(outerR, innerR, depth) {
    const shape = new THREE.Shape();
    const pts = 5;
    for (let i = 0; i < pts * 2; i++) {
      const r = i % 2 === 0 ? outerR : innerR;
      const a = (i * Math.PI) / pts - Math.PI / 2;
      const x = Math.cos(a) * r;
      const y = -Math.sin(a) * r;
      if (i === 0) shape.moveTo(x, y);
      else shape.lineTo(x, y);
    }
    shape.closePath();
    const geo = new THREE.ExtrudeGeometry(shape, {
      depth: depth,
      bevelEnabled: true,
      bevelThickness: depth * 0.35,
      bevelSize: depth * 0.28,
      bevelSegments: 3,
    });
    geo.center();
    return geo;
  }

  function buildDecoratedTree(pineHex, glowHex, scale) {
    const g = new THREE.Group();
    const trunk = new THREE.Mesh(
      new THREE.CylinderGeometry(0.14, 0.19, 0.45, 16),
      clayMat('#6D4C3D', { roughness: 0.78 })
    );
    trunk.position.y = 0.22;
    trunk.castShadow = true;
    g.add(trunk);

    const foliageMat = clayMat(pineHex || '#4CA778', { roughness: 0.55 });
    const tiers = [
      { r: 0.78, h: 0.85, y: 0.72 },
      { r: 0.62, h: 0.78, y: 1.24 },
      { r: 0.44, h: 0.70, y: 1.72 },
    ];
    tiers.forEach((t) => {
      const cone = new THREE.Mesh(
        new THREE.ConeGeometry(t.r, t.h, 28),
        foliageMat
      );
      cone.position.y = t.y;
      cone.castShadow = true;
      cone.receiveShadow = true;
      g.add(cone);
    });

    // Golden spiral garland (like Image 1)
    const curvePts = [];
    const turns = 3.2;
    const steps = 48;
    for (let i = 0; i <= steps; i++) {
      const u = i / steps;
      const ang = u * Math.PI * 2 * turns;
      const rad = (1 - u * 0.76) * 0.74 + 0.06;
      const py = 0.42 + u * 1.42;
      curvePts.push(new THREE.Vector3(Math.cos(ang) * rad, py, Math.sin(ang) * rad));
    }
    const tubeGeo = new THREE.TubeGeometry(
      new THREE.CatmullRomCurve3(curvePts),
      44,
      0.024,
      8,
      false
    );
    const garland = new THREE.Mesh(
      tubeGeo,
      clayMat('#FACC15', {
        roughness: 0.28,
        metalness: 0.35,
        emissive: '#F59E0B',
        emissiveIntensity: 0.25,
      })
    );
    g.add(garland);

    // Colorful round ornaments
    const ornColors = ['#EF4444', '#FBBF24', '#38BDF8', '#EC4899', '#F97316'];
    const ornGeo = new THREE.SphereGeometry(0.068, 16, 14);
    for (let i = 0; i < 11; i++) {
      const u = (i + 0.5) / 11.5;
      const ang = i * 2.15;
      const rad = (1 - u * 0.72) * 0.72 + 0.05;
      const py = 0.46 + u * 1.32;
      const orn = new THREE.Mesh(
        ornGeo,
        clayMat(ornColors[i % ornColors.length], {
          roughness: 0.22,
          metalness: 0.25,
          emissive: ornColors[i % ornColors.length],
          emissiveIntensity: 0.12,
        })
      );
      orn.position.set(Math.cos(ang) * rad, py, Math.sin(ang) * rad);
      g.add(orn);
    }

    // Candy canes tucked into the pine branches (matching diorama aesthetic)
    const caneRedMat = clayMat('#EF4444', { roughness: 0.32 });
    const caneWhiteMat = clayMat('#FFFFFF', { roughness: 0.32 });
    for (let c = 0; c < 4; c++) {
      const caneGroup = new THREE.Group();
      const stem = new THREE.Mesh(
        new THREE.CylinderGeometry(0.022, 0.022, 0.22, 10),
        caneWhiteMat
      );
      caneGroup.add(stem);
      for (let s = -1; s <= 1; s++) {
        const stripe = new THREE.Mesh(
          new THREE.CylinderGeometry(0.024, 0.024, 0.038, 10),
          caneRedMat
        );
        stripe.position.y = s * 0.062;
        caneGroup.add(stripe);
      }
      const hook = new THREE.Mesh(
        new THREE.TorusGeometry(0.042, 0.022, 8, 14, Math.PI),
        caneRedMat
      );
      hook.position.set(0.042, 0.11, 0);
      caneGroup.add(hook);

      const u = 0.22 + c * 0.18;
      const ang = c * 1.65 + 0.5;
      const rad = (1 - u * 0.72) * 0.72 + 0.06;
      caneGroup.position.set(Math.cos(ang) * rad, 0.48 + u * 1.25, Math.sin(ang) * rad);
      caneGroup.rotation.y = -ang;
      caneGroup.rotation.z = 0.15;
      g.add(caneGroup);
    }

    // Glowing 3D Star topper
    const star = new THREE.Mesh(
      makeStarGeometry(0.20, 0.09, 0.07),
      clayMat(glowHex || '#FACC15', {
        roughness: 0.25,
        metalness: 0.35,
        emissive: glowHex || '#F59E0B',
        emissiveIntensity: 0.42,
      })
    );
    star.position.y = 2.18;
    g.add(star);
    g.userData.star = star;

    g.scale.setScalar(scale || 1.0);
    return g;
  }

  function buildCozyCabin() {
    const cabin = new THREE.Group();
    const walls = new THREE.Mesh(
      new THREE.BoxGeometry(1.08, 0.82, 0.96),
      clayMat('#8C6D53', { roughness: 0.68 })
    );
    walls.position.y = 0.41;
    walls.castShadow = true;
    walls.receiveShadow = true;
    cabin.add(walls);

    // Thick snowy roof
    const roof = new THREE.Mesh(
      new THREE.ConeGeometry(0.92, 0.68, 4),
      clayMat('#FFFFFF', { roughness: 0.45 })
    );
    roof.position.y = 1.12;
    roof.rotation.y = Math.PI / 4;
    roof.castShadow = true;
    cabin.add(roof);

    // Warm glowing windows (like Image 2)
    const winMat = clayMat('#FEF3C7', {
      roughness: 0.2,
      emissive: '#FDE68A',
      emissiveIntensity: 0.85,
    });
    [-0.24, 0.24].forEach((wx) => {
      const win = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.24, 0.05), winMat);
      win.position.set(wx, 0.44, 0.48);
      cabin.add(win);
    });

    // Chimney
    const chim = new THREE.Mesh(
      new THREE.BoxGeometry(0.18, 0.38, 0.18),
      clayMat('#7C5844', { roughness: 0.72 })
    );
    chim.position.set(0.28, 1.24, -0.16);
    cabin.add(chim);

    return cabin;
  }

  function buildRidgeSnowman() {
    const sm = new THREE.Group();
    const snowMat = clayMat('#FFFFFF', { roughness: 0.42 });

    const b1 = new THREE.Mesh(new THREE.SphereGeometry(0.56, 32, 26), snowMat);
    b1.position.y = 0.46;
    b1.scale.set(1.06, 0.92, 1.06);
    b1.castShadow = true;
    b1.receiveShadow = true;
    sm.add(b1);

    const b2 = new THREE.Mesh(new THREE.SphereGeometry(0.44, 32, 26), snowMat);
    b2.position.y = 1.14;
    b2.scale.set(1.04, 0.94, 1.04);
    b2.castShadow = true;
    sm.add(b2);

    const head = new THREE.Mesh(new THREE.SphereGeometry(0.38, 32, 26), snowMat);
    head.position.y = 1.76;
    head.castShadow = true;
    sm.add(head);

    // Glossy eyes & rosy cheeks & carrot nose (matching Image 2!)
    const coalMat = clayMat('#1E293B', { roughness: 0.22 });
    [-0.12, 0.12].forEach((ex) => {
      const eye = new THREE.Mesh(new THREE.SphereGeometry(0.045, 16, 14), coalMat);
      eye.position.set(ex, 1.82, 0.34);
      sm.add(eye);
    });

    const cheekMat = clayMat('#FDA4AF', { roughness: 0.55 });
    [-0.22, 0.22].forEach((cx) => {
      const ch = new THREE.Mesh(new THREE.SphereGeometry(0.065, 14, 12), cheekMat);
      ch.scale.set(1.15, 0.8, 0.5);
      ch.position.set(cx, 1.72, 0.32);
      sm.add(ch);
    });

    const nose = new THREE.Mesh(
      new THREE.ConeGeometry(0.058, 0.24, 16),
      clayMat('#F97316', { roughness: 0.4 })
    );
    nose.rotation.x = Math.PI / 2;
    nose.position.set(0, 1.75, 0.44);
    sm.add(nose);

    // Smile & torso buttons
    [-0.08, -0.03, 0.03, 0.08].forEach((sx, idx) => {
      const dot = new THREE.Mesh(new THREE.SphereGeometry(0.022, 10, 10), coalMat);
      dot.position.set(sx, 1.64 + (idx === 0 || idx === 3 ? 0.022 : 0), 0.36);
      sm.add(dot);
    });
    [1.22, 1.06].forEach((by) => {
      const btn = new THREE.Mesh(new THREE.SphereGeometry(0.042, 12, 12), coalMat);
      btn.position.set(-0.08, by, 0.41);
      sm.add(btn);
      const btn2 = new THREE.Mesh(new THREE.SphereGeometry(0.042, 12, 12), coalMat);
      btn2.position.set(0.08, by, 0.41);
      sm.add(btn2);
    });

    // Red wrapped scarf (like Image 2)
    const scarfMat = clayMat('#DC2626', { roughness: 0.48 });
    const scarfRing = new THREE.Mesh(
      new THREE.TorusGeometry(0.36, 0.085, 16, 28),
      scarfMat
    );
    scarfRing.rotation.x = Math.PI / 2;
    scarfRing.position.y = 1.44;
    sm.add(scarfRing);

    const scarfTail = new THREE.Mesh(
      new THREE.BoxGeometry(0.13, 0.46, 0.07),
      scarfMat
    );
    scarfTail.position.set(0.18, 1.20, 0.38);
    scarfTail.rotation.z = -0.14;
    sm.add(scarfTail);

    // Red Santa hat on Snowman (like Image 2)
    const brim = new THREE.Mesh(
      new THREE.TorusGeometry(0.34, 0.07, 14, 28),
      snowMat
    );
    brim.rotation.x = Math.PI / 2;
    brim.position.y = 2.04;
    sm.add(brim);

    const hatCone = new THREE.Mesh(
      new THREE.ConeGeometry(0.33, 0.56, 24),
      scarfMat
    );
    hatCone.position.y = 2.34;
    sm.add(hatCone);

    const pom = new THREE.Mesh(new THREE.SphereGeometry(0.075, 14, 14), snowMat);
    pom.position.y = 2.63;
    sm.add(pom);

    // Twig arms (animated gently)
    const twigMat = clayMat('#5C3A21', { roughness: 0.8 });
    const armL = new THREE.Group();
    armL.position.set(-0.42, 1.24, 0);
    const stickL = new THREE.Mesh(
      new THREE.CylinderGeometry(0.026, 0.032, 0.62, 10),
      twigMat
    );
    stickL.position.set(-0.26, 0.16, 0);
    stickL.rotation.z = 1.05;
    armL.add(stickL);
    sm.add(armL);

    const armR = new THREE.Group();
    armR.position.set(0.42, 1.24, 0);
    const stickR = new THREE.Mesh(
      new THREE.CylinderGeometry(0.026, 0.032, 0.62, 10),
      twigMat
    );
    stickR.position.set(0.26, 0.16, 0);
    stickR.rotation.z = -1.05;
    armR.add(stickR);
    sm.add(armR);

    sm.userData.armL = armL;
    sm.userData.armR = armR;
    return sm;
  }

  /**
   * Builds an articulated, expressive, smooth-shaded 3D Hero Character
   * with movable arms, feet, head, blinking eyes, outfits, and hats!
   */
  function buildHeroCharacter(cust) {
    const charId = (cust && cust.characterId) || 'santa';
    const bodyHex = (cust && cust.bodyColorHex) || '#F47280';
    const outfitId = cust && cust.outfitId;
    const accIds = (cust && cust.accessoryIds) || [];

    const root = new THREE.Group();
    root.name = 'hero_character';

    const mover = new THREE.Group();
    root.add(mover);

    const bodyMat = clayMat(bodyHex, { roughness: 0.45 });
    const whiteMat = clayMat('#FFFFFF', { roughness: 0.45 });
    const darkEyeMat = clayMat('#1E293B', { roughness: 0.15 });
    const shineMat = clayMat('#FFFFFF', { roughness: 0.1, emissive: '#FFFFFF', emissiveIntensity: 0.3 });
    const cheekMat = clayMat('#FDA4AF', { roughness: 0.55 });
    const skinMat = clayMat('#FFE4D6', { roughness: 0.52 });
    const bootMat = clayMat('#27272A', { roughness: 0.58 });

    // Feet (animated for walking/hopping)
    const legL = new THREE.Mesh(new THREE.SphereGeometry(0.115, 18, 16), bootMat);
    legL.scale.set(0.95, 0.68, 1.28);
    legL.position.set(-0.14, 0.08, 0.03);
    legL.castShadow = true;
    mover.add(legL);

    const legR = new THREE.Mesh(new THREE.SphereGeometry(0.115, 18, 16), bootMat);
    legR.scale.set(0.95, 0.68, 1.28);
    legR.position.set(0.14, 0.08, 0.03);
    legR.castShadow = true;
    mover.add(legR);

    const torsoGroup = new THREE.Group();
    mover.add(torsoGroup);

    const headGroup = new THREE.Group();
    headGroup.position.set(0, 0.86, 0);
    torsoGroup.add(headGroup);

    let eyeL, eyeR;

    if (charId === 'bean') {
      // Fall-Guys / Party Bean style (Image 1!)
      const pill = new THREE.Mesh(
        new THREE.CapsuleGeometry(0.34, 0.36, 20, 32),
        bodyMat
      );
      pill.position.y = 0.56;
      pill.castShadow = true;
      pill.receiveShadow = true;
      torsoGroup.add(pill);

      // Recessed cream face plate on bean
      const facePlate = new THREE.Mesh(
        new THREE.SphereGeometry(0.23, 24, 20),
        clayMat('#FFE8DC', { roughness: 0.45 })
      );
      facePlate.scale.set(1.05, 0.88, 0.42);
      facePlate.position.set(0, -0.14, 0.27);
      headGroup.add(facePlate);

      // Cute vertical pill eyes (Image 1!)
      const pillEyeGeo = new THREE.CapsuleGeometry(0.028, 0.055, 8, 12);
      eyeL = new THREE.Mesh(pillEyeGeo, darkEyeMat);
      eyeL.position.set(-0.075, -0.13, 0.35);
      headGroup.add(eyeL);

      eyeR = new THREE.Mesh(pillEyeGeo, darkEyeMat);
      eyeR.position.set(0.075, -0.13, 0.35);
      headGroup.add(eyeR);
    } else {
      // Plump Chibi Vinyl style (Santa, Elf, Snowman, Penguin, Reindeer, Bear, Gingerbread — Image 2!)
      const belly = new THREE.Mesh(
        new THREE.SphereGeometry(0.36, 32, 26),
        bodyMat
      );
      belly.position.y = 0.44;
      belly.scale.set(1.06, 1.05, 0.98);
      belly.castShadow = true;
      belly.receiveShadow = true;
      torsoGroup.add(belly);

      // Lower coat white fur trim & belt for Santa
      if (charId === 'santa') {
        const coatTrim = new THREE.Mesh(
          new THREE.TorusGeometry(0.33, 0.052, 14, 28),
          whiteMat
        );
        coatTrim.rotation.x = Math.PI / 2;
        coatTrim.position.y = 0.18;
        torsoGroup.add(coatTrim);

        const belt = new THREE.Mesh(
          new THREE.TorusGeometry(0.355, 0.036, 12, 28),
          clayMat('#4A2C2A', { roughness: 0.5 })
        );
        belt.rotation.x = Math.PI / 2;
        belt.position.y = 0.36;
        torsoGroup.add(belt);

        const buckle = new THREE.Mesh(
          new THREE.BoxGeometry(0.13, 0.10, 0.05),
          clayMat('#EAB308', { roughness: 0.25, metalness: 0.45 })
        );
        buckle.position.set(0, 0.36, 0.37);
        torsoGroup.add(buckle);
      } else if (charId === 'penguin' || charId === 'bear' || charId === 'reindeer') {
        const patch = new THREE.Mesh(
          new THREE.SphereGeometry(0.26, 22, 18),
          clayMat('#FFFDF9', { roughness: 0.5 })
        );
        patch.scale.set(0.95, 1.05, 0.55);
        patch.position.set(0, 0.43, 0.24);
        torsoGroup.add(patch);
      } else if (charId === 'gingerbread') {
        [0.52, 0.37].forEach((gy, gi) => {
          const gum = new THREE.Mesh(
            new THREE.SphereGeometry(0.048, 14, 12),
            clayMat(gi === 0 ? '#EF4444' : '#10B981', { roughness: 0.28 })
          );
          gum.position.set(0, gy, 0.35);
          torsoGroup.add(gum);
        });
      }

      // Smooth rounded head
      const headMatUsed =
        charId === 'santa' || charId === 'elf' || charId === 'human'
          ? skinMat
          : bodyMat;
      const headSphere = new THREE.Mesh(
        new THREE.SphereGeometry(0.32, 32, 26),
        headMatUsed
      );
      headSphere.scale.set(1.06, 0.98, 1.0);
      headSphere.castShadow = true;
      headGroup.add(headSphere);

      // Character-specific head details
      if (charId === 'santa') {
        // Fluffy mustache & beard (matching front-center character of Image 2!)
        const beard = new THREE.Mesh(
          new THREE.SphereGeometry(0.26, 24, 20),
          whiteMat
        );
        beard.scale.set(1.22, 0.85, 0.82);
        beard.position.set(0, -0.11, 0.16);
        headGroup.add(beard);

        [-0.08, 0.08].forEach((mx) => {
          const stache = new THREE.Mesh(
            new THREE.SphereGeometry(0.085, 16, 14),
            whiteMat
          );
          stache.scale.set(1.35, 0.68, 0.75);
          stache.position.set(mx, -0.05, 0.29);
          stache.rotation.z = mx < 0 ? 0.18 : -0.18;
          headGroup.add(stache);
        });
      } else if (charId === 'elf') {
        [-0.34, 0.34].forEach((ex) => {
          const ear = new THREE.Mesh(
            new THREE.ConeGeometry(0.075, 0.20, 12),
            skinMat
          );
          ear.position.set(ex, 0.0, 0.0);
          ear.rotation.z = ex < 0 ? 1.15 : -1.15;
          headGroup.add(ear);
        });
      } else if (charId === 'snowman') {
        const carrot = new THREE.Mesh(
          new THREE.ConeGeometry(0.048, 0.18, 14),
          clayMat('#F97316', { roughness: 0.4 })
        );
        carrot.rotation.x = Math.PI / 2;
        carrot.position.set(0, -0.02, 0.36);
        headGroup.add(carrot);
      } else if (charId === 'penguin') {
        const beak = new THREE.Mesh(
          new THREE.ConeGeometry(0.065, 0.14, 14),
          clayMat('#F59E0B', { roughness: 0.4 })
        );
        beak.rotation.x = Math.PI / 2;
        beak.position.set(0, -0.04, 0.34);
        headGroup.add(beak);
      } else if (charId === 'reindeer') {
        const rNose = new THREE.Mesh(
          new THREE.SphereGeometry(0.058, 16, 14),
          clayMat('#EF4444', { emissive: '#EF4444', emissiveIntensity: 0.45, roughness: 0.2 })
        );
        rNose.position.set(0, -0.03, 0.34);
        headGroup.add(rNose);

        const antMat = clayMat('#6D4C3D', { roughness: 0.7 });
        [-0.16, 0.16].forEach((ax) => {
          const a1 = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.032, 0.26, 10), antMat);
          a1.position.set(ax, 0.34, -0.02);
          a1.rotation.z = ax < 0 ? 0.28 : -0.28;
          headGroup.add(a1);
        });
      } else if (charId === 'bear') {
        [-0.22, 0.22].forEach((bx) => {
          const ear = new THREE.Mesh(new THREE.SphereGeometry(0.095, 16, 14), bodyMat);
          ear.position.set(bx, 0.26, 0);
          headGroup.add(ear);
        });
        const snout = new THREE.Mesh(
          new THREE.SphereGeometry(0.11, 16, 14),
          clayMat('#FFFDF9', { roughness: 0.5 })
        );
        snout.scale.set(1.15, 0.85, 0.7);
        snout.position.set(0, -0.05, 0.28);
        headGroup.add(snout);
      }

      // Cute glossy eyes + white catchlights + rosy cheeks
      const eyeGeo = new THREE.SphereGeometry(0.046, 16, 14);
      eyeL = new THREE.Mesh(eyeGeo, darkEyeMat);
      eyeL.scale.set(0.95, 1.18, 0.65);
      eyeL.position.set(-0.105, 0.03, 0.295);
      const hlL = new THREE.Mesh(new THREE.SphereGeometry(0.016, 10, 10), shineMat);
      hlL.position.set(0.015, 0.02, 0.035);
      eyeL.add(hlL);
      headGroup.add(eyeL);

      eyeR = new THREE.Mesh(eyeGeo, darkEyeMat);
      eyeR.scale.set(0.95, 1.18, 0.65);
      eyeR.position.set(0.105, 0.03, 0.295);
      const hlR = new THREE.Mesh(new THREE.SphereGeometry(0.016, 10, 10), shineMat);
      hlR.position.set(0.015, 0.02, 0.035);
      eyeR.add(hlR);
      headGroup.add(eyeR);

      [-0.18, 0.18].forEach((cx) => {
        const ch = new THREE.Mesh(new THREE.SphereGeometry(0.052, 14, 12), cheekMat);
        ch.scale.set(1.2, 0.78, 0.45);
        ch.position.set(cx, -0.045, 0.275);
        headGroup.add(ch);
      });
    }

    // Articulated Shoulder-Pivot Arms!
    const armL = new THREE.Group();
    armL.position.set(-0.33, 0.56, 0.02);
    const armMeshL = new THREE.Mesh(
      new THREE.CapsuleGeometry(0.085, 0.18, 12, 18),
      bodyMat
    );
    armMeshL.position.set(-0.06, -0.10, 0.04);
    armMeshL.rotation.z = 0.42;
    armMeshL.castShadow = true;
    armL.add(armMeshL);
    torsoGroup.add(armL);

    const armR = new THREE.Group();
    armR.position.set(0.33, 0.56, 0.02);
    const armMeshR = new THREE.Mesh(
      new THREE.CapsuleGeometry(0.085, 0.18, 12, 18),
      bodyMat
    );
    armMeshR.position.set(0.06, -0.10, 0.04);
    armMeshR.rotation.z = -0.42;
    armMeshR.castShadow = true;
    armR.add(armMeshR);
    torsoGroup.add(armR);

    // Modular Outfit
    if (outfitId === 'outfit_scarf') {
      const scMat = clayMat('#E11D48', { roughness: 0.48 });
      const ring = new THREE.Mesh(new THREE.TorusGeometry(0.25, 0.065, 14, 26), scMat);
      ring.rotation.x = Math.PI / 2;
      ring.position.y = 0.66;
      torsoGroup.add(ring);
      const tail = new THREE.Mesh(new THREE.BoxGeometry(0.10, 0.28, 0.05), scMat);
      tail.position.set(0.12, 0.52, 0.28);
      tail.rotation.z = -0.15;
      torsoGroup.add(tail);
    } else if (outfitId === 'outfit_sweater') {
      const sw = new THREE.Mesh(
        new THREE.CylinderGeometry(0.34, 0.37, 0.32, 24),
        clayMat('#DC2626', { roughness: 0.62 })
      );
      sw.position.y = 0.46;
      torsoGroup.add(sw);
      const stripe = new THREE.Mesh(
        new THREE.TorusGeometry(0.355, 0.025, 10, 26),
        whiteMat
      );
      stripe.rotation.x = Math.PI / 2;
      stripe.position.y = 0.48;
      torsoGroup.add(stripe);
    } else if (outfitId === 'outfit_puffer') {
      const pfMat = clayMat('#0284C7', { roughness: 0.35, metalness: 0.1 });
      [0.52, 0.39].forEach((py) => {
        const ring = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.072, 14, 26), pfMat);
        ring.rotation.x = Math.PI / 2;
        ring.position.y = py;
        torsoGroup.add(ring);
      });
    } else if (outfitId === 'outfit_santa_coat') {
      const trim = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.38, 0.06), whiteMat);
      trim.position.set(0, 0.44, 0.35);
      torsoGroup.add(trim);
    } else if (outfitId === 'outfit_elf_tunic') {
      const collar = new THREE.Mesh(
        new THREE.TorusGeometry(0.25, 0.048, 12, 24),
        clayMat('#16A34A', { roughness: 0.5 })
      );
      collar.rotation.x = Math.PI / 2;
      collar.position.y = 0.65;
      torsoGroup.add(collar);
    }

    // Modular Hats & Accessories attached to headGroup / torsoGroup!
    const hatYOffset = charId === 'bean' ? -0.02 : 0.22;
    accIds.forEach((id) => {
      if (id === 'acc_beanie') {
        // Cozy Knitted Beanie with Rolled Cuff & Pom-Pom (Image 1!)
        const beanieDome = new THREE.Mesh(
          new THREE.SphereGeometry(0.31, 24, 18, 0, Math.PI * 2, 0, Math.PI * 0.55),
          clayMat('#7C3AED', { roughness: 0.68 })
        );
        beanieDome.position.y = hatYOffset - 0.02;
        headGroup.add(beanieDome);

        const cuff = new THREE.Mesh(
          new THREE.TorusGeometry(0.295, 0.062, 14, 28),
          clayMat('#FDBA74', { roughness: 0.65 })
        );
        cuff.rotation.x = Math.PI / 2;
        cuff.position.y = hatYOffset;
        headGroup.add(cuff);

        const pom = new THREE.Mesh(
          new THREE.SphereGeometry(0.075, 14, 14),
          clayMat('#EC4899', { roughness: 0.72 })
        );
        pom.position.y = hatYOffset + 0.31;
        headGroup.add(pom);
      } else if (id === 'acc_santa_hat') {
        const brim = new THREE.Mesh(new THREE.TorusGeometry(0.28, 0.06, 14, 26), whiteMat);
        brim.rotation.x = Math.PI / 2;
        brim.position.y = hatYOffset;
        headGroup.add(brim);

        const cone = new THREE.Mesh(
          new THREE.ConeGeometry(0.27, 0.44, 22),
          clayMat('#DC2626', { roughness: 0.48 })
        );
        cone.position.set(0.03, hatYOffset + 0.22, -0.02);
        cone.rotation.z = -0.18;
        headGroup.add(cone);

        const pom = new THREE.Mesh(new THREE.SphereGeometry(0.068, 14, 14), whiteMat);
        pom.position.set(0.09, hatYOffset + 0.43, -0.03);
        headGroup.add(pom);
      } else if (id === 'acc_elf_hat') {
        const band = new THREE.Mesh(
          new THREE.TorusGeometry(0.28, 0.052, 12, 26),
          clayMat('#DC2626', { roughness: 0.5 })
        );
        band.rotation.x = Math.PI / 2;
        band.position.y = hatYOffset;
        headGroup.add(band);

        const cone = new THREE.Mesh(
          new THREE.ConeGeometry(0.26, 0.46, 22),
          clayMat('#16A34A', { roughness: 0.5 })
        );
        cone.position.set(-0.03, hatYOffset + 0.23, 0);
        cone.rotation.z = 0.16;
        headGroup.add(cone);

        const bell = new THREE.Mesh(
          new THREE.SphereGeometry(0.058, 14, 14),
          clayMat('#FACC15', { roughness: 0.2, metalness: 0.6 })
        );
        bell.position.set(-0.08, hatYOffset + 0.45, 0);
        headGroup.add(bell);
      } else if (id === 'acc_antlers') {
        const antMat = clayMat('#78350F', { roughness: 0.68 });
        [-0.17, 0.17].forEach((ax) => {
          const branch = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.032, 0.30, 10), antMat);
          branch.position.set(ax, hatYOffset + 0.16, 0);
          branch.rotation.z = ax < 0 ? 0.32 : -0.32;
          headGroup.add(branch);
        });
      } else if (id === 'acc_glasses') {
        const glMat = clayMat('#EAB308', { roughness: 0.2, metalness: 0.75 });
        const gy = charId === 'bean' ? -0.13 : 0.03;
        const gz = charId === 'bean' ? 0.35 : 0.305;
        [-0.105, 0.105].forEach((gx) => {
          const rim = new THREE.Mesh(new THREE.TorusGeometry(0.068, 0.013, 10, 22), glMat);
          rim.position.set(gx, gy, gz);
          headGroup.add(rim);
        });
      } else if (id === 'acc_star_crown') {
        const crMat = clayMat('#FACC15', {
          roughness: 0.22,
          metalness: 0.65,
          emissive: '#F59E0B',
          emissiveIntensity: 0.25,
        });
        const band = new THREE.Mesh(new THREE.TorusGeometry(0.21, 0.025, 10, 24), crMat);
        band.rotation.x = Math.PI / 2;
        band.position.y = hatYOffset + 0.06;
        headGroup.add(band);
        const st = new THREE.Mesh(makeStarGeometry(0.10, 0.045, 0.03), crMat);
        st.position.set(0, hatYOffset + 0.16, 0.16);
        headGroup.add(st);
      } else if (id === 'acc_backpack') {
        const pack = new THREE.Mesh(
          new THREE.BoxGeometry(0.32, 0.34, 0.18),
          clayMat('#B91C1C', { roughness: 0.58 })
        );
        pack.position.set(0, 0.46, -0.30);
        torsoGroup.add(pack);
      }
    });

    root.userData = {
      mover,
      torsoGroup,
      headGroup,
      armL,
      armR,
      legL,
      legR,
      eyeL,
      eyeR,
    };
    return root;
  }

  function addInfinityBow(group, topY, size, ribbonMat) {
    [-1, 1].forEach((side) => {
      const loop = new THREE.Mesh(
        new THREE.TorusGeometry(size * 0.22, size * 0.048, 12, 22),
        ribbonMat
      );
      loop.rotation.x = Math.PI / 2;
      loop.rotation.z = side * 0.35;
      loop.position.set(side * size * 0.17, topY + 0.025, 0);
      group.add(loop);
    });
    const knot = new THREE.Mesh(new THREE.SphereGeometry(size * 0.065, 12, 12), ribbonMat);
    knot.position.set(0, topY + 0.025, 0);
    group.add(knot);
  }

  function buildGiftMesh(gift) {
    const g = new THREE.Group();
    const colorHex = gift.accentColorHex || '#DC2626';
    const type = gift.giftType || 'present_classic';
    const wrapMat = clayMat(colorHex, { roughness: 0.40, metalness: 0.06 });
    const goldMat = clayMat('#FACC15', { roughness: 0.25, metalness: 0.42 });
    const whiteMat = clayMat('#FFFFFF', { roughness: 0.35 });

    if (type === 'candy_box') {
      // Plump cylindrical gift box (like Image 1!)
      const cyl = new THREE.Mesh(new THREE.CylinderGeometry(0.27, 0.26, 0.40, 24), wrapMat);
      cyl.position.y = 0.20;
      cyl.castShadow = true;
      g.add(cyl);
      const lid = new THREE.Mesh(new THREE.CylinderGeometry(0.285, 0.285, 0.08, 24), whiteMat);
      lid.position.y = 0.40;
      g.add(lid);
      addInfinityBow(g, 0.44, 0.50, goldMat);
    } else if (type === 'snow_globe') {
      const base = new THREE.Mesh(
        new THREE.CylinderGeometry(0.24, 0.28, 0.14, 22),
        clayMat('#6D4C3D', { roughness: 0.55 })
      );
      base.position.y = 0.07;
      base.castShadow = true;
      g.add(base);
      const miniPine = new THREE.Mesh(
        new THREE.ConeGeometry(0.11, 0.24, 16),
        clayMat('#16A34A', { roughness: 0.5 })
      );
      miniPine.position.y = 0.26;
      g.add(miniPine);
      const dome = new THREE.Mesh(
        new THREE.SphereGeometry(0.25, 24, 20),
        clayMat('#BAE6FD', { roughness: 0.08, metalness: 0.1, transparent: true, opacity: 0.46 })
      );
      dome.position.y = 0.32;
      g.add(dome);
    } else if (type === 'teddy_bear') {
      const bearMat = clayMat(colorHex, { roughness: 0.65 });
      const bBody = new THREE.Mesh(new THREE.SphereGeometry(0.20, 20, 18), bearMat);
      bBody.position.y = 0.20;
      bBody.castShadow = true;
      g.add(bBody);
      const bHead = new THREE.Mesh(new THREE.SphereGeometry(0.16, 20, 18), bearMat);
      bHead.position.y = 0.45;
      g.add(bHead);
      [-0.12, 0.12].forEach((ex) => {
        const ear = new THREE.Mesh(new THREE.SphereGeometry(0.06, 12, 12), bearMat);
        ear.position.set(ex, 0.58, 0);
        g.add(ear);
      });
      const heart = new THREE.Mesh(
        new THREE.SphereGeometry(0.085, 14, 12),
        clayMat('#E11D48', { roughness: 0.35 })
      );
      heart.scale.set(1.2, 1.0, 0.6);
      heart.position.set(0, 0.24, 0.18);
      g.add(heart);
    } else if (type === 'present_tall') {
      const b1 = new THREE.Mesh(new THREE.BoxGeometry(0.50, 0.36, 0.50), wrapMat);
      b1.position.y = 0.18;
      b1.castShadow = true;
      g.add(b1);
      const b2 = new THREE.Mesh(
        new THREE.BoxGeometry(0.36, 0.28, 0.36),
        clayMat('#DC2626', { roughness: 0.4 })
      );
      b2.position.y = 0.50;
      b2.rotation.y = 0.32;
      b2.castShadow = true;
      g.add(b2);
      addInfinityBow(g, 0.64, 0.42, goldMat);
    } else if (type === 'lantern_gift') {
      const core = new THREE.Mesh(
        new THREE.CylinderGeometry(0.14, 0.14, 0.32, 16),
        clayMat('#FEF08A', { emissive: '#F59E0B', emissiveIntensity: 0.9, roughness: 0.2 })
      );
      core.position.y = 0.24;
      g.add(core);
      const cap = new THREE.Mesh(new THREE.ConeGeometry(0.24, 0.16, 6), wrapMat);
      cap.position.y = 0.46;
      g.add(cap);
    } else if (type === 'golden_star_box') {
      const chest = new THREE.Mesh(new THREE.BoxGeometry(0.54, 0.40, 0.48), wrapMat);
      chest.position.y = 0.20;
      chest.castShadow = true;
      g.add(chest);
      const r1 = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.42, 0.09), goldMat);
      r1.position.y = 0.20;
      g.add(r1);
      const r2 = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.42, 0.50), goldMat);
      r2.position.y = 0.20;
      g.add(r2);
      const star = new THREE.Mesh(
        makeStarGeometry(0.15, 0.068, 0.05),
        clayMat('#FACC15', { emissive: '#F59E0B', emissiveIntensity: 0.45, roughness: 0.2 })
      );
      star.position.y = 0.55;
      g.add(star);
    } else {
      // Classic plump present box with overhanging lid + satin cross ribbons + infinity bow (Image 2!)
      const box = new THREE.Mesh(new THREE.BoxGeometry(0.52, 0.40, 0.52), wrapMat);
      box.position.y = 0.20;
      box.castShadow = true;
      box.receiveShadow = true;
      g.add(box);

      const lid = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.10, 0.56), wrapMat);
      lid.position.y = 0.41;
      lid.castShadow = true;
      g.add(lid);

      const ribMat = colorHex.toUpperCase() === '#EAB308' ? whiteMat : goldMat;
      const r1 = new THREE.Mesh(new THREE.BoxGeometry(0.575, 0.47, 0.085), ribMat);
      r1.position.y = 0.235;
      g.add(r1);

      const r2 = new THREE.Mesh(new THREE.BoxGeometry(0.085, 0.47, 0.575), ribMat);
      r2.position.y = 0.235;
      g.add(r2);

      addInfinityBow(g, 0.46, 0.54, ribMat);
    }

    // Unopened subtle golden glow ring underneath
    if (!gift.isOpened) {
      const halo = new THREE.Mesh(
        new THREE.RingGeometry(0.30, 0.39, 28),
        new THREE.MeshBasicMaterial({
          color: 0xfbbf24,
          side: THREE.DoubleSide,
          transparent: true,
          opacity: 0.55,
        })
      );
      halo.rotation.x = -Math.PI / 2;
      halo.position.y = 0.02;
      g.add(halo);
      g.userData.halo = halo;
    }

    g.userData.giftId = gift.giftId;
    g.userData.isOpened = !!gift.isOpened;
    return g;
  }

  class StageInstance {
    constructor(container) {
      this.container = container;
      this.disposed = false;
      this.yaw = 0.0;
      this.pitch = 0.20;
      this.distance = 6.35;
      this.targetYaw = 0.0;
      this.targetPitch = 0.20;
      this.targetDistance = 6.35;

      this.stateKey = '';
      this.giftsKey = '';
      this.lastReactionNonce = -1;
      this.activeReaction = 'idle';
      this.reactionTimer = 0;

      // Autonomous AI character acting state
      this.aiPhase = 'idle';
      this.aiTimer = 2.2;
      this.walkTargetX = 0;
      this.charX = 0;
      this.blinkTimer = 2.8;

      this.burstParticles = [];
      this.giftMeshes = [];

      this._initScene();
      this._animate = this._animate.bind(this);
      this.clock = new THREE.Clock();
      requestAnimationFrame(this._animate);
    }

    _initScene() {
      const w = Math.max(300, this.container.clientWidth || window.innerWidth);
      const h = Math.max(300, this.container.clientHeight || window.innerHeight);

      this.scene = new THREE.Scene();
      this.scene.background = makeSkyTexture('#BFDCEA', '#EBF5FA');
      this.scene.fog = new THREE.FogExp2('#DCEEF7', 0.032);

      this.camera = new THREE.PerspectiveCamera(38, w / h, 0.1, 80);

      this.renderer = new THREE.WebGLRenderer({
        antialias: true,
        powerPreference: 'high-performance',
      });
      this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
      this.renderer.setSize(w, h);
      this.renderer.outputColorSpace = THREE.SRGBColorSpace;
      this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
      this.renderer.toneMappingExposure = 1.04;
      this.renderer.shadowMap.enabled = true;
      this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
      this.renderer.domElement.style.width = '100%';
      this.renderer.domElement.style.height = '100%';
      this.renderer.domElement.style.display = 'block';
      this.renderer.domElement.style.pointerEvents = 'none';
      this.container.innerHTML = '';
      this.container.appendChild(this.renderer.domElement);

      // Soft Studio Winter Lighting (Image 2 aesthetic!)
      this.hemiLight = new THREE.HemisphereLight(0xffffff, 0xc8e2f0, 1.35);
      this.hemiLight.position.set(0, 12, 0);
      this.scene.add(this.hemiLight);

      this.sunLight = new THREE.DirectionalLight(0xfffaf0, 1.35);
      this.sunLight.position.set(5.5, 9.5, 6.5);
      this.sunLight.castShadow = true;
      this.sunLight.shadow.mapSize.width = 2048;
      this.sunLight.shadow.mapSize.height = 2048;
      this.sunLight.shadow.camera.near = 1;
      this.sunLight.shadow.camera.far = 26;
      const d = 6.5;
      this.sunLight.shadow.camera.left = -d;
      this.sunLight.shadow.camera.right = d;
      this.sunLight.shadow.camera.top = d;
      this.sunLight.shadow.camera.bottom = -d;
      this.sunLight.shadow.bias = -0.0008;
      this.scene.add(this.sunLight);

      const fillLight = new THREE.DirectionalLight(0xe0f2fe, 0.55);
      fillLight.position.set(-5, 4, 5);
      this.scene.add(fillLight);

      // World groups
      this.envGroup = new THREE.Group();
      this.scene.add(this.envGroup);

      this.charWrapper = new THREE.Group();
      this.scene.add(this.charWrapper);

      this.giftsGroup = new THREE.Group();
      this.scene.add(this.giftsGroup);

      this.fxGroup = new THREE.Group();
      this.scene.add(this.fxGroup);

      this._initParticles();

      this.resizeObserver = new ResizeObserver(() => this._onResize());
      this.resizeObserver.observe(this.container);
    }

    _initParticles() {
      // 1. Soft 3D Snowfall
      this.snowCount = 240;
      const snowPos = new Float32Array(this.snowCount * 3);
      this.snowVel = [];
      for (let i = 0; i < this.snowCount; i++) {
        snowPos[i * 3] = (Math.random() - 0.5) * 14;
        snowPos[i * 3 + 1] = Math.random() * 8;
        snowPos[i * 3 + 2] = (Math.random() - 0.5) * 12;
        this.snowVel.push({
          vy: 0.55 + Math.random() * 0.65,
          drift: Math.random() * Math.PI * 2,
        });
      }
      const snowGeo = new THREE.BufferGeometry();
      snowGeo.setAttribute('position', new THREE.BufferAttribute(snowPos, 3));
      this.snowMat = new THREE.PointsMaterial({
        size: 0.13,
        map: makeCircleSprite('rgba(255,255,255,0.95)', 'rgba(255,255,255,0)'),
        transparent: true,
        opacity: 0.88,
        depthWrite: false,
      });
      this.snowPoints = new THREE.Points(snowGeo, this.snowMat);
      this.scene.add(this.snowPoints);

      // 2. Rising Golden Magic Sparkles
      this.sparkleCount = 46;
      const spPos = new Float32Array(this.sparkleCount * 3);
      for (let i = 0; i < this.sparkleCount; i++) {
        const a = Math.random() * Math.PI * 2;
        const r = 0.6 + Math.random() * 3.4;
        spPos[i * 3] = Math.cos(a) * r;
        spPos[i * 3 + 1] = 0.2 + Math.random() * 3.2;
        spPos[i * 3 + 2] = Math.sin(a) * r;
      }
      const spGeo = new THREE.BufferGeometry();
      spGeo.setAttribute('position', new THREE.BufferAttribute(spPos, 3));
      this.sparkleMat = new THREE.PointsMaterial({
        size: 0.16,
        map: makeCircleSprite('rgba(253,224,71,0.95)', 'rgba(251,191,36,0)'),
        transparent: true,
        opacity: 0.78,
        depthWrite: false,
        blending: THREE.AdditiveBlending,
      });
      this.sparklePoints = new THREE.Points(spGeo, this.sparkleMat);
      this.scene.add(this.sparklePoints);
    }

    spawnCelebrationBurst(originVec) {
      const origin = originVec || new THREE.Vector3(this.charX, 1.1, 1.85);
      const palette = ['#EF4444', '#FACC15', '#10B981', '#38BDF8', '#EC4899'];
      const geo = new THREE.SphereGeometry(0.052, 8, 8);
      for (let i = 0; i < 28; i++) {
        const mesh = new THREE.Mesh(
          geo,
          clayMat(palette[i % palette.length], {
            emissive: palette[i % palette.length],
            emissiveIntensity: 0.35,
            roughness: 0.25,
          })
        );
        mesh.position.copy(origin);
        const ang = Math.random() * Math.PI * 2;
        const spd = 1.2 + Math.random() * 2.2;
        this.fxGroup.add(mesh);
        this.burstParticles.push({
          mesh,
          vx: Math.cos(ang) * spd,
          vy: 2.6 + Math.random() * 2.4,
          vz: Math.sin(ang) * spd,
          life: 1.35,
        });
      }
    }

    updateState(data) {
      if (!data) return;

      // Reaction trigger
      if (
        data.reactionNonce !== undefined &&
        data.reactionNonce !== this.lastReactionNonce
      ) {
        this.lastReactionNonce = data.reactionNonce;
        if (data.reaction && data.reaction !== 'idle') {
          this.activeReaction = data.reaction;
          this.reactionTimer = 3.0;
          if (data.reaction === 'celebrate' || data.reaction === 'openGift') {
            this.spawnCelebrationBurst();
          }
        }
      }

      const envKey = JSON.stringify({
        env: data.environment,
        preset: data.envPreset,
        cust: data.character,
        giftCount: (data.gifts || []).length,
      });

      if (envKey !== this.stateKey) {
        this.stateKey = envKey;
        this._rebuildWorld(data);
      }

      const gKey = JSON.stringify(data.gifts || []);
      if (gKey !== this.giftsKey) {
        const prevCount = this.giftMeshes.length;
        this.giftsKey = gKey;
        this._rebuildGifts(data.gifts || []);
        if ((data.gifts || []).length > prevCount && prevCount >= 0 && data.gifts.length > 0) {
          const newest = data.gifts[data.gifts.length - 1];
          if (newest && newest.position) {
            this.spawnCelebrationBurst(
              new THREE.Vector3(newest.position.x, newest.position.y + 0.5, newest.position.z)
            );
          }
        }
      }
    }

    _rebuildWorld(data) {
      while (this.envGroup.children.length > 0) {
        this.envGroup.remove(this.envGroup.children[0]);
      }
      while (this.charWrapper.children.length > 0) {
        this.charWrapper.remove(this.charWrapper.children[0]);
      }

      const preset = data.envPreset || {};
      const env = data.environment || {};
      const skyTop = preset.skyTopHex || '#BFDCEA';
      const skyBottom = preset.skyBottomHex || '#EBF5FA';
      const snowHex = preset.snowTintHex || '#FFFFFF';
      const pineHex = preset.pineTintHex || '#4CA778';
      const glowHex = preset.glowColorHex || '#FACC15';

      this.scene.background = makeSkyTexture(skyTop, skyBottom);
      this.scene.fog.color.set(skyBottom);

      const snowRatio = env.snowIntensity !== undefined ? env.snowIntensity : 0.7;
      this.snowPoints.visible = snowRatio > 0.02;
      this.snowMat.opacity = Math.min(0.92, 0.25 + snowRatio * 0.72);

      // 1. Thick Rounded Diorama Pedestal & Rolling Snow Terrain (Image 1 + Image 2!)
      const snowMat = clayMat(snowHex, { roughness: 0.48 });
      const rimMat = clayMat(
        snowHex === '#2F5E24' ? '#244A1B' : '#DCEBF2',
        { roughness: 0.58 }
      );

      const pedestalBase = new THREE.Mesh(
        new THREE.CylinderGeometry(4.25, 4.05, 0.42, 48),
        rimMat
      );
      pedestalBase.position.y = -0.26;
      pedestalBase.receiveShadow = true;
      this.envGroup.add(pedestalBase);

      const snowCapDisc = new THREE.Mesh(
        new THREE.CylinderGeometry(4.18, 4.22, 0.18, 48),
        snowMat
      );
      snowCapDisc.position.y = -0.04;
      snowCapDisc.receiveShadow = true;
      this.envGroup.add(snowCapDisc);

      // Central Snowy Gift Mountain Peak (grows gently taller with more gifts!)
      const giftBoost = Math.min(0.45, ((data.gifts || []).length) * 0.025);
      const mtnGroup = new THREE.Group();
      mtnGroup.position.set(-0.15, 0, -0.35);

      const slopeLower = new THREE.Mesh(
        new THREE.ConeGeometry(2.05, 1.45 + giftBoost, 36),
        snowMat
      );
      slopeLower.position.y = (1.45 + giftBoost) * 0.46;
      slopeLower.castShadow = true;
      slopeLower.receiveShadow = true;
      mtnGroup.add(slopeLower);

      const slopeUpper = new THREE.Mesh(
        new THREE.ConeGeometry(1.18, 1.35 + giftBoost, 32),
        snowMat
      );
      slopeUpper.position.y = 0.96 + giftBoost * 0.8;
      slopeUpper.castShadow = true;
      slopeUpper.receiveShadow = true;
      mtnGroup.add(slopeUpper);

      // Fluffy rounded snow puff cap on summit (exact silhouette of Image 2!)
      const summitCap = new THREE.Mesh(
        new THREE.SphereGeometry(0.46, 28, 22),
        clayMat('#FFFFFF', { roughness: 0.4 })
      );
      summitCap.scale.set(1.18, 0.68, 1.12);
      summitCap.position.y = 1.56 + giftBoost * 1.15;
      summitCap.castShadow = true;
      mtnGroup.add(summitCap);

      // Side soft snow mounds
      const moundR = new THREE.Mesh(new THREE.SphereGeometry(1.05, 26, 20), snowMat);
      moundR.scale.set(1.25, 0.55, 1.05);
      moundR.position.set(1.15, 0.18, 0.15);
      moundR.receiveShadow = true;
      mtnGroup.add(moundR);

      this.envGroup.add(mtnGroup);

      // 2. Friendly Ridge Snowman Host (Image 2!)
      this.ridgeSnowman = null;
      if (env.santaHostEnabled !== false) {
        this.ridgeSnowman = buildRidgeSnowman();
        this.ridgeSnowman.position.set(0.58, 0.35, -0.58);
        this.ridgeSnowman.rotation.y = -0.18;
        this.ridgeSnowman.scale.setScalar(0.92);
        this.envGroup.add(this.ridgeSnowman);
      }

      // 3. Cozy Snow-Roofed Cabin (Image 2!)
      if (env.showCabin !== false) {
        const cabin = buildCozyCabin();
        cabin.position.set(-1.72, 0.04, -0.42);
        cabin.rotation.y = 0.28;
        cabin.scale.setScalar(0.95);
        this.envGroup.add(cabin);
      }

      // 4. Decorated Layered Christmas Pine Trees
      this.treeStars = [];
      const treeCount = Math.max(2, Math.min(9, env.treeDensity || 5));
      const treePlacements = [
        { x: -2.55, z: 0.32, s: 1.02 },
        { x: 2.38, z: 0.25, s: 0.98 },
        { x: -2.15, z: -1.55, s: 0.88 },
        { x: 2.05, z: -1.48, s: 0.90 },
        { x: 0.05, z: -2.35, s: 1.08 },
        { x: -3.05, z: -0.75, s: 0.78 },
        { x: 2.98, z: -0.68, s: 0.80 },
        { x: -1.15, z: -2.25, s: 0.84 },
        { x: 1.22, z: -2.20, s: 0.85 },
      ];
      for (let i = 0; i < treeCount && i < treePlacements.length; i++) {
        const tp = treePlacements[i];
        const tree = buildDecoratedTree(pineHex, glowHex, tp.s);
        tree.position.set(tp.x, 0.02, tp.z);
        tree.rotation.y = i * 0.9;
        this.envGroup.add(tree);
        if (tree.userData.star) {
          this.treeStars.push(tree.userData.star);
        }
      }

      // 5. Articulated Hero Character in front snow clearing!
      this.heroChar = buildHeroCharacter(data.character);
      this.heroChar.position.set(this.charX - 0.22, 0.04, 1.82);
      this.heroChar.scale.setScalar(1.18);
      this.charWrapper.add(this.heroChar);
    }

    _rebuildGifts(gifts) {
      while (this.giftsGroup.children.length > 0) {
        this.giftsGroup.remove(this.giftsGroup.children[0]);
      }
      this.giftMeshes = [];

      gifts.forEach((gift, idx) => {
        const mesh = buildGiftMesh(gift);
        const pos = gift.position || { x: 1.2, y: 0.06, z: 1.2, rotationY: 0.2, scale: 1 };
        // Arrange early gifts cleanly in the scenic front-left & front-right snowdrifts like Image 2!
        const scenicSlots = [
          { x: -1.58, y: 0.05, z: 1.48, r: 0.22 },
          { x: 1.52, y: 0.05, z: 1.42, r: -0.28 },
          { x: -2.02, y: 0.05, z: 0.98, r: 0.45 },
          { x: 2.02, y: 0.05, z: 0.96, r: -0.48 },
          { x: 0.92, y: 0.14, z: 1.18, r: 0.15 },
          { x: -1.08, y: 0.14, z: 0.95, r: -0.22 },
        ];
        if (idx < scenicSlots.length) {
          const sl = scenicSlots[idx];
          mesh.position.set(sl.x, sl.y, sl.z);
          mesh.rotation.y = sl.r;
        } else {
          mesh.position.set(pos.x, Math.max(0.05, pos.y * 0.65), pos.z);
          mesh.rotation.y = pos.rotationY || 0;
        }
        mesh.scale.setScalar(pos.scale || 1.0);
        mesh.userData.baseY = mesh.position.y;
        mesh.userData.phase = idx * 0.85;
        this.giftsGroup.add(mesh);
        this.giftMeshes.push(mesh);
      });
    }

    orbit(dx, dy) {
      this.targetYaw -= dx * 0.0075;
      this.targetPitch = Math.max(0.06, Math.min(0.72, this.targetPitch + dy * 0.0055));
    }

    zoom(delta) {
      this.targetDistance = Math.max(3.8, Math.min(9.2, this.targetDistance + delta));
    }

    resetCamera() {
      this.targetYaw = 0.0;
      this.targetPitch = 0.20;
      this.targetDistance = 6.35;
    }

    hitTest(normX, normY) {
      if (!this.camera) return '';
      const raycaster = new THREE.Raycaster();
      const ndc = new THREE.Vector2(normX * 2 - 1, -(normY * 2 - 1));
      raycaster.setFromCamera(ndc, this.camera);

      // 1. Check gifts first
      for (let i = 0; i < this.giftMeshes.length; i++) {
        const g = this.giftMeshes[i];
        const hits = raycaster.intersectObject(g, true);
        if (hits.length > 0) {
          return 'gift:' + g.userData.giftId;
        }
      }

      // 2. Check hero character
      if (this.heroChar) {
        const hits = raycaster.intersectObject(this.heroChar, true);
        if (hits.length > 0) {
          this.spawnCelebrationBurst();
          return 'character';
        }
      }

      return '';
    }

    _updateCharacterAI(dt, elapsed) {
      if (!this.heroChar || !this.heroChar.userData) return;
      const u = this.heroChar.userData;

      // Eye blink every ~3 seconds
      this.blinkTimer -= dt;
      let eyeScaleY = 1.15;
      if (this.blinkTimer <= 0.14) {
        eyeScaleY = 0.08;
        if (this.blinkTimer <= 0) {
          this.blinkTimer = 2.4 + Math.random() * 2.2;
        }
      }
      if (u.eyeL) u.eyeL.scale.y = eyeScaleY;
      if (u.eyeR) u.eyeR.scale.y = eyeScaleY;

      // Default neutral pose targets
      let hopY = Math.abs(Math.sin(elapsed * 2.4)) * 0.035;
      let bodyRotY = Math.sin(elapsed * 1.1) * 0.08;
      let bodyTiltZ = 0;
      let headRotY = Math.sin(elapsed * 1.4) * 0.14;
      let headTiltZ = Math.sin(elapsed * 1.8) * 0.05;
      let armLRotZ = 0;
      let armRRotZ = 0;
      let armLRotX = Math.sin(elapsed * 2.4) * 0.12;
      let armRRotX = -Math.sin(elapsed * 2.4) * 0.12;
      let legLRotX = 0;
      let legRRotX = 0;

      if (this.reactionTimer > 0) {
        this.reactionTimer -= dt;
        const r = this.activeReaction;
        if (r === 'wave') {
          armRRotZ = -2.15 + Math.sin(elapsed * 11) * 0.38;
          headTiltZ = 0.12;
          hopY = Math.abs(Math.sin(elapsed * 5)) * 0.07;
        } else if (r === 'jump' || r === 'celebrate' || r === 'openGift') {
          const bounce = Math.abs(Math.sin(elapsed * 7.5));
          hopY = bounce * 0.38;
          armLRotZ = 2.1;
          armRRotZ = -2.1;
          bodyRotY = elapsed * 3.2;
        } else if (r === 'dance') {
          bodyTiltZ = Math.sin(elapsed * 7.5) * 0.20;
          bodyRotY = Math.sin(elapsed * 3.75) * 0.55;
          hopY = Math.abs(Math.sin(elapsed * 7.5)) * 0.16;
          armLRotZ = 1.4 + Math.sin(elapsed * 7.5) * 0.6;
          armRRotZ = -1.4 + Math.cos(elapsed * 7.5) * 0.6;
        } else if (r === 'shiver') {
          bodyTiltZ = Math.sin(elapsed * 28) * 0.06;
          armLRotZ = -0.35;
          armRRotZ = 0.35;
        }
        if (this.reactionTimer <= 0) {
          this.activeReaction = 'idle';
        }
      } else {
        // Autonomous Living Character Loop ("character is moving or acting"!)
        this.aiTimer -= dt;
        if (this.aiTimer <= 0) {
          const choices = ['wave', 'stroll', 'hop', 'look'];
          this.aiPhase = choices[Math.floor(Math.random() * choices.length)];
          if (this.aiPhase === 'stroll') {
            this.walkTargetX = (Math.random() - 0.5) * 1.15;
            this.aiTimer = 3.2;
          } else if (this.aiPhase === 'wave') {
            this.aiTimer = 2.4;
          } else if (this.aiPhase === 'hop') {
            this.aiTimer = 1.8;
          } else {
            this.aiTimer = 2.8;
          }
        }

        if (this.aiPhase === 'wave') {
          armRRotZ = -2.05 + Math.sin(elapsed * 9.5) * 0.34;
          headTiltZ = 0.10;
          hopY = Math.abs(Math.sin(elapsed * 4.2)) * 0.055;
        } else if (this.aiPhase === 'stroll') {
          const diff = this.walkTargetX - this.charX;
          if (Math.abs(diff) > 0.04) {
            const step = Math.sign(diff) * Math.min(Math.abs(diff), dt * 0.68);
            this.charX += step;
            bodyRotY = diff > 0 ? 0.38 : -0.38;
            const stride = elapsed * 9.0;
            hopY = Math.abs(Math.sin(stride)) * 0.075;
            bodyTiltZ = Math.sin(stride) * 0.09;
            legLRotX = Math.sin(stride) * 0.45;
            legRRotX = -Math.sin(stride) * 0.45;
            armLRotX = -Math.sin(stride) * 0.42;
            armRRotX = Math.sin(stride) * 0.42;
          } else {
            this.aiPhase = 'look';
          }
        } else if (this.aiPhase === 'hop') {
          const h = Math.abs(Math.sin(elapsed * 6.8));
          hopY = h * 0.24;
          armLRotZ = h * 1.5;
          armRRotZ = -h * 1.5;
        } else {
          headRotY = Math.sin(elapsed * 1.8) * 0.32;
          headTiltZ = Math.cos(elapsed * 1.5) * 0.09;
        }
      }

      this.heroChar.position.x = -0.22 + this.charX;
      u.mover.position.y = hopY;
      u.mover.rotation.y = bodyRotY;
      u.torsoGroup.rotation.z = bodyTiltZ;
      u.headGroup.rotation.y = headRotY;
      u.headGroup.rotation.z = headTiltZ;
      u.armL.rotation.z = armLRotZ;
      u.armR.rotation.z = armRRotZ;
      u.armL.rotation.x = armLRotX;
      u.armR.rotation.x = armRRotX;
      u.legL.position.z = 0.03 + Math.sin(legLRotX) * 0.10;
      u.legR.position.z = 0.03 + Math.sin(legRRotX) * 0.10;
    }

    _animate() {
      if (this.disposed) return;
      requestAnimationFrame(this._animate);

      const dt = Math.min(0.05, this.clock.getDelta());
      const elapsed = this.clock.elapsedTime;

      // Smooth damped camera orbit
      this.yaw += (this.targetYaw - this.yaw) * Math.min(1, dt * 10);
      this.pitch += (this.targetPitch - this.pitch) * Math.min(1, dt * 10);
      this.distance += (this.targetDistance - this.distance) * Math.min(1, dt * 10);

      const lookTarget = new THREE.Vector3(0, 0.95, 0.15);
      this.camera.position.set(
        lookTarget.x + Math.sin(this.yaw) * Math.cos(this.pitch) * this.distance,
        lookTarget.y + Math.sin(this.pitch) * this.distance,
        lookTarget.z + Math.cos(this.yaw) * Math.cos(this.pitch) * this.distance
      );
      this.camera.lookAt(lookTarget);

      // Update hero character AI & ridge snowman
      this._updateCharacterAI(dt, elapsed);

      if (this.ridgeSnowman && this.ridgeSnowman.userData.armR) {
        this.ridgeSnowman.userData.armR.rotation.z = Math.sin(elapsed * 2.2) * 0.12;
        this.ridgeSnowman.rotation.z = Math.sin(elapsed * 1.4) * 0.025;
      }

      if (this.treeStars && this.treeStars.length > 0) {
        for (let i = 0; i < this.treeStars.length; i++) {
          const st = this.treeStars[i];
          st.rotation.y = elapsed * 0.8 + i;
          if (st.material) {
            st.material.emissiveIntensity = 0.35 + Math.sin(elapsed * 3.0 + i) * 0.22;
          }
        }
      }

      // Gently float unopened gifts
      for (let i = 0; i < this.giftMeshes.length; i++) {
        const gm = this.giftMeshes[i];
        if (!gm.userData.isOpened) {
          gm.position.y =
            gm.userData.baseY + Math.abs(Math.sin(elapsed * 2.6 + gm.userData.phase)) * 0.055;
          if (gm.userData.halo) {
            const s = 0.95 + Math.sin(elapsed * 3.8 + gm.userData.phase) * 0.12;
            gm.userData.halo.scale.setScalar(s);
          }
        }
      }

      // Update 3D Snowfall
      if (this.snowPoints && this.snowPoints.visible) {
        const posAttr = this.snowPoints.geometry.attributes.position;
        const arr = posAttr.array;
        for (let i = 0; i < this.snowCount; i++) {
          const v = this.snowVel[i];
          arr[i * 3 + 1] -= v.vy * dt;
          arr[i * 3] += Math.sin(elapsed * 0.8 + v.drift) * dt * 0.24;
          if (arr[i * 3 + 1] < -0.2) {
            arr[i * 3 + 1] = 7.6;
          }
        }
        posAttr.needsUpdate = true;
      }

      // Update rising golden sparkles
      if (this.sparklePoints) {
        const spAttr = this.sparklePoints.geometry.attributes.position;
        const sArr = spAttr.array;
        for (let i = 0; i < this.sparkleCount; i++) {
          sArr[i * 3 + 1] += dt * 0.28;
          if (sArr[i * 3 + 1] > 3.6) sArr[i * 3 + 1] = 0.15;
        }
        spAttr.needsUpdate = true;
        this.sparkleMat.opacity = 0.52 + Math.sin(elapsed * 3.2) * 0.25;
      }

      // Update celebration confetti bursts
      for (let i = this.burstParticles.length - 1; i >= 0; i--) {
        const bp = this.burstParticles[i];
        bp.life -= dt;
        if (bp.life <= 0) {
          this.fxGroup.remove(bp.mesh);
          this.burstParticles.splice(i, 1);
          continue;
        }
        bp.vy -= 6.8 * dt;
        bp.mesh.position.x += bp.vx * dt;
        bp.mesh.position.y += bp.vy * dt;
        bp.mesh.position.z += bp.vz * dt;
        bp.mesh.scale.setScalar(Math.max(0.01, bp.life));
      }

      this.renderer.render(this.scene, this.camera);
    }

    _onResize() {
      if (this.disposed || !this.container) return;
      const w = Math.max(200, this.container.clientWidth || window.innerWidth);
      const h = Math.max(200, this.container.clientHeight || window.innerHeight);
      this.camera.aspect = w / h;
      this.camera.updateProjectionMatrix();
      this.renderer.setSize(w, h);
    }

    dispose() {
      this.disposed = true;
      if (this.resizeObserver) this.resizeObserver.disconnect();
      if (this.renderer) this.renderer.dispose();
    }
  }

  window.GiftMountain3D = {
    mount: function (id, container, initialState) {
      if (instances.has(id)) {
        instances.get(id).dispose();
      }
      const inst = new StageInstance(container);
      instances.set(id, inst);
      if (initialState) inst.updateState(initialState);
    },
    update: function (id, stateJson) {
      const inst = instances.get(id);
      if (!inst) return;
      const parsed = typeof stateJson === 'string' ? JSON.parse(stateJson) : stateJson;
      inst.updateState(parsed);
    },
    orbit: function (id, dx, dy) {
      const inst = instances.get(id);
      if (inst) inst.orbit(dx, dy);
    },
    zoom: function (id, delta) {
      const inst = instances.get(id);
      if (inst) inst.zoom(delta);
    },
    resetCamera: function (id) {
      const inst = instances.get(id);
      if (inst) inst.resetCamera();
    },
    hitTest: function (id, normX, normY) {
      const inst = instances.get(id);
      return inst ? inst.hitTest(normX, normY) : '';
    },
    unmount: function (id) {
      const inst = instances.get(id);
      if (inst) {
        inst.dispose();
        instances.delete(id);
      }
    },
  };
})();
