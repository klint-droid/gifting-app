import 'dart:io' show Platform;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Web3DStageController {
  WebViewController? _webView;
  String? _viewId;
  String? _pendingState;

  void _attach(WebViewController webView, String viewId) {
    _webView = webView;
    _viewId = viewId;
    if (_pendingState != null) {
      updateState(_pendingState!);
      _pendingState = null;
    }
  }

  void updateState(String stateJson) {
    if (_webView == null || _viewId == null) {
      _pendingState = stateJson;
      return;
    }
    final escaped = stateJson
        .replaceAll('\\', '\\\\')
        .replaceAll("'", "\\'")
        .replaceAll('\n', '\\n');
    _webView!.runJavaScript(
      "if (window.GiftMountain3D) window.GiftMountain3D.update('$_viewId', '$escaped');",
    );
  }

  void orbit(double dx, double dy) {
    if (_webView == null || _viewId == null) return;
    _webView!.runJavaScript(
      "if (window.GiftMountain3D) window.GiftMountain3D.orbit('$_viewId', $dx, $dy);",
    );
  }

  void zoom(double delta) {
    if (_webView == null || _viewId == null) return;
    _webView!.runJavaScript(
      "if (window.GiftMountain3D) window.GiftMountain3D.zoom('$_viewId', $delta);",
    );
  }

  void resetCamera() {
    if (_webView == null || _viewId == null) return;
    _webView!.runJavaScript(
      "if (window.GiftMountain3D) window.GiftMountain3D.resetCamera('$_viewId');",
    );
  }

  Future<String> hitTest(double normX, double normY) async {
    if (_webView == null || _viewId == null) return '';
    try {
      final result = await _webView!.runJavaScriptReturningResult(
        "window.GiftMountain3D ? window.GiftMountain3D.hitTest('$_viewId', $normX, $normY) : ''",
      );
      final s = result.toString();
      if (s.startsWith('"') && s.endsWith('"') && s.length >= 2) {
        return s.substring(1, s.length - 1);
      }
      return s;
    } catch (_) {
      return '';
    }
  }
}

Widget? buildPlatformWeb3DStage({
  required String viewId,
  required String initialStateJson,
  required Web3DStageController controller,
  required VoidCallback onReady,
  VoidCallback? onUnavailable,
}) {
  if (!Platform.isAndroid && !Platform.isIOS) {
    return null;
  }
  return _MobileWeb3DStage(
    viewId: viewId,
    initialStateJson: initialStateJson,
    controller: controller,
    onReady: onReady,
    onUnavailable: onUnavailable,
  );
}

class _MobileWeb3DStage extends StatefulWidget {
  const _MobileWeb3DStage({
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
  State<_MobileWeb3DStage> createState() => _MobileWeb3DStageState();
}

class _MobileWeb3DStageState extends State<_MobileWeb3DStage> {
  WebViewController? _webViewCtrl;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  Future<void> _initWebView() async {
    try {
      final threeJs = await rootBundle.loadString('assets/web3d/three.min.js');
      final sceneJs =
          await rootBundle.loadString('assets/web3d/gift_mountain_scene.js');
      if (!mounted) return;

      final escapedInit = widget.initialStateJson
          .replaceAll('\\', '\\\\')
          .replaceAll("'", "\\'")
          .replaceAll('\n', '\\n');

      final html = '''
<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>html,body,#stage{margin:0;padding:0;width:100%;height:100%;overflow:hidden;background:transparent;}</style>
</head>
<body>
<div id="stage"></div>
<script>$threeJs</script>
<script>$sceneJs</script>
<script>
  window.addEventListener('DOMContentLoaded', function () {
    if (window.GiftMountain3D) {
      window.GiftMountain3D.mount('${widget.viewId}', document.getElementById('stage'), JSON.parse('$escapedInit'));
    }
  });
</script>
</body>
</html>
''';

      final wv = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0x00000000))
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              if (!mounted) return;
              widget.controller._attach(_webViewCtrl!, widget.viewId);
              widget.onReady();
            },
          ),
        );
      await wv.loadHtmlString(html);
      if (!mounted) return;
      setState(() => _webViewCtrl = wv);
    } catch (_) {
      widget.onUnavailable?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_webViewCtrl == null) {
      return const SizedBox.expand();
    }
    return IgnorePointer(
      child: WebViewWidget(controller: _webViewCtrl!),
    );
  }
}
