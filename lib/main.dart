import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'firebase_options.dart';
import 'src/data/catalog_data.dart';
import 'src/data/gift_mountain_repository.dart';
import 'src/state/app_controller.dart';
import 'src/three_d/glb_loader.dart';
import 'src/ui/festive_theme.dart';
import 'src/ui/mountain_world_screen.dart';

String? _resolveInitialSlugFromUrl() {
  final fragment = Uri.base.fragment;
  if (fragment.startsWith('/m/') && fragment.length > 3) {
    return ModerationValidator.sanitizeSlug(fragment.substring(3));
  }
  final segments = Uri.base.pathSegments;
  if (segments.length >= 2 && segments[0] == 'm') {
    return ModerationValidator.sanitizeSlug(segments[1]);
  }
  return null;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  GiftMountainRepository repository;
  if (DefaultFirebaseOptions.isConfigured) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    repository = FirestoreGiftMountainRepository();
  } else {
    repository = await LocalDemoGiftMountainRepository.create();
  }

  final controller = GiftMountainController(
    repository: repository,
    glbLoader: GlbLoader(),
    initialSlug: _resolveInitialSlugFromUrl(),
  );

  runApp(GiftMountainApp(controller: controller));
}

class GiftMountainApp extends StatefulWidget {
  const GiftMountainApp({
    super.key,
    required this.controller,
  });

  final GiftMountainController controller;

  @override
  State<GiftMountainApp> createState() => _GiftMountainAppState();
}

class _GiftMountainAppState extends State<GiftMountainApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (context, state) => MountainWorldScreen(
            controller: widget.controller,
            slug: widget.controller.activeSlug ?? '',
          ),
        ),
        GoRoute(
          path: '/m/:slug',
          builder: (context, state) {
            final slug = state.pathParameters['slug'] ?? '';
            return MountainWorldScreen(
              controller: widget.controller,
              slug: slug,
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Gift Mountain',
      debugShowCheckedModeBanner: false,
      theme: FestiveTheme.build(),
      routerConfig: _router,
    );
  }
}
