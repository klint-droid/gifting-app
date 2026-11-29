import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

import '../data/catalog_data.dart';
import '../models/gift_mountain_models.dart';
import 'glb_loader.dart';
import 'web3d_stage.dart';

class _ProjectedGiftHit {
  const _ProjectedGiftHit({
    required this.gift,
    required this.center,
    required this.radius,
    required this.depth,
  });

  final GiftItem gift;
  final Offset center;
  final double radius;
  final double depth;
}

class _ProjectedActorHit {
  const _ProjectedActorHit({
    required this.id,
    required this.center,
    required this.radius,
  });

  final String id;
  final Offset center;
  final double radius;
}

class _SnowParticle {
  const _SnowParticle({
    required this.x,
    required this.yPhase,
    required this.z,
    required this.speed,
    required this.size,
    required this.drift,
  });

  final double x;
  final double yPhase;
  final double z;
  final double speed;
  final double size;
  final double drift;
}

class _SceneInstance {
  const _SceneInstance({
    required this.model,
    required this.transform,
    this.tintOverride,
    this.emissiveBoost = 0.0,
  });

  final GlbModel model;
  final vm.Matrix4 transform;
  final Color? tintOverride;
  final double emissiveBoost;
}

class _SortedTri {
  _SortedTri({
    required this.depth,
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.argb,
  });

  final double depth;
  final double x0;
  final double y0;
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final int argb;
}

int _packArgb(int a, int r, int g, int b) =>
    ((a & 0xFF) << 24) |
    ((r & 0xFF) << 16) |
    ((g & 0xFF) << 8) |
    (b & 0xFF);

/// Interactive 3D Christmas World viewport rendering `.glb` characters,
/// modular `.glb` outfits/accessories, growing `.glb` Gift Mountain, pine
/// trees, cabin, Santa host, snowfall, and 3D tap hit-testing.
class GiftMountain3DScene extends StatefulWidget {
  const GiftMountain3DScene({
    super.key,
    required this.glbLoader,
    required this.mountain,
    required this.gifts,
    required this.reaction,
    this.reactionNonce = 0,
    this.highlightedGift,
    this.onGiftTap,
    this.onCharacterTap,
    this.onSantaTap,
  });

  final GlbLoader glbLoader;
  final GiftMountain mountain;
  final List<GiftItem> gifts;
  final CharacterReaction reaction;
  final int reactionNonce;
  final GiftItem? highlightedGift;
  final ValueChanged<GiftItem>? onGiftTap;
  final VoidCallback? onCharacterTap;
  final VoidCallback? onSantaTap;

  @override
  State<GiftMountain3DScene> createState() => _GiftMountain3DSceneState();
}

