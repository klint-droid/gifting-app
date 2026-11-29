import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_mountain/main.dart';
import 'package:gift_mountain/src/data/catalog_data.dart';
import 'package:gift_mountain/src/data/gift_mountain_repository.dart';
import 'package:gift_mountain/src/models/gift_mountain_models.dart';
import 'package:gift_mountain/src/state/app_controller.dart';
import 'package:gift_mountain/src/three_d/glb_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('glTF 2.0 (.glb) 3D Asset Pipeline', () {
    test('loads and parses generated character, gift, and environment .glb models', () {
      final requiredAssets = <String>[
        'assets/models/characters/elf.glb',
        'assets/models/characters/santa.glb',
        'assets/models/characters/reindeer.glb',
        'assets/models/accessories/acc_santa_hat.glb',
        'assets/models/gifts/present_classic.glb',
        'assets/models/gifts/snow_globe.glb',
        'assets/models/environment/mountain_base.glb',
        'assets/models/environment/pine_tree.glb',
      ];

      for (final relPath in requiredAssets) {
        final file = File(relPath);
        expect(file.existsSync(), isTrue, reason: 'Missing $relPath');
        final raw = file.readAsBytesSync();
        final byteData = ByteData.sublistView(Uint8List.fromList(raw));
        final model = GlbLoader.parseBytes(relPath, byteData);

        expect(model.primitives, isNotEmpty, reason: '$relPath has no meshes');
        expect(model.height, greaterThan(0.1));
        for (final prim in model.primitives) {
          expect(prim.vertexCount, greaterThan(0));
          expect(prim.triangleCount, greaterThan(0));
          expect(prim.positions.length, equals(prim.normals.length));
        }
      }
    });
  });

  group('3D Gift Placement & Moderation Rules', () {
    test('places 18 gifts around the mountain without overlapping or blocking character', () {
      final placed = <GiftItem>[];
      for (int i = 0; i < 18; i++) {
        final pos = GiftPlacementPlanner.computeNextPosition(placed);
        // Must stay clear of owner character at (-1.35, 0.95)
        final distToOwner = math.sqrt(
          math.pow(pos.x - (-1.35), 2) + math.pow(pos.z - 0.95, 2),
        );
        expect(distToOwner, greaterThanOrEqualTo(0.62));

        for (final existing in placed) {
          final sep = math.sqrt(
            math.pow(pos.x - existing.position.x, 2) +
                math.pow(pos.y - existing.position.y, 2) +
                math.pow(pos.z - existing.position.z, 2),
          );
          expect(sep, greaterThanOrEqualTo(0.42));
        }

        placed.add(
          GiftItem(
            giftId: 'g_$i',
            mountainId: 'mtn_1',
            senderName: 'Friend $i',
            isAnonymous: false,
            giftType: 'present_classic',
            giftAssetPath: 'assets/models/gifts/present_classic.glb',
            accentColorHex: '#DC2626',
            messageCategory: 'Warm Wish',
            message: 'Merry Christmas!',
            isOpened: false,
            isArchived: false,
            position: pos,
            createdAt: DateTime.now(),
          ),
        );
      }
    });

    test('enforces privacy & content moderation rules on gift submission', () {
      const strictPrivacy = MountainPrivacySettings(
        isPublicLinkEnabled: true,
        allowAnonymousGifts: false,
        allowMessageFreeGifts: false,
        maxMessageLength: 50,
      );

      expect(
        ModerationValidator.validateGiftSubmission(
          privacy: strictPrivacy,
          senderName: '',
          isAnonymous: true,
          message: 'Happy Holidays!',
        ),
        isNotNull,
      );

      expect(
        ModerationValidator.validateGiftSubmission(
          privacy: strictPrivacy,
          senderName: 'Maya',
          isAnonymous: false,
          message: '',
        ),
        isNotNull,
      );

      expect(
        ModerationValidator.validateGiftSubmission(
          privacy: strictPrivacy,
          senderName: 'Maya',
          isAnonymous: false,
          message: 'Merry Christmas and warmest wishes!',
        ),
        isNull,
      );
    });
  });

  group('Gift Mountain Widget Experience', () {
    testWidgets('renders 3D mountain world, toggles visitor view, and submits a gift without login',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 820));
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repo = await LocalDemoGiftMountainRepository.create();
      final controller = GiftMountainController(
        repository: repo,
        glbLoader: GlbLoader(),
      );

      await tester.pumpWidget(GiftMountainApp(controller: controller));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Klint's Gift Mountain header & Owner controls load with zero hardcoded gifts
      expect(find.text("Klint's Gift Mountain"), findsWidgets);
      expect(find.text('Open Gifts (0)'), findsOneWidget);

      // Switch to Visitor View (simulating a friend opening the link without registering)
      await tester.tap(find.text('Owner View'));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Send Gift to Klint'), findsOneWidget);

      // Submit a new gift via the controller/visitor flow and verify mountain grows
      final err = await controller.submitVisitorGift(
        giftAsset: GiftMountainCatalog.defaultGifts.first,
        accentColorHex: '#DC2626',
        senderName: 'Clara',
        isAnonymous: false,
        messageCategory: 'Christmas Greeting',
        message: 'Merry Christmas Klint! Love your 3D snowy mountain!',
      );
      expect(err, isNull);
      await tester.pump(const Duration(milliseconds: 250));

      expect(controller.visibleGifts.length, equals(1));
      expect(find.text('1 Gifts'), findsOneWidget);

      controller.dispose();
      await tester.binding.setSurfaceSize(null);
    });
  });
}
