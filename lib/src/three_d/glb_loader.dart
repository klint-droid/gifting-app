import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:vector_math/vector_math_64.dart' as vm;

class GlbMaterial {
  const GlbMaterial({
    required this.name,
    required this.baseColor,
    required this.metallic,
    required this.roughness,
    required this.emissive,
    required this.isBlend,
  });

  final String name;
  final Color baseColor;
  final double metallic;
  final double roughness;
  final vm.Vector3 emissive;
  final bool isBlend;

  bool get isBodyTintable => name.contains('body_tintable');
}

class GlbPrimitive {
  const GlbPrimitive({
    required this.partName,
    required this.positions,
    required this.normals,
    required this.indices,
    required this.material,
  });

  final String partName;
  final Float32List positions; // x, y, z triples
  final Float32List normals; // nx, ny, nz triples
  final Uint32List indices; // triangle index triples
  final GlbMaterial material;

  int get vertexCount => positions.length ~/ 3;
  int get triangleCount => indices.length ~/ 3;
}

class GlbModel {
  const GlbModel({
    required this.assetPath,
    required this.primitives,
    required this.minBounds,
    required this.maxBounds,
  });

  final String assetPath;
  final List<GlbPrimitive> primitives;
  final vm.Vector3 minBounds;
  final vm.Vector3 maxBounds;

  double get height => maxBounds.y - minBounds.y;
}