class _GiftMountain3DSceneState extends State<GiftMountain3DScene>
    with SingleTickerProviderStateMixin {
  static int _viewCounter = 0;

  late final AnimationController _ticker;
  late final List<_SnowParticle> _snowParticles;
  late final String _web3dViewId;
  final Web3DStageController _web3dCtrl = Web3DStageController();
  bool _web3dReady = false;
  bool _web3dDisabled = false;

  double _yaw = 0.06;
  double _pitch = 0.34;
  double _distance = 5.35;
  double _baseScaleDistance = 5.35;
  Offset? _lastFocalPoint;

  final List<_ProjectedGiftHit> _giftHits = <_ProjectedGiftHit>[];
  final List<_ProjectedActorHit> _actorHits = <_ProjectedActorHit>[];

  @override
  void initState() {
    super.initState();
    _viewCounter += 1;
    _web3dViewId = 'stage_$_viewCounter';
    final rng = math.Random(20261225);
    _snowParticles = List<_SnowParticle>.generate(140, (_) {
      return _SnowParticle(
        x: (rng.nextDouble() - 0.5) * 7.6,
        yPhase: rng.nextDouble() * 4.5,
        z: (rng.nextDouble() - 0.5) * 6.8,
        speed: 0.45 + rng.nextDouble() * 0.65,
        size: 1.8 + rng.nextDouble() * 3.0,
        drift: rng.nextDouble() * math.pi * 2,
      );
    });

    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant GiftMountain3DScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_web3dReady && !_web3dDisabled) {
      _web3dCtrl.updateState(_encodeWeb3DState());
    }
  }

  String _encodeWeb3DState() {
    final envPreset = GiftMountainCatalog.environmentById(
      widget.mountain.environmentSettings.environmentId,
    );
    return jsonEncode(<String, dynamic>{
      'environment': widget.mountain.environmentSettings.toMap(),
      'envPreset': <String, dynamic>{
        'id': envPreset.id,
        'skyTopHex': envPreset.skyTopHex,
        'skyBottomHex': envPreset.skyBottomHex,
        'snowTintHex': envPreset.snowTintHex,
        'pineTintHex': envPreset.pineTintHex,
        'glowColorHex': envPreset.glowColorHex,
      },
      'character': widget.mountain.characterCustomization.toMap(),
      'gifts': widget.gifts.map((g) => g.toMap()).toList(),
      'reaction': widget.reaction.name,
      'reactionNonce': widget.reactionNonce,
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _resetCamera() {
    if (_web3dReady && !_web3dDisabled) {
      _web3dCtrl.resetCamera();
    }
    setState(() {
      _yaw = 0.06;
      _pitch = 0.34;
      _distance = 5.35;
    });
  }

  void _zoomBy(double delta) {
    if (_web3dReady && !_web3dDisabled) {
      _web3dCtrl.zoom(delta);
    }
    setState(() {
      _distance = (_distance + delta).clamp(3.1, 8.2);
    });
  }

  Future<void> _handleTapUp(TapUpDetails details, BoxConstraints box) async {
    final pos = details.localPosition;
    if (_web3dReady && !_web3dDisabled && box.maxWidth > 1 && box.maxHeight > 1) {
      final hit = await _web3dCtrl.hitTest(
        (pos.dx / box.maxWidth).clamp(0.0, 1.0),
        (pos.dy / box.maxHeight).clamp(0.0, 1.0),
      );
      if (hit.startsWith('gift:')) {
        final giftId = hit.substring(5);
        final match =
            widget.gifts.where((g) => g.giftId == giftId).firstOrNull;
        if (match != null) {
          widget.onGiftTap?.call(match);
          return;
        }
      } else if (hit == 'character') {
        widget.onCharacterTap?.call();
        return;
      }
    }

    // Check gifts front-to-back (smallest camera distance first)
    final sortedGifts = List<_ProjectedGiftHit>.from(_giftHits)
      ..sort((a, b) => a.depth.compareTo(b.depth));
    for (final hit in sortedGifts) {
      if ((pos - hit.center).distance <= math.max(24.0, hit.radius)) {
        widget.onGiftTap?.call(hit.gift);
        return;
      }
    }
    for (final actor in _actorHits) {
      if ((pos - actor.center).distance <= actor.radius) {
        if (actor.id == 'owner_character') {
          widget.onCharacterTap?.call();
          return;
        } else if (actor.id == 'santa_host') {
          widget.onSantaTap?.call();
          return;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final envPreset = GiftMountainCatalog.environmentById(
      widget.mountain.environmentSettings.environmentId,
    );
    final Widget? web3dWidget = _web3dDisabled
        ? null
        : buildPlatformWeb3DStage(
            viewId: _web3dViewId,
            initialStateJson: _encodeWeb3DState(),
            controller: _web3dCtrl,
            onReady: () {
              if (mounted && !_web3dReady) {
                setState(() => _web3dReady = true);
              }
            },
            onUnavailable: () {
              if (mounted && !_web3dDisabled) {
                setState(() => _web3dDisabled = true);
              }
            },
          );

    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ?web3dWidget,
          if (web3dWidget == null || !_web3dReady)
            AnimatedBuilder(
              animation: _ticker,
              builder: (context, _) {
                final elapsedSec = _ticker.value * 60.0;
                return CustomPaint(
                  painter: _GiftMountainScenePainter(
                    glbLoader: widget.glbLoader,
                    mountain: widget.mountain,
                    envPreset: envPreset,
                    gifts: widget.gifts,
                    highlightedGiftId: widget.highlightedGift?.giftId,
                    reaction: widget.reaction,
                    yaw: _yaw,
                    pitch: _pitch,
                    distance: _distance,
                    timeSec: elapsedSec,
                    snowParticles: _snowParticles,
                    outGiftHits: _giftHits,
                    outActorHits: _actorHits,
                  ),
                  size: Size.infinite,
                );
              },
            ),
          Semantics(
            label:
                'Interactive 3D Gift Mountain scene for ${widget.mountain.ownerDisplayName}. '
                'Drag to rotate camera, pinch or scroll to zoom, tap any 3D gift to inspect or open.',
            child: Listener(
              onPointerSignal: (event) {
                if (event is PointerScrollEvent) {
                  _zoomBy(event.scrollDelta.dy * 0.0035);
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapUp: (details) => _handleTapUp(details, constraints),
                onScaleStart: (details) {
                  _baseScaleDistance = _distance;
                  _lastFocalPoint = details.localFocalPoint;
                },
                onScaleUpdate: (details) {
                  if (_lastFocalPoint != null) {
                    final delta = details.localFocalPoint - _lastFocalPoint!;
                    if (_web3dReady && !_web3dDisabled) {
                      _web3dCtrl.orbit(delta.dx, delta.dy);
                    }
                    setState(() {
                      _yaw -= delta.dx * 0.0085;
                      _pitch = (_pitch + delta.dy * 0.0065).clamp(0.10, 0.88);
                      _lastFocalPoint = details.localFocalPoint;
                    });
                  }
                  if ((details.scale - 1.0).abs() > 0.01) {
                    final nextDist =
                        (_baseScaleDistance / details.scale).clamp(3.1, 8.2);
                    if (_web3dReady && !_web3dDisabled) {
                      _web3dCtrl.zoom((nextDist - _distance) * 1.1);
                    }
                    setState(() => _distance = nextDist);
                  }
                },
              ),
            ),
          ),
          // Camera quick controls positioned as a vertical pill on the right edge
          Positioned(
            right: 14,
            bottom: 104,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xBF0A192F),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: 'Zoom in 3D camera',
                    constraints:
                        const BoxConstraints(minWidth: 46, minHeight: 46),
                    icon: const Icon(Icons.add_rounded, color: Colors.white),
                    onPressed: () => _zoomBy(-0.55),
                  ),
                  IconButton(
                    tooltip: 'Zoom out 3D camera',
                    constraints:
                        const BoxConstraints(minWidth: 46, minHeight: 46),
                    icon: const Icon(Icons.remove_rounded, color: Colors.white),
                    onPressed: () => _zoomBy(0.55),
                  ),
                  IconButton(
                    tooltip: 'Reset 3D camera angle',
                    constraints:
                        const BoxConstraints(minWidth: 46, minHeight: 46),
                    icon: const Icon(
                      Icons.center_focus_strong_rounded,
                      color: Colors.white,
                    ),
                    onPressed: _resetCamera,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GiftMountainScenePainter extends CustomPainter {
  _GiftMountainScenePainter({
    required this.glbLoader,
    required this.mountain,
    required this.envPreset,
    required this.gifts,
    required this.highlightedGiftId,
    required this.reaction,
    required this.yaw,
    required this.pitch,
    required this.distance,
    required this.timeSec,
    required this.snowParticles,
    required this.outGiftHits,
    required this.outActorHits,
  });

  final GlbLoader glbLoader;
  final GiftMountain mountain;
  final EnvironmentPreset envPreset;
  final List<GiftItem> gifts;
  final String? highlightedGiftId;
  final CharacterReaction reaction;
  final double yaw;
  final double pitch;
  final double distance;
  final double timeSec;
  final List<_SnowParticle> snowParticles;
  final List<_ProjectedGiftHit> outGiftHits;
  final List<_ProjectedActorHit> outActorHits;

  @override
  void paint(Canvas canvas, Size size) {
    outGiftHits.clear();
    outActorHits.clear();
    if (size.width <= 1 || size.height <= 1) return;

    final skyTop = colorFromHex(envPreset.skyTopHex);
    final skyBottom = colorFromHex(envPreset.skyBottomHex);
    final snowTint = colorFromHex(envPreset.snowTintHex);
    final pineTint = colorFromHex(envPreset.pineTintHex);
    final glowColor = colorFromHex(envPreset.glowColorHex);

    // 1. Festive twilight sky gradient + aurora + distant winter hills
    final skyRect = Offset.zero & size;
    final skyPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(size.width * 0.5, 0),
        Offset(size.width * 0.5, size.height),
        <Color>[
          skyTop,
          skyBottom,
          Color.lerp(skyBottom, snowTint, 0.26)!,
        ],
        const <double>[0.0, 0.62, 1.0],
      );
    canvas.drawRect(skyRect, skyPaint);
    _drawTwinklingStarsAndAurora(canvas, size, glowColor);

    // Distant snowy valley silhouettes for rich winter depth
    final horizonY = size.height * 0.64;
    final backHills = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, horizonY + 18)
      ..quadraticBezierTo(
        size.width * 0.22,
        horizonY - 48,
        size.width * 0.48,
        horizonY + 8,
      )
      ..quadraticBezierTo(
        size.width * 0.76,
        horizonY - 56,
        size.width,
        horizonY + 14,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      backHills,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, horizonY - 50),
          Offset(0, size.height),
          <Color>[
            Color.lerp(skyBottom, snowTint, 0.22)!.withValues(alpha: 0.55),
            Color.lerp(skyTop, Colors.black, 0.28)!.withValues(alpha: 0.85),
          ],
        ),
    );

    // 2. Build View & Perspective Projection matrices
    final target = vm.Vector3(0.0, 0.72, 0.05);
    final eye = vm.Vector3(
      target.x + math.sin(yaw) * math.cos(pitch) * distance,
      target.y + math.sin(pitch) * distance,
      target.z + math.cos(yaw) * math.cos(pitch) * distance,
    );
    final view = vm.makeViewMatrix(eye, target, vm.Vector3(0.0, 1.0, 0.0));
    final aspect = size.width / size.height;
    const fovY = 42.0 * math.pi / 180.0;
    final focal = 1.0 / math.tan(fovY * 0.5);

    Offset? projectWorldPoint(vm.Vector3 worldPt, {List<double>? outDepth}) {
      final camPt = view.transformed3(vm.Vector3.copy(worldPt));
      if (camPt.z > -0.25) return null;
      final invZ = -1.0 / camPt.z;
      final ndcX = (camPt.x * focal / aspect) * invZ;
      final ndcY = (camPt.y * focal) * invZ;
      outDepth?.add(-camPt.z);
      return Offset(
        (ndcX * 0.5 + 0.5) * size.width,
        (0.5 - ndcY * 0.5) * size.height,
      );
    }

    // Soft snowy horizon glow disc under the island
    final groundCenter2D = projectWorldPoint(vm.Vector3(0.0, -0.08, 0.0));
    if (groundCenter2D != null) {
      canvas.drawOval(
        Rect.fromCenter(
          center: groundCenter2D,
          width: size.width * 0.92,
          height: size.height * 0.34,
        ),
        Paint()
          ..shader = ui.Gradient.radial(
            groundCenter2D,
            size.width * 0.46,
            <Color>[
              glowColor.withValues(alpha: 0.20),
              Colors.transparent,
            ],
          ),
      );
    }

    // 3. Assemble 3D `.glb` scene instances
    final instances = <_SceneInstance>[];
    final envSettings = mountain.environmentSettings;

    // 3a. Snowy Gift Mountain base (.glb)
    final mountainModel =
        glbLoader.getLoaded('assets/models/environment/mountain_base.glb');
    if (mountainModel != null) {
      // Mountain visually grows subtly taller as gifts accumulate!
      final growthScaleY =
          1.05 + math.min(0.45, gifts.length * 0.018);
      final mTransform = vm.Matrix4.identity()
        ..translateByVector3(vm.Vector3(0.0, 0.0, -0.10))
        ..scaleByVector3(vm.Vector3(1.16, growthScaleY, 1.16));
      instances.add(
        _SceneInstance(
          model: mountainModel,
          transform: mTransform,
          tintOverride: snowTint,
        ),
      );
    }

    // 3b. Cozy Christmas Cabin (.glb)
    if (envSettings.showCabin) {
      final cabinModel =
          glbLoader.getLoaded('assets/models/environment/cozy_cabin.glb');
      if (cabinModel != null) {
        final cTransform = vm.Matrix4.identity()
          ..translateByVector3(vm.Vector3(-2.15, 0.0, -1.35))
          ..rotateY(0.52)
          ..scaleByVector3(vm.Vector3.all(0.92));
        instances.add(
          _SceneInstance(model: cabinModel, transform: cTransform),
        );
      }
    }

    // 3c. Candy cane trail markers (.glb)
    final caneModel =
        glbLoader.getLoaded('assets/models/environment/candy_cane_prop.glb');
    if (caneModel != null) {
      for (final side in const <double>[-1.0, 1.0]) {
        final tr = vm.Matrix4.identity()
          ..translateByVector3(vm.Vector3(side * 0.92, 0.0, 1.62))
          ..rotateY(side < 0 ? 0.35 : 2.8)
          ..scaleByVector3(vm.Vector3.all(0.65));
        instances.add(_SceneInstance(model: caneModel, transform: tr));
      }
    }

    // 3d. Semicircle of decorated Christmas pine trees (.glb)
    final treeModel =
        glbLoader.getLoaded('assets/models/environment/pine_tree.glb');
    if (treeModel != null) {
      final count = envSettings.treeDensity.clamp(2, 10);
      for (int i = 0; i < count; i++) {
        final frac = count == 1 ? 0.5 : i / (count - 1);
        final angle = -2.35 + frac * 4.70;
        // Keep front center open so camera sees mountain & character clearly
        if (angle.abs() < 0.68) continue;
        final radius = 2.45 + (i.isEven ? 0.18 : -0.10);
        final tx = math.sin(angle) * radius;
        final tz = math.cos(angle) * radius - 0.15;
        final s = 0.82 + (i % 3) * 0.14;
        final tr = vm.Matrix4.identity()
          ..translateByVector3(vm.Vector3(tx, 0.0, tz))
          ..rotateY(i * 1.1)
          ..scaleByVector3(vm.Vector3.all(s));
        instances.add(
          _SceneInstance(
            model: treeModel,
            transform: tr,
            tintOverride: pineTint,
          ),
        );
      }
    }

    // 3e. Owner's Customized 3D Character + Modular Outfits & Accessories (.glb)
    final cust = mountain.characterCustomization;
    final charAsset = GiftMountainCatalog.characterById(cust.characterId);
    final charModel = glbLoader.getLoaded(charAsset.glbPath);
    final charWorldTransform = _computeCharacterMatrix(
      basePos: vm.Vector3(-1.36, 0.02, 0.96),
      baseRotY: 0.36,
      reaction: reaction,
      timeSec: timeSec,
    );
    if (charModel != null) {
      instances.add(
        _SceneInstance(
          model: charModel,
          transform: charWorldTransform,
          tintOverride: cust.bodyColor,
        ),
      );
      if (cust.outfitId != null) {
        final outfit = GiftMountainCatalog.outfits
            .where((o) => o.id == cust.outfitId)
            .firstOrNull;
        if (outfit != null) {
          final om = glbLoader.getLoaded(outfit.glbPath);
          if (om != null) {
            instances.add(
              _SceneInstance(model: om, transform: charWorldTransform),
            );
          }
        }
      }
      for (final accId in cust.accessoryIds) {
        final acc = GiftMountainCatalog.accessories
            .where((a) => a.id == accId)
            .firstOrNull;
        if (acc != null) {
          final am = glbLoader.getLoaded(acc.glbPath);
          if (am != null) {
            instances.add(
              _SceneInstance(model: am, transform: charWorldTransform),
            );
          }
        }
      }

      final charProj = projectWorldPoint(vm.Vector3(-1.36, 0.62, 0.96));
      if (charProj != null) {
        outActorHits.add(
          _ProjectedActorHit(
            id: 'owner_character',
            center: charProj,
            radius: 44.0,
          ),
        );
      }
    }

    // 3f. Optional Santa Interactive Host (.glb)
    if (envSettings.santaHostEnabled) {
      final santaModel =
          glbLoader.getLoaded('assets/models/characters/santa.glb');
      final santaHat =
          glbLoader.getLoaded('assets/models/accessories/acc_santa_hat.glb');
      if (santaModel != null) {
        final bob = math.sin(timeSec * 2.1 + 1.2) * 0.035;
        final sway = math.sin(timeSec * 1.5) * 0.08;
        final sTransform = vm.Matrix4.identity()
          ..translateByVector3(vm.Vector3(1.46, 0.02 + bob.abs(), 0.94))
          ..rotateY(-0.42 + sway)
          ..scaleByVector3(vm.Vector3.all(1.08));
        instances.add(
          _SceneInstance(model: santaModel, transform: sTransform),
        );
        if (santaHat != null) {
          instances.add(
            _SceneInstance(model: santaHat, transform: sTransform),
          );
        }
        final santaProj = projectWorldPoint(vm.Vector3(1.46, 0.62, 0.94));
        if (santaProj != null) {
          outActorHits.add(
            _ProjectedActorHit(
              id: 'santa_host',
              center: santaProj,
              radius: 44.0,
            ),
          );
        }
      }
    }

    // 3g. Placed 3D Virtual Gifts on the Mountain (.glb)
    for (int i = 0; i < gifts.length; i++) {
      final gift = gifts[i];
      final gModel = glbLoader.getLoaded(gift.giftAssetPath) ??
          glbLoader.getLoaded('assets/models/gifts/present_classic.glb');
      if (gModel == null) continue;

      final isHighlighted = gift.giftId == highlightedGiftId;
      final unopenedFloat = !gift.isOpened
          ? (math.sin(timeSec * 3.0 + i * 0.9) + 1.0) * 0.035
          : 0.0;
      final highlightLift = isHighlighted ? 0.34 : 0.0;
      final spinExtra = isHighlighted ? timeSec * 1.8 : 0.0;
      final scaleMult = isHighlighted ? 1.26 : 1.0;

      final worldCenter = vm.Vector3(
        gift.position.x,
        gift.position.y + unopenedFloat + highlightLift,
        gift.position.z,
      );

      final gTransform = vm.Matrix4.identity()
        ..translateByVector3(worldCenter)
        ..rotateY(gift.position.rotationY + spinExtra)
        ..scaleByVector3(vm.Vector3.all(gift.position.scale * scaleMult));

      instances.add(
        _SceneInstance(
          model: gModel,
          transform: gTransform,
          tintOverride: colorFromHex(gift.accentColorHex),
          emissiveBoost: isHighlighted
              ? 0.25
              : (!gift.isOpened ? 0.08 : 0.0),
        ),
      );

      // Record screen hit target for tap-to-open
      final depths = <double>[];
      final screenCenter = projectWorldPoint(
        vm.Vector3(worldCenter.x, worldCenter.y + 0.22, worldCenter.z),
        outDepth: depths,
      );
      if (screenCenter != null && depths.isNotEmpty) {
        final approxPxRadius =
            (0.32 * focal * size.height * 0.5 / depths.first).clamp(24.0, 56.0);
        outGiftHits.add(
          _ProjectedGiftHit(
            gift: gift,
            center: screenCenter,
            radius: approxPxRadius,
            depth: depths.first,
          ),
        );
      }
    }

    // 4. Transform, light, cull, depth-sort, and batch-render all 3D triangles!
    _renderLitTriangles(
      canvas: canvas,
      size: size,
      instances: instances,
      view: view,
      aspect: aspect,
      focal: focal,
      lightingPreset: envSettings.lightingPreset,
      glowColor: glowColor,
    );

    // 5. Unopened gift sparkle badges & character nametag overlays
    _drawSceneHighlights(canvas, size, glowColor, projectWorldPoint);

    // 6. 3D Perspective Snowfall particles
    if (envSettings.snowIntensity > 0.02) {
      _drawSnowfall(
        canvas: canvas,
        size: size,
        snowIntensity: envSettings.snowIntensity,
        projectWorldPoint: projectWorldPoint,
      );
    }
  }

  vm.Matrix4 _computeCharacterMatrix({
    required vm.Vector3 basePos,
    required double baseRotY,
    required CharacterReaction reaction,
    required double timeSec,
  }) {
    double dy = math.sin(timeSec * 2.4).abs() * 0.03;
    double rotY = baseRotY + math.sin(timeSec * 1.4) * 0.06;
    double tiltZ = 0.0;
    double scaleY = 1.12;
    double scaleXZ = 1.12;

    switch (reaction) {
      case CharacterReaction.idle:
        break;
      case CharacterReaction.wave:
        tiltZ = math.sin(timeSec * 8.0) * 0.12;
        dy = math.sin(timeSec * 4.0).abs() * 0.06;
      case CharacterReaction.jump:
      case CharacterReaction.celebrate:
        final hop = math.sin(timeSec * 7.5).abs();
        dy = hop * 0.28;
        rotY += timeSec * 2.2;
        scaleY = 1.12 + hop * 0.08;
        scaleXZ = 1.12 - hop * 0.04;
      case CharacterReaction.dance:
        tiltZ = math.sin(timeSec * 6.5) * 0.18;
        rotY += math.cos(timeSec * 3.25) * 0.45;
        dy = math.sin(timeSec * 6.5).abs() * 0.12;
      case CharacterReaction.openGift:
      case CharacterReaction.surprised:
        dy = math.sin(timeSec * 6.0).abs() * 0.16;
        scaleY = 1.18;
      case CharacterReaction.shiver:
        tiltZ = math.sin(timeSec * 22.0) * 0.05;
    }

    return vm.Matrix4.identity()
      ..translateByVector3(vm.Vector3(basePos.x, basePos.y + dy, basePos.z))
      ..rotateY(rotY)
      ..rotateZ(tiltZ)
      ..scaleByVector3(vm.Vector3(scaleXZ, scaleY, scaleXZ));
  }

  void _renderLitTriangles({
    required Canvas canvas,
    required Size size,
    required List<_SceneInstance> instances,
    required vm.Matrix4 view,
    required double aspect,
    required double focal,
    required String lightingPreset,
    required Color glowColor,
  }) {
    final sunDirCam = view
        .getRotation()
        .transformed(vm.Vector3(0.48, 0.82, 0.56)..normalize());
    final fillDirCam = view
        .getRotation()
        .transformed(vm.Vector3(-0.62, 0.35, 0.45)..normalize());
    final halfVec = (sunDirCam + vm.Vector3(0.0, 0.0, 1.0))..normalize();

    final warmBoost = lightingPreset == 'golden_hearth' ? 0.12 : 0.04;
    final glowR = glowColor.r;
    final glowG = glowColor.g;
    final glowB = glowColor.b;

    final sortedTris = <_SortedTri>[];
    final halfW = size.width * 0.5;
    final halfH = size.height * 0.5;
    final scaleX = focal / aspect;

    final p0 = vm.Vector3.zero();
    final p1 = vm.Vector3.zero();
    final p2 = vm.Vector3.zero();
    final n0 = vm.Vector3.zero();

    for (final inst in instances) {
      final mv = view * inst.transform;
      final normalMat = vm.Matrix3.copy(mv.getRotation());

      for (final prim in inst.model.primitives) {
        final mat = prim.material;
        final baseColor =
            (mat.isBodyTintable && inst.tintOverride != null)
                ? inst.tintOverride!
                : mat.baseColor;

        final baseR = baseColor.r;
        final baseG = baseColor.g;
        final baseB = baseColor.b;
        final alphaInt = (baseColor.a * 255.0).round().clamp(0, 255);
        final specStrength =
            (1.0 - mat.roughness) * (0.25 + mat.metallic * 0.55);

        final pos = prim.positions;
        final nrm = prim.normals;
        final idx = prim.indices;

        for (int t = 0; t < idx.length; t += 3) {
          final i0 = idx[t] * 3;
          final i1 = idx[t + 1] * 3;
          final i2 = idx[t + 2] * 3;

          p0.setValues(pos[i0], pos[i0 + 1], pos[i0 + 2]);
          p1.setValues(pos[i1], pos[i1 + 1], pos[i1 + 2]);
          p2.setValues(pos[i2], pos[i2 + 1], pos[i2 + 2]);

          mv.transform3(p0);
          mv.transform3(p1);
          mv.transform3(p2);

          // Near-plane clip
          if (p0.z > -0.22 || p1.z > -0.22 || p2.z > -0.22) continue;

          final invZ0 = -1.0 / p0.z;
          final invZ1 = -1.0 / p1.z;
          final invZ2 = -1.0 / p2.z;

          final sx0 = halfW + (p0.x * scaleX * invZ0) * halfW;
          final sy0 = halfH - (p0.y * focal * invZ0) * halfH;
          final sx1 = halfW + (p1.x * scaleX * invZ1) * halfW;
          final sy1 = halfH - (p1.y * focal * invZ1) * halfH;
          final sx2 = halfW + (p2.x * scaleX * invZ2) * halfW;
          final sy2 = halfH - (p2.y * focal * invZ2) * halfH;

          // Screen-space back-face culling (keep two-sided for translucent domes/stars)
          final area2 =
              (sx1 - sx0) * (sy2 - sy0) - (sy1 - sy0) * (sx2 - sx0);
          if (!mat.isBlend && area2 >= 0.0) continue;

          // Average vertex normal in camera space
          n0.setValues(
            nrm[i0] + nrm[i1] + nrm[i2],
            nrm[i0 + 1] + nrm[i1 + 1] + nrm[i2 + 1],
            nrm[i0 + 2] + nrm[i1 + 2] + nrm[i2 + 2],
          );
          normalMat.transform(n0);
          if (n0.length2 > 1e-8) {
            n0.normalize();
          } else {
            n0.setValues(0.0, 1.0, 0.0);
          }

          final ndotl = math.max(0.0, n0.dot(sunDirCam));
          final fill = math.max(0.0, n0.dot(fillDirCam)) * 0.28;
          final ndoth = math.max(0.0, n0.dot(halfVec));
          final spec = math.pow(ndoth, 14.0).toDouble() * specStrength;

          final light = 0.38 + ndotl * 0.62 + fill;
          final r = ((baseR * light) +
                  glowR * (fill * 0.35 + warmBoost) +
                  mat.emissive.x +
                  inst.emissiveBoost +
                  spec)
              .clamp(0.0, 1.0);
          final g = ((baseG * light) +
                  glowG * (fill * 0.30 + warmBoost * 0.7) +
                  mat.emissive.y +
                  inst.emissiveBoost * 0.85 +
                  spec)
              .clamp(0.0, 1.0);
          final b = ((baseB * light) +
                  glowB * (fill * 0.25) +
                  mat.emissive.z +
                  inst.emissiveBoost * 0.35 +
                  spec)
              .clamp(0.0, 1.0);

          final avgCamZ = (p0.z + p1.z + p2.z) * 0.333333; // negative
          sortedTris.add(
            _SortedTri(
              depth: avgCamZ,
              x0: sx0,
              y0: sy0,
              x1: sx1,
              y1: sy1,
              x2: sx2,
              y2: sy2,
              argb: _packArgb(
                alphaInt,
                (r * 255.0).round(),
                (g * 255.0).round(),
                (b * 255.0).round(),
              ),
            ),
          );
        }
      }
    }

    if (sortedTris.isEmpty) return;

    // Sort back-to-front (more negative Z = farther away drawn first)
    sortedTris.sort((a, b) => a.depth.compareTo(b.depth));

    final triCount = sortedTris.length;
    final xy = Float32List(triCount * 6);
    final colors = Int32List(triCount * 3);

    for (int i = 0; i < triCount; i++) {
      final tri = sortedTris[i];
      final pBase = i * 6;
      xy[pBase] = tri.x0;
      xy[pBase + 1] = tri.y0;
      xy[pBase + 2] = tri.x1;
      xy[pBase + 3] = tri.y1;
      xy[pBase + 4] = tri.x2;
      xy[pBase + 5] = tri.y2;

      final cBase = i * 3;
      colors[cBase] = tri.argb;
      colors[cBase + 1] = tri.argb;
      colors[cBase + 2] = tri.argb;
    }

    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      xy,
      colors: colors,
    );
    canvas.drawVertices(
      vertices,
      BlendMode.modulate,
      Paint()..color = const Color(0xFFFFFFFF),
    );
  }

  void _drawTwinklingStarsAndAurora(
    Canvas canvas,
    Size size,
    Color glowColor,
  ) {
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 38; i++) {
      final fx = ((i * 73) % 97) / 97.0;
      final fy = ((i * 41) % 53) / 105.0; // upper half of sky
      final pulse = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(timeSec * 2.2 + i));
      starPaint.color = Colors.white.withValues(alpha: pulse * 0.85);
      canvas.drawCircle(
        Offset(fx * size.width, fy * size.height),
        (i % 3 == 0) ? 2.1 : 1.3,
        starPaint,
      );
    }

    // Subtle festive aurora ribbon across upper sky
    final auroraPath = Path()
      ..moveTo(0, size.height * 0.24)
      ..quadraticBezierTo(
        size.width * 0.32,
        size.height * (0.12 + 0.02 * math.sin(timeSec * 0.7)),
        size.width * 0.66,
        size.height * 0.22,
      )
      ..quadraticBezierTo(
        size.width * 0.86,
        size.height * 0.28,
        size.width,
        size.height * 0.16,
      )
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();

    canvas.drawPath(
      auroraPath,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(size.width, size.height * 0.3),
          <Color>[
            glowColor.withValues(alpha: 0.14),
            const Color(0x2234D399),
            Colors.transparent,
          ],
          const <double>[0.0, 0.55, 1.0],
        ),
    );
  }

  void _drawSceneHighlights(
    Canvas canvas,
    Size size,
    Color glowColor,
    Offset? Function(vm.Vector3, {List<double>? outDepth}) project,
  ) {
    for (final hit in outGiftHits) {
      if (!hit.gift.isOpened || hit.gift.giftId == highlightedGiftId) {
        final pulse = 0.65 + 0.35 * math.sin(timeSec * 4.5);
        canvas.drawCircle(
          hit.center,
          hit.radius * (0.85 + pulse * 0.22),
          Paint()
            ..color = const Color(0xFFFBBF24).withValues(alpha: 0.22 * pulse)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        if (!hit.gift.isOpened) {
          // Crisp "NEW" golden star dot above unopened gifts
          final badgeCenter = Offset(hit.center.dx, hit.center.dy - hit.radius * 0.72);
          canvas.drawCircle(
            badgeCenter,
            6.5,
            Paint()..color = const Color(0xFFFACC15),
          );
          canvas.drawCircle(
            badgeCenter,
            6.5,
            Paint()
              ..color = const Color(0xFF78350F)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        }
      }
    }

    // Owner nameplate pill floating above their character
    final tagPos = project(vm.Vector3(-1.36, 1.38, 0.96));
    if (tagPos != null) {
      final tp = TextPainter(
        text: TextSpan(
          text: mountain.ownerDisplayName,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final pillRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: tagPos,
          width: tp.width + 20,
          height: tp.height + 10,
        ),
        const Radius.circular(14),
      );
      canvas.drawRRect(
        pillRect,
        Paint()..color = const Color(0xBB0F172A),
      );
      canvas.drawRRect(
        pillRect,
        Paint()
          ..color = glowColor.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      tp.paint(
        canvas,
        Offset(tagPos.dx - tp.width * 0.5, tagPos.dy - tp.height * 0.5),
      );
    }
  }

  void _drawSnowfall({
    required Canvas canvas,
    required Size size,
    required double snowIntensity,
    required Offset? Function(vm.Vector3, {List<double>? outDepth})
        projectWorldPoint,
  }) {
    final activeCount =
        (snowParticles.length * snowIntensity.clamp(0.0, 1.0)).round();
    final snowPaint = Paint()..style = PaintingStyle.fill;
    final pt = vm.Vector3.zero();

    for (int i = 0; i < activeCount; i++) {
      final sp = snowParticles[i];
      final y = 3.8 - ((sp.yPhase + timeSec * sp.speed) % 4.1);
      final x = sp.x + math.sin(timeSec * 0.9 + sp.drift) * 0.22;
      pt.setValues(x, y, sp.z);
      final screen = projectWorldPoint(pt);
      if (screen == null) continue;
      if (screen.dx < -10 ||
          screen.dx > size.width + 10 ||
          screen.dy < -10 ||
          screen.dy > size.height + 10) {
        continue;
      }
      snowPaint.color = Colors.white.withValues(alpha: 0.82);
      canvas.drawCircle(screen, sp.size, snowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GiftMountainScenePainter oldDelegate) => true;
}

/// Interactive single-asset `.glb` 3D preview widget that uses
/// `model_viewer_plus` (`<model-viewer>` WebGL) when requested on Web/Mobile,
/// and our fast native `GlbLoader` 360° turntable everywhere (including
/// Windows Desktop, offline mode, and instant customization tinting).
class GlbSingleAssetPreview extends StatefulWidget {
  const GlbSingleAssetPreview({
    super.key,
    required this.glbLoader,
    required this.assetPath,
    required this.title,
    this.tintColor,
    this.extraGlbPaths = const <String>[],
    this.preferNativeModelViewer = false,
    this.height = 240,
  });

  final GlbLoader glbLoader;
  final String assetPath;
  final String title;
  final Color? tintColor;
  final List<String> extraGlbPaths;
  final bool preferNativeModelViewer;
  final double height;

  @override
  State<GlbSingleAssetPreview> createState() => _GlbSingleAssetPreviewState();
}

class _GlbSingleAssetPreviewState extends State<GlbSingleAssetPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;
  double _manualYaw = 0.0;

  bool get _supportsWebGlModelViewer =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _ensureLoaded();
  }

  @override
  void didUpdateWidget(covariant GlbSingleAssetPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath ||
        oldWidget.extraGlbPaths.length != widget.extraGlbPaths.length) {
      _ensureLoaded();
    }
  }

  Future<void> _ensureLoaded() async {
    await widget.glbLoader.preloadAll(<String>[
      widget.assetPath,
      ...widget.extraGlbPaths,
    ]);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.preferNativeModelViewer &&
        _supportsWebGlModelViewer &&
        widget.extraGlbPaths.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: ModelViewer(
          backgroundColor: Colors.transparent,
          src: widget.assetPath,
          alt: widget.title,
          autoRotate: true,
          autoPlay: true,
          cameraControls: true,
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      child: GestureDetector(
        onHorizontalDragUpdate: (d) {
          setState(() => _manualYaw += d.delta.dx * 0.018);
        },
        child: AnimatedBuilder(
          animation: _spin,
          builder: (context, _) {
            final angle = _manualYaw + _spin.value * math.pi * 2;
            return CustomPaint(
              painter: _TurntablePainter(
                glbLoader: widget.glbLoader,
                assetPath: widget.assetPath,
                extraGlbPaths: widget.extraGlbPaths,
                tintColor: widget.tintColor,
                yaw: angle,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _TurntablePainter extends CustomPainter {
  _TurntablePainter({
    required this.glbLoader,
    required this.assetPath,
    required this.extraGlbPaths,
    required this.tintColor,
    required this.yaw,
  });

  final GlbLoader glbLoader;
  final String assetPath;
  final List<String> extraGlbPaths;
  final Color? tintColor;
  final double yaw;

  @override
  void paint(Canvas canvas, Size size) {
    final mainModel = glbLoader.getLoaded(assetPath);
    if (mainModel == null || size.width <= 1 || size.height <= 1) return;

    final centerY = (mainModel.minBounds.y + mainModel.maxBounds.y) * 0.5;
    final modelSpan = math.max(0.55, mainModel.height);
    final camDist = modelSpan * 2.45;

    final target = vm.Vector3(0.0, centerY, 0.0);
    final eye = vm.Vector3(
      math.sin(yaw) * camDist,
      centerY + modelSpan * 0.32,
      math.cos(yaw) * camDist,
    );
    final view = vm.makeViewMatrix(eye, target, vm.Vector3(0.0, 1.0, 0.0));
    final aspect = size.width / size.height;
    const focal = 2.4;

    // Pedestal glow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.84),
        width: size.width * 0.52,
        height: 24,
      ),
      Paint()..color = const Color(0x33FBBF24),
    );

    final models = <GlbModel>[
      mainModel,
      ...extraGlbPaths
          .map(glbLoader.getLoaded)
          .whereType<GlbModel>(),
    ];

    final sun = vm.Vector3(0.45, 0.78, 0.65)..normalize();
    final tris = <_SortedTri>[];
    final halfW = size.width * 0.5;
    final halfH = size.height * 0.5;
    final scaleX = focal / aspect;
    final rotMat = vm.Matrix3.copy(view.getRotation());

    final p0 = vm.Vector3.zero();
    final p1 = vm.Vector3.zero();
    final p2 = vm.Vector3.zero();
    final n0 = vm.Vector3.zero();

    for (final mdl in models) {
      for (final prim in mdl.primitives) {
        final mat = prim.material;
        final c = (mat.isBodyTintable && tintColor != null)
            ? tintColor!
            : mat.baseColor;
        final pos = prim.positions;
        final nrm = prim.normals;
        final idx = prim.indices;

        for (int t = 0; t < idx.length; t += 3) {
          final i0 = idx[t] * 3;
          final i1 = idx[t + 1] * 3;
          final i2 = idx[t + 2] * 3;

          p0.setValues(pos[i0], pos[i0 + 1], pos[i0 + 2]);
          p1.setValues(pos[i1], pos[i1 + 1], pos[i1 + 2]);
          p2.setValues(pos[i2], pos[i2 + 1], pos[i2 + 2]);

          view.transform3(p0);
          view.transform3(p1);
          view.transform3(p2);

          if (p0.z > -0.15 || p1.z > -0.15 || p2.z > -0.15) continue;

          final invZ0 = -1.0 / p0.z;
          final invZ1 = -1.0 / p1.z;
          final invZ2 = -1.0 / p2.z;

          final sx0 = halfW + (p0.x * scaleX * invZ0) * halfW;
          final sy0 = halfH - (p0.y * focal * invZ0) * halfH;
          final sx1 = halfW + (p1.x * scaleX * invZ1) * halfW;
          final sy1 = halfH - (p1.y * focal * invZ1) * halfH;
          final sx2 = halfW + (p2.x * scaleX * invZ2) * halfW;
          final sy2 = halfH - (p2.y * focal * invZ2) * halfH;

          final area2 =
              (sx1 - sx0) * (sy2 - sy0) - (sy1 - sy0) * (sx2 - sx0);
          if (!mat.isBlend && area2 >= 0.0) continue;

          n0.setValues(
            nrm[i0] + nrm[i1] + nrm[i2],
            nrm[i0 + 1] + nrm[i1 + 1] + nrm[i2 + 1],
            nrm[i0 + 2] + nrm[i1 + 2] + nrm[i2 + 2],
          );
          rotMat.transform(n0);
          if (n0.length2 > 1e-8) n0.normalize();

          final light = 0.42 + math.max(0.0, n0.dot(sun)) * 0.65;
          tris.add(
            _SortedTri(
              depth: (p0.z + p1.z + p2.z) * 0.333333,
              x0: sx0,
              y0: sy0,
              x1: sx1,
              y1: sy1,
              x2: sx2,
              y2: sy2,
              argb: _packArgb(
                (c.a * 255).round(),
                ((c.r * light + mat.emissive.x).clamp(0.0, 1.0) * 255).round(),
                ((c.g * light + mat.emissive.y).clamp(0.0, 1.0) * 255).round(),
                ((c.b * light + mat.emissive.z).clamp(0.0, 1.0) * 255).round(),
              ),
            ),
          );
        }
      }
    }

    if (tris.isEmpty) return;
    tris.sort((a, b) => a.depth.compareTo(b.depth));

    final xy = Float32List(tris.length * 6);
    final cols = Int32List(tris.length * 3);
    for (int i = 0; i < tris.length; i++) {
      final t = tris[i];
      xy[i * 6] = t.x0;
      xy[i * 6 + 1] = t.y0;
      xy[i * 6 + 2] = t.x1;
      xy[i * 6 + 3] = t.y1;
      xy[i * 6 + 4] = t.x2;
      xy[i * 6 + 5] = t.y2;
      cols[i * 3] = t.argb;
      cols[i * 3 + 1] = t.argb;
      cols[i * 3 + 2] = t.argb;
    }

    canvas.drawVertices(
      ui.Vertices.raw(ui.VertexMode.triangles, xy, colors: cols),
      BlendMode.modulate,
      Paint()..color = const Color(0xFFFFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _TurntablePainter oldDelegate) =>
      oldDelegate.yaw != yaw ||
      oldDelegate.assetPath != assetPath ||
      oldDelegate.tintColor != tintColor;
}
