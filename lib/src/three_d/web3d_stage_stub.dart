import 'package:flutter/widgets.dart';

typedef Web3DHitCallback = void Function(String hitResult);

class Web3DStageController {
  void updateState(String stateJson) {}
  void orbit(double dx, double dy) {}
  void zoom(double delta) {}
  void resetCamera() {}
  Future<String> hitTest(double normX, double normY) async => '';
}

Widget? buildPlatformWeb3DStage({
  required String viewId,
  required String initialStateJson,
  required Web3DStageController controller,
  required VoidCallback onReady,
  VoidCallback? onUnavailable,
}) {
  return null;
}