/// Spec-compliant binary glTF 2.0 (.glb) parser that reads mesh geometry,
/// vertex normals, node transforms, and PBR materials directly from bundled
/// `.glb` files and caches them in memory for 60fps 3D scene composition.
class GlbLoader {
  GlbLoader({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<String, Future<GlbModel>> _cache = <String, Future<GlbModel>>{};
  final Map<String, GlbModel> _resolved = <String, GlbModel>{};

  GlbModel? getLoaded(String assetPath) => _resolved[assetPath];

  Future<GlbModel> load(String assetPath) {
    return _cache.putIfAbsent(assetPath, () async {
      final data = await _bundle.load(assetPath);
      final model = parseBytes(assetPath, data);
      _resolved[assetPath] = model;
      return model;
    });
  }

  Future<void> preloadAll(Iterable<String> assetPaths) async {
    await Future.wait(assetPaths.toSet().map(load));
  }

  static GlbModel parseBytes(String assetPath, ByteData bytes) {
    if (bytes.lengthInBytes < 20) {
      throw FormatException('Invalid .glb header in $assetPath');
    }
    final magic = bytes.getUint32(0, Endian.little);
    final version = bytes.getUint32(4, Endian.little);
    if (magic != 0x46546C67 || version != 2) {
      throw FormatException('Unsupported glTF container in $assetPath');
    }

    int offset = 12;
    Map<String, dynamic>? jsonRoot;
    ByteData? binChunk;

    while (offset + 8 <= bytes.lengthInBytes) {
      final chunkLength = bytes.getUint32(offset, Endian.little);
      final chunkType = bytes.getUint32(offset + 4, Endian.little);
      offset += 8;
      if (offset + chunkLength > bytes.lengthInBytes) break;

      if (chunkType == 0x4E4F534A) {
        final strBytes = bytes.buffer.asUint8List(
          bytes.offsetInBytes + offset,
          chunkLength,
        );
        jsonRoot = json.decode(utf8.decode(strBytes)) as Map<String, dynamic>;
      } else if (chunkType == 0x004E4942) {
        binChunk = ByteData.sublistView(bytes, offset, offset + chunkLength);
      }
      offset += chunkLength;
    }

    if (jsonRoot == null || binChunk == null) {
      throw FormatException('Missing JSON or BIN chunk in $assetPath');
    }

    final materialsJson =
        (jsonRoot['materials'] as List<dynamic>? ?? const <dynamic>[]);
    final materials = materialsJson.map((raw) {
      final m = (raw as Map).cast<String, dynamic>();
      final pbr = (m['pbrMetallicRoughness'] as Map?)?.cast<String, dynamic>() ??
          const <String, dynamic>{};
      final factor = (pbr['baseColorFactor'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          const <double>[0.9, 0.9, 0.9, 1.0];
      final emissiveRaw = (m['emissiveFactor'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          const <double>[0.0, 0.0, 0.0];

      final color = Color.fromARGB(
        (factor[3].clamp(0.0, 1.0) * 255).round(),
        (factor[0].clamp(0.0, 1.0) * 255).round(),
        (factor[1].clamp(0.0, 1.0) * 255).round(),
        (factor[2].clamp(0.0, 1.0) * 255).round(),
      );

      return GlbMaterial(
        name: (m['name'] ?? 'mat') as String,
        baseColor: color,
        metallic: ((pbr['metallicFactor'] ?? 0.0) as num).toDouble(),
        roughness: ((pbr['roughnessFactor'] ?? 0.65) as num).toDouble(),
        emissive: vm.Vector3(
          emissiveRaw[0],
          emissiveRaw[1],
          emissiveRaw[2],
        ),
        isBlend: m['alphaMode'] == 'BLEND' || factor[3] < 0.98,
      );
    }).toList();

    final fallbackMat = GlbMaterial(
      name: 'default',
      baseColor: const Color(0xFFE5E7EB),
      metallic: 0.05,
      roughness: 0.65,
      emissive: vm.Vector3.zero(),
      isBlend: false,
    );

    final accessors =
        (jsonRoot['accessors'] as List<dynamic>? ?? const <dynamic>[])
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
    final bufferViews =
        (jsonRoot['bufferViews'] as List<dynamic>? ?? const <dynamic>[])
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
    final meshes = (jsonRoot['meshes'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();
    final nodes = (jsonRoot['nodes'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();

    Float32List readVec3Accessor(int accIdx) {
      final acc = accessors[accIdx];
      final bv = bufferViews[(acc['bufferView'] as num).toInt()];
      final count = (acc['count'] as num).toInt();
      final byteOffset = ((bv['byteOffset'] ?? 0) as num).toInt() +
          ((acc['byteOffset'] ?? 0) as num).toInt();
      final stride = ((bv['byteStride'] ?? 12) as num).toInt();
      final out = Float32List(count * 3);
      for (int i = 0; i < count; i++) {
        final base = byteOffset + i * stride;
        out[i * 3] = binChunk!.getFloat32(base, Endian.little);
        out[i * 3 + 1] = binChunk.getFloat32(base + 4, Endian.little);
        out[i * 3 + 2] = binChunk.getFloat32(base + 8, Endian.little);
      }
      return out;
    }

    Uint32List readIndicesAccessor(int accIdx) {
      final acc = accessors[accIdx];
      final bv = bufferViews[(acc['bufferView'] as num).toInt()];
      final count = (acc['count'] as num).toInt();
      final compType = (acc['componentType'] as num).toInt();
      final byteOffset = ((bv['byteOffset'] ?? 0) as num).toInt() +
          ((acc['byteOffset'] ?? 0) as num).toInt();
      final out = Uint32List(count);
      for (int i = 0; i < count; i++) {
        if (compType == 5121) {
          out[i] = binChunk!.getUint8(byteOffset + i);
        } else if (compType == 5123) {
          out[i] = binChunk!.getUint16(byteOffset + i * 2, Endian.little);
        } else {
          out[i] = binChunk!.getUint32(byteOffset + i * 4, Endian.little);
        }
      }
      return out;
    }

    vm.Matrix4 nodeLocalMatrix(Map<String, dynamic> node) {
      if (node['matrix'] is List) {
        final list = (node['matrix'] as List<dynamic>)
            .map((e) => (e as num).toDouble())
            .toList();
        return vm.Matrix4.fromList(list);
      }
      final tList = (node['translation'] as List<dynamic>?)
          ?.map((e) => (e as num).toDouble())
          .toList();
      final rList = (node['rotation'] as List<dynamic>?)
          ?.map((e) => (e as num).toDouble())
          .toList();
      final sList = (node['scale'] as List<dynamic>?)
          ?.map((e) => (e as num).toDouble())
          .toList();

      final translation = tList != null
          ? vm.Vector3(tList[0], tList[1], tList[2])
          : vm.Vector3.zero();
      final rotation = rList != null
          ? vm.Quaternion(rList[0], rList[1], rList[2], rList[3])
          : vm.Quaternion.identity();
      final scale = sList != null
          ? vm.Vector3(sList[0], sList[1], sList[2])
          : vm.Vector3.all(1.0);

      return vm.Matrix4.compose(translation, rotation, scale);
    }

    final primitives = <GlbPrimitive>[];
    final minB = vm.Vector3(double.infinity, double.infinity, double.infinity);
    final maxB = vm.Vector3(
      double.negativeInfinity,
      double.negativeInfinity,
      double.negativeInfinity,
    );

    void visitNode(int nodeIndex, vm.Matrix4 parentTransform) {
      if (nodeIndex < 0 || nodeIndex >= nodes.length) return;
      final node = nodes[nodeIndex];
      final world = parentTransform * nodeLocalMatrix(node);
      final normalMatrix = vm.Matrix3.copy(world.getRotation());

      if (node['mesh'] != null) {
        final meshIdx = (node['mesh'] as num).toInt();
        final mesh = meshes[meshIdx];
        final partName = (node['name'] ?? mesh['name'] ?? 'part') as String;
        final primList =
            (mesh['primitives'] as List<dynamic>? ?? const <dynamic>[]);

        for (final rawPrim in primList) {
          final prim = (rawPrim as Map).cast<String, dynamic>();
          final attrs = (prim['attributes'] as Map).cast<String, dynamic>();
          final posAcc = (attrs['POSITION'] as num).toInt();
          final rawPos = readVec3Accessor(posAcc);
          final rawNrm = attrs['NORMAL'] != null
              ? readVec3Accessor((attrs['NORMAL'] as num).toInt())
              : Float32List(rawPos.length);

          final transformedPos = Float32List(rawPos.length);
          final transformedNrm = Float32List(rawNrm.length);
          final tmpV = vm.Vector3.zero();
          final tmpN = vm.Vector3.zero();

          for (int v = 0; v < rawPos.length; v += 3) {
            tmpV.setValues(rawPos[v], rawPos[v + 1], rawPos[v + 2]);
            world.transform3(tmpV);
            transformedPos[v] = tmpV.x;
            transformedPos[v + 1] = tmpV.y;
            transformedPos[v + 2] = tmpV.z;

            if (tmpV.x < minB.x) minB.x = tmpV.x;
            if (tmpV.y < minB.y) minB.y = tmpV.y;
            if (tmpV.z < minB.z) minB.z = tmpV.z;
            if (tmpV.x > maxB.x) maxB.x = tmpV.x;
            if (tmpV.y > maxB.y) maxB.y = tmpV.y;
            if (tmpV.z > maxB.z) maxB.z = tmpV.z;

            if (attrs['NORMAL'] != null) {
              tmpN.setValues(rawNrm[v], rawNrm[v + 1], rawNrm[v + 2]);
              normalMatrix.transform(tmpN);
              if (tmpN.length2 > 1e-9) tmpN.normalize();
            } else {
              tmpN.setValues(0.0, 1.0, 0.0);
            }
            transformedNrm[v] = tmpN.x;
            transformedNrm[v + 1] = tmpN.y;
            transformedNrm[v + 2] = tmpN.z;
          }

          final indices = prim['indices'] != null
              ? readIndicesAccessor((prim['indices'] as num).toInt())
              : Uint32List.fromList(
                  List<int>.generate(rawPos.length ~/ 3, (i) => i),
                );
          final matIdx = (prim['material'] as num?)?.toInt();
          final material =
              (matIdx != null && matIdx >= 0 && matIdx < materials.length)
                  ? materials[matIdx]
                  : fallbackMat;

          primitives.add(
            GlbPrimitive(
              partName: partName,
              positions: transformedPos,
              normals: transformedNrm,
              indices: indices,
              material: material,
            ),
          );
        }
      }

      final children =
          (node['children'] as List<dynamic>? ?? const <dynamic>[]);
      for (final c in children) {
        visitNode((c as num).toInt(), world);
      }
    }

    final scenes = (jsonRoot['scenes'] as List<dynamic>? ?? const <dynamic>[]);
    final activeSceneIdx = ((jsonRoot['scene'] ?? 0) as num).toInt();
    if (scenes.isNotEmpty && activeSceneIdx < scenes.length) {
      final scene = (scenes[activeSceneIdx] as Map).cast<String, dynamic>();
      final rootNodes = (scene['nodes'] as List<dynamic>? ?? const <dynamic>[]);
      for (final rn in rootNodes) {
        visitNode((rn as num).toInt(), vm.Matrix4.identity());
      }
    } else {
      for (int i = 0; i < nodes.length; i++) {
        visitNode(i, vm.Matrix4.identity());
      }
    }

    if (!minB.x.isFinite) {
      minB.setZero();
      maxB.setValues(1, 1, 1);
    }

    return GlbModel(
      assetPath: assetPath,
      primitives: primitives,
      minBounds: minB,
      maxBounds: maxB,
    );
  }
}
