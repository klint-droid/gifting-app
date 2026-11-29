import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

@JS('GiftMountain3D.mount')
external void _gmMount(JSString id, web.HTMLElement container, JSAny? initialState);

@JS('GiftMountain3D.update')
external void _gmUpdate(JSString id, JSString stateJson);

@JS('GiftMountain3D.orbit')
external void _gmOrbit(JSString id, JSNumber dx, JSNumber dy);

@JS('GiftMountain3D.zoom')
external void _gmZoom(JSString id, JSNumber delta);

@JS('GiftMountain3D.resetCamera')
external void _gmResetCamera(JSString id);

@JS('GiftMountain3D.hitTest')
external JSString _gmHitTest(JSString id, JSNumber normX, JSNumber normY);

@JS('GiftMountain3D.unmount')
external void _gmUnmount(JSString id);

@JS('eval')
external JSAny? _jsEval(JSString code);

bool _scriptsLoaded = false;
Completer<void>? _scriptsCompleter;

Future<void> _ensureThreeScriptsLoaded() async {
  if (_scriptsLoaded) return;
  if (_scriptsCompleter != null) return _scriptsCompleter!.future;
  _scriptsCompleter = Completer<void>();

  Future<bool> loadScript(List<String> candidates) async {
    for (final src in candidates) {
      final ok = await _tryLoadScript(src);
      if (ok) return true;
    }
    return false;
  }

  try {
    final hasThree = _jsEval('typeof window.THREE !== "undefined"'.toJS);
    if (hasThree != true.toJS) {
      await loadScript(const <String>[
        'assets/assets/web3d/three.min.js',
        'assets/web3d/three.min.js',
      ]);
    }
    final hasEngine = _jsEval('typeof window.GiftMountain3D !== "undefined"'.toJS);
    if (hasEngine != true.toJS) {
      await loadScript(const <String>[
        'assets/assets/web3d/gift_mountain_scene.js',
        'assets/web3d/gift_mountain_scene.js',
      ]);
    }
    _scriptsLoaded = true;
    _scriptsCompleter?.complete();
  } catch (_) {
    _scriptsCompleter?.complete();
  }
}

Future<bool> _tryLoadScript(String src) {
  final completer = Completer<bool>();
  final script = web.document.createElement('script') as web.HTMLScriptElement;
  script.src = src;
  script.async = false;
  script.onload = ((web.Event _) {
    if (!completer.isCompleted) completer.complete(true);
  }).toJS;
  script.onerror = ((web.Event _) {
    script.remove();
    if (!completer.isCompleted) completer.complete(false);
  }).toJS;
  web.document.head?.appendChild(script);
  return completer.future.timeout(
    const Duration(seconds: 6),
    onTimeout: () => false,
  );
}

class Web3DStageController {
  String? _viewId;
  bool _mounted = false;
  String? _pendingState;

  void _attach(String viewId) {
    _viewId = viewId;
    _mounted = true;
    if (_pendingState != null) {
      _gmUpdate(viewId.toJS, _pendingState!.toJS);
      _pendingState = null;
    }
  }

  void _detach() {
    if (_mounted && _viewId != null) {
      try {
        _gmUnmount(_viewId!.toJS);
      } catch (_) {}
    }
    _mounted = false;
  }

  void updateState(String stateJson) {
    if (_mounted && _viewId != null) {
      try {
        _gmUpdate(_viewId!.toJS, stateJson.toJS);
      } catch (_) {}
    } else {
      _pendingState = stateJson;
    }
  }

  void orbit(double dx, double dy) {
    if (_mounted && _viewId != null) {
      try {
        _gmOrbit(_viewId!.toJS, dx.toJS, dy.toJS);
      } catch (_) {}
    }
  }

  void zoom(double delta) {
    if (_mounted && _viewId != null) {
      try {
        _gmZoom(_viewId!.toJS, delta.toJS);
      } catch (_) {}
    }
  }

  void resetCamera() {
    if (_mounted && _viewId != null) {
      try {
        _gmResetCamera(_viewId!.toJS);
      } catch (_) {}
    }
  }

  Future<String> hitTest(double normX, double normY) async {
    if (!_mounted || _viewId == null) return '';
    try {
      return _gmHitTest(_viewId!.toJS, normX.toJS, normY.toJS).toDart;
    } catch (_) {
      return '';
    }
  }
}

final Set<String> _registeredFactories = <String>{};

Widget? buildPlatformWeb3DStage({
  required String viewId,
  required String initialStateJson,
  required Web3DStageController controller,
  required VoidCallback onReady,
  VoidCallback? onUnavailable,
}) {
  return _Web3DPlatformHost(
    viewId: viewId,
    initialStateJson: initialStateJson,
    controller: controller,
    onReady: onReady,
    onUnavailable: onUnavailable,
  );
}

class _Web3DPlatformHost extends StatefulWidget {
  const _Web3DPlatformHost({
    required this.viewId,
    required this.initialStateJson,
    required this.controller,
    required this.onReady,
    this.onUnavailable,
  });

  final String viewId;
  final String initialStateJson;
  final Web3DStageController controller;
  final VoidCallback onReady;
  final VoidCallback? onUnavailable;

  @override
  State<_Web3DPlatformHost> createState() => _Web3DPlatformHostState();
}

class _Web3DPlatformHostState extends State<_Web3DPlatformHost> {
  late final String _factoryId;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _factoryId = 'gm-web3d-${widget.viewId}';
    _initHost();
  }

  Future<void> _initHost() async {
    await _ensureThreeScriptsLoaded();
    if (!mounted) return;
    final hasEngine = _jsEval('typeof window.GiftMountain3D !== "undefined"'.toJS);
    if (hasEngine != true.toJS) {
      widget.onUnavailable?.call();
      return;
    }

    if (!_registeredFactories.contains(_factoryId)) {
      _registeredFactories.add(_factoryId);
      ui_web.platformViewRegistry.registerViewFactory(_factoryId, (int _) {
        final div = web.document.createElement('div') as web.HTMLDivElement;
        div.style.width = '100%';
        div.style.height = '100%';
        div.style.pointerEvents = 'none';
        scheduleMicrotask(() {
          if (!mounted) return;
          try {
            _gmMount(widget.viewId.toJS, div, null);
            widget.controller._attach(widget.viewId);
            widget.controller.updateState(widget.initialStateJson);
            widget.onReady();
          } catch (_) {
            widget.onUnavailable?.call();
          }
        });
        return div;
      });
    }

    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  void dispose() {
    widget.controller._detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const SizedBox.expand();
    }
    return HtmlElementView(viewType: _factoryId);
  }
}
