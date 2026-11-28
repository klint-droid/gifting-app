"""
Generates spec-compliant binary glTF 2.0 (.glb) 3D models for Gift Mountain:
- 8 cute stylized 3D characters (with 'body_tintable' material support + glTF idle animation)
- 11 modular character outfits & accessories
- 12 festive 3D virtual gift designs
- 4 Christmas environment 3D props (snowy mountain, decorated pine tree, cozy cabin, candy cane)
"""

import json
import math
import os
import struct
from typing import List, Tuple, Dict, Any


Vec3 = Tuple[float, float, float]


def _normalize(v: Vec3) -> Vec3:
    length = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if length < 1e-8:
        return (0.0, 1.0, 0.0)
    return (v[0] / length, v[1] / length, v[2] / length)


def _sub(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _cross(a: Vec3, b: Vec3) -> Vec3:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def _rot_x(v: Vec3, angle: float) -> Vec3:
    c, s = math.cos(angle), math.sin(angle)
    return (v[0], v[1] * c - v[2] * s, v[1] * s + v[2] * c)


def _rot_y(v: Vec3, angle: float) -> Vec3:
    c, s = math.cos(angle), math.sin(angle)
    return (v[0] * c + v[2] * s, v[1], -v[0] * s + v[2] * c)


def _rot_z(v: Vec3, angle: float) -> Vec3:
    c, s = math.cos(angle), math.sin(angle)
    return (v[0] * c - v[1] * s, v[0] * s + v[1] * c, v[2])


class MeshData:
    def __init__(self) -> None:
        self.positions: List[Vec3] = []
        self.normals: List[Vec3] = []
        self.indices: List[int] = []

    def append_transformed(
        self,
        other: "MeshData",
        translate: Vec3 = (0.0, 0.0, 0.0),
        scale: Vec3 = (1.0, 1.0, 1.0),
        rot_xyz: Vec3 = (0.0, 0.0, 0.0),
    ) -> None:
        base = len(self.positions)
        rx, ry, rz = rot_xyz
        sx, sy, sz = scale
        tx, ty, tz = translate
        for p, n in zip(other.positions, other.normals):
            sp = (p[0] * sx, p[1] * sy, p[2] * sz)
            if rx != 0.0:
                sp = _rot_x(sp, rx)
            if ry != 0.0:
                sp = _rot_y(sp, ry)
            if rz != 0.0:
                sp = _rot_z(sp, rz)
            self.positions.append((sp[0] + tx, sp[1] + ty, sp[2] + tz))

            sn = (
                n[0] / (sx if abs(sx) > 1e-5 else 1.0),
                n[1] / (sy if abs(sy) > 1e-5 else 1.0),
                n[2] / (sz if abs(sz) > 1e-5 else 1.0),
            )
            if rx != 0.0:
                sn = _rot_x(sn, rx)
            if ry != 0.0:
                sn = _rot_y(sn, ry)
            if rz != 0.0:
                sn = _rot_z(sn, rz)
            self.normals.append(_normalize(sn))

        for idx in other.indices:
            self.indices.append(base + idx)


def make_sphere(radius: float = 0.5, lat_seg: int = 12, lon_seg: int = 16) -> MeshData:
    m = MeshData()
    for i in range(lat_seg + 1):
        theta = math.pi * i / lat_seg
        sin_t = math.sin(theta)
        cos_t = math.cos(theta)
        for j in range(lon_seg + 1):
            phi = 2.0 * math.pi * j / lon_seg
            nx = sin_t * math.cos(phi)
            ny = cos_t
            nz = sin_t * math.sin(phi)
            m.positions.append((nx * radius, ny * radius, nz * radius))
            m.normals.append(_normalize((nx, ny, nz)))

    for i in range(lat_seg):
        for j in range(lon_seg):
            first = i * (lon_seg + 1) + j
            second = first + lon_seg + 1
            m.indices.extend([first, first + 1, second])
            m.indices.extend([second, first + 1, second + 1])
    return m


def make_cylinder(
    r_bottom: float = 0.5,
    r_top: float = 0.5,
    height: float = 1.0,
    seg: int = 16,
    cap_bottom: bool = True,
    cap_top: bool = True,
) -> MeshData:
    m = MeshData()
    half_h = height * 0.5
    slope = (r_bottom - r_top) / height if height > 1e-6 else 0.0

    # Side ring vertices
    for i in range(seg + 1):
        ang = 2.0 * math.pi * i / seg
        ca, sa = math.cos(ang), math.sin(ang)
        n = _normalize((ca, slope, sa))
        m.positions.append((ca * r_bottom, -half_h, sa * r_bottom))
        m.normals.append(n)
        m.positions.append((ca * r_top, half_h, sa * r_top))
        m.normals.append(n)

    for i in range(seg):
        b0 = i * 2
        t0 = b0 + 1
        b1 = b0 + 2
        t1 = b0 + 3
        m.indices.extend([b0, t0, b1])
        m.indices.extend([b1, t0, t1])

    if cap_bottom and r_bottom > 1e-5:
        center_idx = len(m.positions)
        m.positions.append((0.0, -half_h, 0.0))
        m.normals.append((0.0, -1.0, 0.0))
        for i in range(seg + 1):
            ang = 2.0 * math.pi * i / seg
            m.positions.append((math.cos(ang) * r_bottom, -half_h, math.sin(ang) * r_bottom))
            m.normals.append((0.0, -1.0, 0.0))
        for i in range(seg):
            m.indices.extend([center_idx, center_idx + 1 + i, center_idx + 2 + i])

    if cap_top and r_top > 1e-5:
        center_idx = len(m.positions)
        m.positions.append((0.0, half_h, 0.0))
        m.normals.append((0.0, 1.0, 0.0))
        for i in range(seg + 1):
            ang = 2.0 * math.pi * i / seg
            m.positions.append((math.cos(ang) * r_top, half_h, math.sin(ang) * r_top))
            m.normals.append((0.0, 1.0, 0.0))
        for i in range(seg):
            m.indices.extend([center_idx, center_idx + 2 + i, center_idx + 1 + i])

    return m


def make_box(sx: float = 1.0, sy: float = 1.0, sz: float = 1.0) -> MeshData:
    m = MeshData()
    hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
    faces = [
        # +Z
        ((0.0, 0.0, 1.0), [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]),
        # -Z
        ((0.0, 0.0, -1.0), [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)]),
        # +X
        ((1.0, 0.0, 0.0), [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)]),
        # -X
        ((-1.0, 0.0, 0.0), [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)]),
        # +Y
        ((0.0, 1.0, 0.0), [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)]),
        # -Y
        ((0.0, -1.0, 0.0), [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)]),
    ]
    for normal, verts in faces:
        base = len(m.positions)
        for v in verts:
            m.positions.append(v)
            m.normals.append(normal)
        m.indices.extend([base, base + 1, base + 2, base, base + 2, base + 3])
    return m


def make_torus(major_r: float = 0.35, minor_r: float = 0.08, maj_seg: int = 18, min_seg: int = 10, arc: float = 2.0 * math.pi) -> MeshData:
    m = MeshData()
    for i in range(maj_seg + 1):
        u = arc * i / maj_seg
        cu, su = math.cos(u), math.sin(u)
        for j in range(min_seg + 1):
            v = 2.0 * math.pi * j / min_seg
            cv, sv = math.cos(v), math.sin(v)
            r = major_r + minor_r * cv
            px = r * cu
            py = minor_r * sv
            pz = r * su
            nx = cv * cu
            ny = sv
            nz = cv * su
            m.positions.append((px, py, pz))
            m.normals.append(_normalize((nx, ny, nz)))

    for i in range(maj_seg):
        for j in range(min_seg):
            a = i * (min_seg + 1) + j
            b = a + min_seg + 1
            m.indices.extend([a, a + 1, b])
            m.indices.extend([b, a + 1, b + 1])
    return m


def make_star_3d(outer_r: float = 0.25, inner_r: float = 0.11, depth: float = 0.08, points: int = 5) -> MeshData:
    m = MeshData()
    ring: List[Vec3] = []
    total = points * 2
    for i in range(total):
        ang = math.pi * 0.5 + i * math.pi / points
        r = outer_r if i % 2 == 0 else inner_r
        ring.append((math.cos(ang) * r, math.sin(ang) * r, 0.0))

    front_center = (0.0, 0.0, depth)
    back_center = (0.0, 0.0, -depth)

    for i in range(total):
        p0 = ring[i]
        p1 = ring[(i + 1) % total]
        # Front triangle
        n_front = _normalize(_cross(_sub(p0, front_center), _sub(p1, front_center)))
        b = len(m.positions)
        m.positions.extend([front_center, p0, p1])
        m.normals.extend([n_front, n_front, n_front])
        m.indices.extend([b, b + 1, b + 2])

        # Back triangle
        n_back = _normalize(_cross(_sub(p1, back_center), _sub(p0, back_center)))
        b2 = len(m.positions)
        m.positions.extend([back_center, p1, p0])
        m.normals.extend([n_back, n_back, n_back])
        m.indices.extend([b2, b2 + 1, b2 + 2])
    return m


class GlbBuilder:
    def __init__(self, animated_idle: bool = False) -> None:
        self.materials: List[Dict[str, Any]] = []
        self.mat_cache: Dict[str, int] = {}
        self.parts: List[Tuple[str, MeshData, int]] = []
        self.animated_idle = animated_idle

    def material(
        self,
        name: str,
        rgba: Tuple[float, float, float, float],
        metallic: float = 0.05,
        roughness: float = 0.65,
        emissive: Vec3 = (0.0, 0.0, 0.0),
    ) -> int:
        key = f"{name}:{rgba}:{metallic}:{roughness}:{emissive}"
        if key in self.mat_cache:
            return self.mat_cache[key]
        mat: Dict[str, Any] = {
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorFactor": [round(c, 4) for c in rgba],
                "metallicFactor": round(metallic, 4),
                "roughnessFactor": round(roughness, 4),
            },
        }
        if rgba[3] < 0.999:
            mat["alphaMode"] = "BLEND"
        if any(e > 0.001 for e in emissive):
            mat["emissiveFactor"] = [round(e, 4) for e in emissive]
        idx = len(self.materials)
        self.materials.append(mat)
        self.mat_cache[key] = idx
        return idx

    def add_part(self, name: str, mesh: MeshData, mat_idx: int) -> None:
        if not mesh.positions or not mesh.indices:
            return
        self.parts.append((name, mesh, mat_idx))

    def save(self, filepath: str) -> None:
        os.makedirs(os.path.dirname(filepath), exist_ok=True)
        bin_chunks: List[bytes] = []
        buffer_views: List[Dict[str, Any]] = []
        accessors: List[Dict[str, Any]] = []
        meshes_json: List[Dict[str, Any]] = []
        child_nodes: List[int] = []
        nodes_json: List[Dict[str, Any]] = []

        byte_offset = 0

        def append_bytes(raw: bytes, target: int | None = None) -> int:
            nonlocal byte_offset
            pad = (4 - (len(raw) % 4)) % 4
            padded = raw + (b"\x00" * pad)
            bv: Dict[str, Any] = {
                "buffer": 0,
                "byteOffset": byte_offset,
                "byteLength": len(raw),
            }
            if target is not None:
                bv["target"] = target
            bv_idx = len(buffer_views)
            buffer_views.append(bv)
            bin_chunks.append(padded)
            byte_offset += len(padded)
            return bv_idx

        for part_name, mesh, mat_idx in self.parts:
            # Positions
            min_p = [min(p[k] for p in mesh.positions) for k in range(3)]
            max_p = [max(p[k] for p in mesh.positions) for k in range(3)]
            pos_bytes = b"".join(struct.pack("<fff", *p) for p in mesh.positions)
            pos_bv = append_bytes(pos_bytes, 34962)
            pos_acc = len(accessors)
            accessors.append({
                "bufferView": pos_bv,
                "componentType": 5126,
                "count": len(mesh.positions),
                "type": "VEC3",
                "min": [round(v, 5) for v in min_p],
                "max": [round(v, 5) for v in max_p],
            })

            # Normals
            nrm_bytes = b"".join(struct.pack("<fff", *n) for n in mesh.normals)
            nrm_bv = append_bytes(nrm_bytes, 34962)
            nrm_acc = len(accessors)
            accessors.append({
                "bufferView": nrm_bv,
                "componentType": 5126,
                "count": len(mesh.normals),
                "type": "VEC3",
            })

            # Indices
            if len(mesh.positions) < 65535:
                idx_bytes = b"".join(struct.pack("<H", i) for i in mesh.indices)
                comp_type = 5123
            else:
                idx_bytes = b"".join(struct.pack("<I", i) for i in mesh.indices)
                comp_type = 5125
            idx_bv = append_bytes(idx_bytes, 34963)
            idx_acc = len(accessors)
            accessors.append({
                "bufferView": idx_bv,
                "componentType": comp_type,
                "count": len(mesh.indices),
                "type": "SCALAR",
            })

            mesh_idx = len(meshes_json)
            meshes_json.append({
                "name": part_name,
                "primitives": [{
                    "attributes": {
                        "POSITION": pos_acc,
                        "NORMAL": nrm_acc,
                    },
                    "indices": idx_acc,
                    "material": mat_idx,
                }],
            })

            node_idx = len(nodes_json)
            nodes_json.append({
                "name": part_name,
                "mesh": mesh_idx,
            })
            child_nodes.append(node_idx)

        root_idx = len(nodes_json)
        nodes_json.append({
            "name": "Root",
            "children": child_nodes,
            "translation": [0.0, 0.0, 0.0],
        })

        animations_json: List[Dict[str, Any]] = []
        if self.animated_idle:
            times = [0.0, 0.9, 1.8]
            t_bytes = b"".join(struct.pack("<f", t) for t in times)
            t_bv = append_bytes(t_bytes)
            t_acc = len(accessors)
            accessors.append({
                "bufferView": t_bv,
                "componentType": 5126,
                "count": len(times),
                "type": "SCALAR",
                "min": [0.0],
                "max": [1.8],
            })

            translations = [(0.0, 0.0, 0.0), (0.0, 0.045, 0.0), (0.0, 0.0, 0.0)]
            tr_bytes = b"".join(struct.pack("<fff", *tr) for tr in translations)
            tr_bv = append_bytes(tr_bytes)
            tr_acc = len(accessors)
            accessors.append({
                "bufferView": tr_bv,
                "componentType": 5126,
                "count": len(translations),
                "type": "VEC3",
            })

            animations_json.append({
                "name": "Idle",
                "samplers": [{
                    "input": t_acc,
                    "interpolation": "LINEAR",
                    "output": tr_acc,
                }],
                "channels": [{
                    "sampler": 0,
                    "target": {
                        "node": root_idx,
                        "path": "translation",
                    },
                }],
            })

        bin_blob = b"".join(bin_chunks)
        gltf: Dict[str, Any] = {
            "asset": {
                "version": "2.0",
                "generator": "GiftMountain Procedural GLB Generator",
            },
            "scene": 0,
            "scenes": [{"name": "Scene", "nodes": [root_idx]}],
            "nodes": nodes_json,
            "meshes": meshes_json,
            "materials": self.materials,
            "accessors": accessors,
            "bufferViews": buffer_views,
            "buffers": [{"byteLength": len(bin_blob)}],
        }
        if animations_json:
            gltf["animations"] = animations_json

        json_raw = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        json_pad = (4 - (len(json_raw) % 4)) % 4
        json_chunk = json_raw + (b" " * json_pad)

        total_len = 12 + 8 + len(json_chunk) + 8 + len(bin_blob)
        header = struct.pack("<III", 0x46546C67, 2, total_len)
        chunk0 = struct.pack("<II", len(json_chunk), 0x4E4F534A) + json_chunk
        chunk1 = struct.pack("<II", len(bin_blob), 0x004E4942) + bin_blob

        with open(filepath, "wb") as f:
            f.write(header + chunk0 + chunk1)


def _add_cute_eyes_and_cheeks(b: GlbBuilder, head_y: float = 0.72, head_r: float = 0.25) -> None:
    eye_mat = b.material("eyes_dark", (0.10, 0.11, 0.16, 1.0), roughness=0.2)
    shine_mat = b.material("eye_shine", (1.0, 1.0, 1.0, 1.0), roughness=0.1)
    cheek_mat = b.material("rosy_cheeks", (1.0, 0.52, 0.58, 1.0), roughness=0.7)

    eyes = MeshData()
    eye_s = make_sphere(0.036, 8, 10)
    eyes.append_transformed(eye_s, (-0.085, head_y + 0.02, head_r * 0.88), (1.0, 1.15, 0.7))
    eyes.append_transformed(eye_s, (0.085, head_y + 0.02, head_r * 0.88), (1.0, 1.15, 0.7))
    b.add_part("eyes", eyes, eye_mat)

    shines = MeshData()
    sh_s = make_sphere(0.013, 6, 8)
    shines.append_transformed(sh_s, (-0.073, head_y + 0.038, head_r * 0.96))
    shines.append_transformed(sh_s, (0.097, head_y + 0.038, head_r * 0.96))
    b.add_part("eye_highlights", shines, shine_mat)

    cheeks = MeshData()
    ch_s = make_sphere(0.034, 8, 10)
    cheeks.append_transformed(ch_s, (-0.135, head_y - 0.035, head_r * 0.78), (1.2, 0.75, 0.5))
    cheeks.append_transformed(ch_s, (0.135, head_y - 0.035, head_r * 0.78), (1.2, 0.75, 0.5))
    b.add_part("cheeks", cheeks, cheek_mat)


def generate_characters(out_dir: str) -> None:
    # 1. Elf
    b = GlbBuilder(animated_idle=True)
    tint = b.material("body_tintable", (0.16, 0.62, 0.36, 1.0), roughness=0.55)
    skin = b.material("skin_peach", (1.0, 0.84, 0.73, 1.0), roughness=0.65)
    red = b.material("festive_red", (0.86, 0.18, 0.22, 1.0), roughness=0.5)
    gold = b.material("gold_trim", (0.96, 0.78, 0.22, 1.0), metallic=0.6, roughness=0.3)
    boot = b.material("dark_boot", (0.22, 0.15, 0.12, 1.0), roughness=0.7)

    body = MeshData()
    body.append_transformed(make_sphere(0.24, 12, 16), (0.0, 0.36, 0.0), (1.0, 1.15, 0.92))
    body.append_transformed(make_cylinder(0.26, 0.18, 0.18, 16), (0.0, 0.24, 0.0))
    body.append_transformed(make_sphere(0.075, 8, 10), (-0.25, 0.38, 0.04), (0.85, 1.35, 0.85), (0.0, 0.0, 0.35))
    body.append_transformed(make_sphere(0.075, 8, 10), (0.25, 0.38, 0.04), (0.85, 1.35, 0.85), (0.0, 0.0, -0.35))
    b.add_part("body_tintable", body, tint)

    head = MeshData()
    head.append_transformed(make_sphere(0.24, 14, 18), (0.0, 0.73, 0.0))
    # Pointy elf ears
    head.append_transformed(make_cylinder(0.055, 0.008, 0.16, 10), (-0.26, 0.74, 0.0), rot_xyz=(0.0, 0.0, 1.15))
    head.append_transformed(make_cylinder(0.055, 0.008, 0.16, 10), (0.26, 0.74, 0.0), rot_xyz=(0.0, 0.0, -1.15))
    head.append_transformed(make_sphere(0.025, 8, 8), (0.0, 0.71, 0.245))
    b.add_part("head", head, skin)

    collar = MeshData()
    collar.append_transformed(make_torus(0.17, 0.038, 16, 8), (0.0, 0.53, 0.0))
    b.add_part("collar", collar, red)

    belt_buckle = MeshData()
    belt_buckle.append_transformed(make_box(0.09, 0.07, 0.04), (0.0, 0.31, 0.22))
    b.add_part("buckle", belt_buckle, gold)

    feet = MeshData()
    feet.append_transformed(make_sphere(0.085, 8, 10), (-0.10, 0.07, 0.04), (0.9, 0.8, 1.35))
    feet.append_transformed(make_sphere(0.085, 8, 10), (0.10, 0.07, 0.04), (0.9, 0.8, 1.35))
    b.add_part("boots", feet, boot)
    _add_cute_eyes_and_cheeks(b, 0.73, 0.24)
    b.save(os.path.join(out_dir, "characters", "elf.glb"))

    # 2. Mini-Santa
    b = GlbBuilder(animated_idle=True)
    tint = b.material("body_tintable", (0.85, 0.16, 0.20, 1.0), roughness=0.55)
    skin = b.material("skin_peach", (1.0, 0.84, 0.74, 1.0), roughness=0.65)
    white = b.material("fluffy_white", (0.97, 0.98, 1.0, 1.0), roughness=0.8)
    belt = b.material("leather_belt", (0.16, 0.14, 0.15, 1.0), roughness=0.5)
    gold = b.material("gold_buckle", (0.97, 0.80, 0.25, 1.0), metallic=0.65, roughness=0.25)

    coat = MeshData()
    coat.append_transformed(make_sphere(0.27, 12, 16), (0.0, 0.36, 0.0), (1.08, 1.1, 1.02))
    coat.append_transformed(make_sphere(0.08, 8, 10), (-0.28, 0.38, 0.03), (0.9, 1.3, 0.9), (0.0, 0.0, 0.35))
    coat.append_transformed(make_sphere(0.08, 8, 10), (0.28, 0.38, 0.03), (0.9, 1.3, 0.9), (0.0, 0.0, -0.35))
    b.add_part("body_tintable", coat, tint)

    head = MeshData()
    head.append_transformed(make_sphere(0.235, 14, 18), (0.0, 0.74, 0.0))
    b.add_part("head", head, skin)

    beard = MeshData()
    beard.append_transformed(make_sphere(0.17, 10, 14), (0.0, 0.63, 0.13), (1.15, 0.95, 0.75))
    beard.append_transformed(make_sphere(0.055, 8, 10), (-0.055, 0.69, 0.22), (1.3, 0.65, 0.7))
    beard.append_transformed(make_sphere(0.055, 8, 10), (0.055, 0.69, 0.22), (1.3, 0.65, 0.7))
    beard.append_transformed(make_torus(0.24, 0.04, 16, 8), (0.0, 0.16, 0.0))
    b.add_part("beard_and_trim", beard, white)

    belt_m = MeshData()
    belt_m.append_transformed(make_torus(0.255, 0.032, 16, 8), (0.0, 0.32, 0.0))
    belt_m.append_transformed(make_sphere(0.09, 8, 10), (-0.11, 0.07, 0.03), (0.95, 0.75, 1.25))
    belt_m.append_transformed(make_sphere(0.09, 8, 10), (0.11, 0.07, 0.03), (0.95, 0.75, 1.25))
    b.add_part("belt_boots", belt_m, belt)

    buckle = MeshData()
    buckle.append_transformed(make_box(0.10, 0.08, 0.04), (0.0, 0.32, 0.27))
    b.add_part("buckle", buckle, gold)
    _add_cute_eyes_and_cheeks(b, 0.75, 0.235)
    b.save(os.path.join(out_dir, "characters", "santa.glb"))

    # 3. Snowman
    b = GlbBuilder(animated_idle=True)
    tint = b.material("body_tintable", (0.95, 0.98, 1.0, 1.0), roughness=0.72)
    orange = b.material("carrot_orange", (0.98, 0.48, 0.12, 1.0), roughness=0.5)
    coal = b.material("coal", (0.14, 0.15, 0.18, 1.0), roughness=0.6)
    wood = b.material("twig_wood", (0.42, 0.26, 0.15, 1.0), roughness=0.85)

    snow = MeshData()
    snow.append_transformed(make_sphere(0.27, 14, 18), (0.0, 0.24, 0.0), (1.08, 0.92, 1.08))
    snow.append_transformed(make_sphere(0.21, 14, 18), (0.0, 0.54, 0.0), (1.04, 0.95, 1.04))
    snow.append_transformed(make_sphere(0.18, 14, 18), (0.0, 0.82, 0.0))
    b.add_part("body_tintable", snow, tint)

    carrot = MeshData()
    carrot.append_transformed(make_cylinder(0.036, 0.005, 0.15, 10), (0.0, 0.81, 0.22), rot_xyz=(math.pi * 0.5, 0.0, 0.0))
    b.add_part("carrot_nose", carrot, orange)

    buttons = MeshData()
    for by, bz in [(0.60, 0.20), (0.51, 0.215), (0.42, 0.20)]:
        buttons.append_transformed(make_sphere(0.025, 8, 8), (0.0, by, bz))
    b.add_part("coal_buttons", buttons, coal)

    arms = MeshData()
    arms.append_transformed(make_cylinder(0.018, 0.012, 0.26, 8), (-0.28, 0.58, 0.0), rot_xyz=(0.0, 0.0, 1.05))
    arms.append_transformed(make_cylinder(0.018, 0.012, 0.26, 8), (0.28, 0.58, 0.0), rot_xyz=(0.0, 0.0, -1.05))
    b.add_part("twig_arms", arms, wood)
    _add_cute_eyes_and_cheeks(b, 0.82, 0.18)
    b.save(os.path.join(out_dir, "characters", "snowman.glb"))

    # 4. Penguin
    b = GlbBuilder(animated_idle=True)
    tint = b.material("body_tintable", (0.18, 0.25, 0.38, 1.0), roughness=0.5)
    belly = b.material("cream_belly", (0.98, 0.98, 0.96, 1.0), roughness=0.65)
    beak = b.material("beak_gold", (0.98, 0.64, 0.14, 1.0), roughness=0.45)

    pbody = MeshData()
    pbody.append_transformed(make_sphere(0.28, 14, 18), (0.0, 0.44, 0.0), (0.98, 1.32, 0.92))
    pbody.append_transformed(make_sphere(0.08, 8, 10), (-0.28, 0.43, 0.0), (0.45, 1.6, 0.85), (0.0, 0.0, 0.25))
    pbody.append_transformed(make_sphere(0.08, 8, 10), (0.28, 0.43, 0.0), (0.45, 1.6, 0.85), (0.0, 0.0, -0.25))
    b.add_part("body_tintable", pbody, tint)

    pbelly = MeshData()
    pbelly.append_transformed(make_sphere(0.22, 12, 16), (0.0, 0.41, 0.09), (0.88, 1.22, 0.78))
    b.add_part("belly", pbelly, belly)

    pbeak = MeshData()
    pbeak.append_transformed(make_cylinder(0.05, 0.01, 0.10, 10), (0.0, 0.58, 0.27), rot_xyz=(math.pi * 0.5, 0.0, 0.0))
    pbeak.append_transformed(make_sphere(0.08, 8, 10), (-0.11, 0.055, 0.08), (1.0, 0.45, 1.35))
    pbeak.append_transformed(make_sphere(0.08, 8, 10), (0.11, 0.055, 0.08), (1.0, 0.45, 1.35))
    b.add_part("beak_and_feet", pbeak, beak)
    _add_cute_eyes_and_cheeks(b, 0.62, 0.25)
    b.save(os.path.join(out_dir, "characters", "penguin.glb"))

    # 5. Reindeer
    b = GlbBuilder(animated_idle=True)
    tint = b.material("body_tintable", (0.66, 0.43, 0.25, 1.0), roughness=0.65)
    cream = b.material("fawn_cream", (0.95, 0.86, 0.74, 1.0), roughness=0.7)
    antler_mat = b.material("antlers", (0.42, 0.27, 0.16, 1.0), roughness=0.75)
    red_nose = b.material("shiny_nose", (0.96, 0.15, 0.18, 1.0), roughness=0.2, emissive=(0.45, 0.04, 0.05))

    rbody = MeshData()
    rbody.append_transformed(make_sphere(0.23, 12, 16), (0.0, 0.36, 0.0), (1.0, 1.15, 0.95))
    rbody.append_transformed(make_sphere(0.235, 14, 18), (0.0, 0.73, 0.0))
    rbody.append_transformed(make_sphere(0.065, 8, 10), (-0.24, 0.76, -0.02), (1.35, 0.65, 0.5), (0.0, 0.0, 0.3))
    rbody.append_transformed(make_sphere(0.065, 8, 10), (0.24, 0.76, -0.02), (1.35, 0.65, 0.5), (0.0, 0.0, -0.3))
    rbody.append_transformed(make_sphere(0.075, 8, 10), (-0.23, 0.37, 0.03), (0.85, 1.3, 0.85), (0.0, 0.0, 0.3))
    rbody.append_transformed(make_sphere(0.075, 8, 10), (0.23, 0.37, 0.03), (0.85, 1.3, 0.85), (0.0, 0.0, -0.3))
    rbody.append_transformed(make_sphere(0.08, 8, 10), (-0.10, 0.07, 0.02), (0.9, 0.85, 1.1))
    rbody.append_transformed(make_sphere(0.08, 8, 10), (0.10, 0.07, 0.02), (0.9, 0.85, 1.1))
    b.add_part("body_tintable", rbody, tint)

    snout = MeshData()
    snout.append_transformed(make_sphere(0.11, 10, 12), (0.0, 0.68, 0.19), (1.1, 0.85, 0.85))
    snout.append_transformed(make_sphere(0.15, 10, 12), (0.0, 0.35, 0.12), (0.95, 1.05, 0.65))
    b.add_part("snout_belly", snout, cream)

    nose = MeshData()
    nose.append_transformed(make_sphere(0.045, 10, 10), (0.0, 0.70, 0.28))
    b.add_part("rudolph_nose", nose, red_nose)

    ant = MeshData()
    ant.append_transformed(make_cylinder(0.024, 0.016, 0.22, 8), (-0.12, 1.02, -0.02), rot_xyz=(0.0, 0.0, 0.28))
    ant.append_transformed(make_cylinder(0.016, 0.010, 0.10, 8), (-0.18, 1.06, -0.02), rot_xyz=(0.0, 0.0, 0.85))
    ant.append_transformed(make_cylinder(0.024, 0.016, 0.22, 8), (0.12, 1.02, -0.02), rot_xyz=(0.0, 0.0, -0.28))
    ant.append_transformed(make_cylinder(0.016, 0.010, 0.10, 8), (0.18, 1.06, -0.02), rot_xyz=(0.0, 0.0, -0.85))
    b.add_part("antlers", ant, antler_mat)
    _add_cute_eyes_and_cheeks(b, 0.75, 0.23)
    b.save(os.path.join(out_dir, "characters", "reindeer.glb"))

    # 6. Polar / Cocoa Bear
    b = GlbBuilder(animated_idle=True)
    tint = b.material("body_tintable", (0.94, 0.91, 0.86, 1.0), roughness=0.72)
    muzzle = b.material("bear_muzzle", (1.0, 0.97, 0.93, 1.0), roughness=0.65)
    dark = b.material("bear_nose", (0.18, 0.14, 0.14, 1.0), roughness=0.4)

    bear = MeshData()
    bear.append_transformed(make_sphere(0.26, 12, 16), (0.0, 0.36, 0.0), (1.06, 1.12, 1.0))
    bear.append_transformed(make_sphere(0.24, 14, 18), (0.0, 0.74, 0.0), (1.05, 0.98, 1.0))
    bear.append_transformed(make_sphere(0.075, 10, 10), (-0.18, 0.94, 0.0))
    bear.append_transformed(make_sphere(0.075, 10, 10), (0.18, 0.94, 0.0))
    bear.append_transformed(make_sphere(0.085, 8, 10), (-0.26, 0.38, 0.04), (0.9, 1.3, 0.9), (0.0, 0.0, 0.3))
    bear.append_transformed(make_sphere(0.085, 8, 10), (0.26, 0.38, 0.04), (0.9, 1.3, 0.9), (0.0, 0.0, -0.3))
    bear.append_transformed(make_sphere(0.09, 8, 10), (-0.11, 0.075, 0.04), (1.0, 0.8, 1.2))
    bear.append_transformed(make_sphere(0.09, 8, 10), (0.11, 0.075, 0.04), (1.0, 0.8, 1.2))
    b.add_part("body_tintable", bear, tint)

    muz = MeshData()
    muz.append_transformed(make_sphere(0.095, 10, 12), (0.0, 0.69, 0.21), (1.15, 0.85, 0.75))
    muz.append_transformed(make_sphere(0.17, 10, 12), (0.0, 0.35, 0.12), (0.95, 1.0, 0.65))
    b.add_part("muzzle", muz, muzzle)

    bnose = MeshData()
    bnose.append_transformed(make_sphere(0.032, 8, 8), (0.0, 0.72, 0.275), (1.2, 0.85, 0.8))
    b.add_part("nose", bnose, dark)
    _add_cute_eyes_and_cheeks(b, 0.75, 0.24)
    b.save(os.path.join(out_dir, "characters", "bear.glb"))

    # 7. Cozy Human Kid
    b = GlbBuilder(animated_idle=True)
    tint = b.material("body_tintable", (0.24, 0.52, 0.88, 1.0), roughness=0.55)
    skin = b.material("skin_warm", (0.98, 0.82, 0.70, 1.0), roughness=0.65)
    hair = b.material("cozy_hair", (0.30, 0.18, 0.12, 1.0), roughness=0.75)
    boots = b.material("snow_boots", (0.25, 0.22, 0.26, 1.0), roughness=0.65)

    parka = MeshData()
    parka.append_transformed(make_cylinder(0.25, 0.19, 0.36, 16), (0.0, 0.34, 0.0))
    parka.append_transformed(make_sphere(0.075, 8, 10), (-0.25, 0.38, 0.03), (0.85, 1.35, 0.85), (0.0, 0.0, 0.35))
    parka.append_transformed(make_sphere(0.075, 8, 10), (0.25, 0.38, 0.03), (0.85, 1.35, 0.85), (0.0, 0.0, -0.35))
    b.add_part("body_tintable", parka, tint)

    hhead = MeshData()
    hhead.append_transformed(make_sphere(0.235, 14, 18), (0.0, 0.74, 0.0))
    b.add_part("head", hhead, skin)

    hhair = MeshData()
    hhair.append_transformed(make_sphere(0.248, 12, 16), (0.0, 0.79, -0.02), (1.02, 0.88, 1.02))
    b.add_part("hair", hhair, hair)

    hboots = MeshData()
    hboots.append_transformed(make_sphere(0.085, 8, 10), (-0.10, 0.075, 0.03), (0.9, 0.85, 1.25))
    hboots.append_transformed(make_sphere(0.085, 8, 10), (0.10, 0.075, 0.03), (0.9, 0.85, 1.25))
    b.add_part("boots", hboots, boots)
    _add_cute_eyes_and_cheeks(b, 0.73, 0.235)
    b.save(os.path.join(out_dir, "characters", "human.glb"))

    # 8. Gingerbread Mascot
    b = GlbBuilder(animated_idle=True)
    tint = b.material("body_tintable", (0.74, 0.45, 0.22, 1.0), roughness=0.75)
    icing = b.material("white_icing", (0.99, 0.99, 1.0, 1.0), roughness=0.35)
    gum_red = b.material("gumdrop_red", (0.92, 0.20, 0.32, 1.0), roughness=0.3)
    gum_grn = b.material("gumdrop_green", (0.18, 0.76, 0.42, 1.0), roughness=0.3)

    gbody = MeshData()
    gbody.append_transformed(make_sphere(0.23, 14, 18), (0.0, 0.74, 0.0), (1.05, 1.0, 0.65))
    gbody.append_transformed(make_sphere(0.23, 12, 16), (0.0, 0.38, 0.0), (1.0, 1.15, 0.62))
    gbody.append_transformed(make_sphere(0.075, 8, 10), (-0.26, 0.42, 0.0), (0.9, 1.35, 0.6), (0.0, 0.0, 0.45))
    gbody.append_transformed(make_sphere(0.075, 8, 10), (0.26, 0.42, 0.0), (0.9, 1.35, 0.6), (0.0, 0.0, -0.45))
    gbody.append_transformed(make_sphere(0.08, 8, 10), (-0.10, 0.08, 0.0), (0.9, 1.1, 0.65))
    gbody.append_transformed(make_sphere(0.08, 8, 10), (0.10, 0.08, 0.0), (0.9, 1.1, 0.65))
    b.add_part("body_tintable", gbody, tint)

    ice = MeshData()
    ice.append_transformed(make_torus(0.07, 0.018, 12, 6, math.pi), (0.0, 0.68, 0.155), rot_xyz=(0.0, 0.0, math.pi))
    b.add_part("icing_smile", ice, icing)

    g1 = MeshData()
    g1.append_transformed(make_sphere(0.036, 8, 8), (0.0, 0.45, 0.145))
    b.add_part("gumdrop_top", g1, gum_red)

    g2 = MeshData()
    g2.append_transformed(make_sphere(0.036, 8, 8), (0.0, 0.33, 0.145))
    b.add_part("gumdrop_bottom", g2, gum_grn)
    _add_cute_eyes_and_cheeks(b, 0.75, 0.16)
    b.save(os.path.join(out_dir, "characters", "gingerbread.glb"))


def generate_accessories(out_dir: str) -> None:
    acc_dir = os.path.join(out_dir, "accessories")

    # Outfits (positioned around torso y=0.35..0.54)
    # 1. Cozy Christmas Sweater
    b = GlbBuilder()
    red = b.material("sweater_red", (0.82, 0.16, 0.22, 1.0), roughness=0.75)
    white = b.material("knit_pattern", (0.98, 0.96, 0.92, 1.0), roughness=0.8)
    sw = MeshData()
    sw.append_transformed(make_cylinder(0.265, 0.225, 0.26, 16), (0.0, 0.37, 0.0))
    b.add_part("sweater", sw, red)
    stripe = MeshData()
    stripe.append_transformed(make_torus(0.245, 0.024, 16, 8), (0.0, 0.42, 0.0))
    b.add_part("stripe", stripe, white)
    b.save(os.path.join(acc_dir, "outfit_sweater.glb"))

    # 2. Cozy Striped Scarf
    b = GlbBuilder()
    crimson = b.material("scarf_red", (0.88, 0.15, 0.24, 1.0), roughness=0.7)
    gold = b.material("scarf_gold", (0.96, 0.78, 0.22, 1.0), roughness=0.65)
    sc = MeshData()
    sc.append_transformed(make_torus(0.19, 0.052, 16, 10), (0.0, 0.54, 0.0))
    sc.append_transformed(make_box(0.075, 0.22, 0.035), (0.09, 0.42, 0.20), rot_xyz=(-0.15, 0.0, -0.12))
    b.add_part("scarf_main", sc, crimson)
    fringe = MeshData()
    fringe.append_transformed(make_box(0.08, 0.035, 0.04), (0.10, 0.30, 0.22))
    b.add_part("scarf_trim", fringe, gold)
    b.save(os.path.join(acc_dir, "outfit_scarf.glb"))

    # 3. Santa Coat Trim
    b = GlbBuilder()
    red = b.material("santa_red", (0.86, 0.12, 0.18, 1.0), roughness=0.55)
    fur = b.material("white_fur", (0.98, 0.99, 1.0, 1.0), roughness=0.85)
    ct = MeshData()
    ct.append_transformed(make_cylinder(0.275, 0.23, 0.28, 16), (0.0, 0.36, 0.0))
    b.add_part("coat", ct, red)
    trim = MeshData()
    trim.append_transformed(make_torus(0.27, 0.034, 16, 8), (0.0, 0.22, 0.0))
    trim.append_transformed(make_box(0.055, 0.28, 0.04), (0.0, 0.36, 0.25))
    b.add_part("fur_trim", trim, fur)
    b.save(os.path.join(acc_dir, "outfit_santa_coat.glb"))

    # 4. Elf Tunic Collar
    b = GlbBuilder()
    grn = b.material("elf_green", (0.14, 0.65, 0.34, 1.0), roughness=0.55)
    gld = b.material("jingle_bell", (0.98, 0.82, 0.24, 1.0), metallic=0.7, roughness=0.25)
    tun = MeshData()
    tun.append_transformed(make_cylinder(0.265, 0.22, 0.26, 16), (0.0, 0.36, 0.0))
    b.add_part("tunic", tun, grn)
    bells = MeshData()
    for ang in range(0, 360, 60):
        rad = math.radians(ang)
        bells.append_transformed(make_sphere(0.026, 8, 8), (math.cos(rad) * 0.22, 0.50, math.sin(rad) * 0.22))
    b.add_part("bells", bells, gld)
    b.save(os.path.join(acc_dir, "outfit_elf_tunic.glb"))

    # 5. Winter Puffer Vest
    b = GlbBuilder()
    teal = b.material("puffer_teal", (0.15, 0.62, 0.78, 1.0), metallic=0.15, roughness=0.38)
    puf = MeshData()
    puf.append_transformed(make_torus(0.22, 0.055, 16, 10), (0.0, 0.44, 0.0))
    puf.append_transformed(make_torus(0.235, 0.058, 16, 10), (0.0, 0.34, 0.0))
    b.add_part("puffer", puf, teal)
    b.save(os.path.join(acc_dir, "outfit_puffer.glb"))

    # Hats & Accessories (positioned on head y=0.92..1.15 or face/back)
    # 6. Classic Santa Hat
    b = GlbBuilder()
    red = b.material("hat_red", (0.88, 0.14, 0.18, 1.0), roughness=0.55)
    fur = b.material("hat_fur", (0.99, 0.99, 1.0, 1.0), roughness=0.82)
    cone = MeshData()
    cone.append_transformed(make_cylinder(0.22, 0.02, 0.30, 14), (0.03, 1.06, -0.02), rot_xyz=(-0.15, 0.0, -0.25))
    b.add_part("hat_cone", cone, red)
    brim = MeshData()
    brim.append_transformed(make_torus(0.21, 0.048, 16, 10), (0.0, 0.93, 0.0))
    brim.append_transformed(make_sphere(0.058, 10, 10), (0.11, 1.20, -0.05))
    b.add_part("hat_fur", brim, fur)
    b.save(os.path.join(acc_dir, "acc_santa_hat.glb"))

    # 7. Striped Elf Hat
    b = GlbBuilder()
    grn = b.material("elf_hat_green", (0.14, 0.66, 0.36, 1.0), roughness=0.55)
    red = b.material("elf_hat_red", (0.88, 0.18, 0.22, 1.0), roughness=0.55)
    gold = b.material("bell_gold", (0.98, 0.82, 0.22, 1.0), metallic=0.75, roughness=0.2)
    cone = MeshData()
    cone.append_transformed(make_cylinder(0.21, 0.02, 0.32, 14), (-0.02, 1.08, 0.0), rot_xyz=(0.0, 0.0, 0.18))
    b.add_part("hat_cone", cone, grn)
    band = MeshData()
    band.append_transformed(make_torus(0.21, 0.042, 16, 8), (0.0, 0.93, 0.0))
    b.add_part("hat_band", band, red)
    bell = MeshData()
    bell.append_transformed(make_sphere(0.045, 8, 10), (-0.06, 1.24, 0.0))
    b.add_part("jingle_bell", bell, gold)
    b.save(os.path.join(acc_dir, "acc_elf_hat.glb"))

    # 8. Festive Antlers Headband
    b = GlbBuilder()
    wood = b.material("antler_brown", (0.48, 0.30, 0.16, 1.0), roughness=0.7)
    red = b.material("headband_red", (0.85, 0.16, 0.20, 1.0), roughness=0.5)
    hb = MeshData()
    hb.append_transformed(make_torus(0.23, 0.02, 14, 8, math.pi), (0.0, 0.78, 0.0), rot_xyz=(0.0, 0.0, 0.0))
    b.add_part("headband", hb, red)
    ant = MeshData()
    ant.append_transformed(make_cylinder(0.025, 0.015, 0.24, 8), (-0.15, 1.05, 0.0), rot_xyz=(0.0, 0.0, 0.35))
    ant.append_transformed(make_cylinder(0.018, 0.01, 0.11, 8), (-0.22, 1.08, 0.0), rot_xyz=(0.0, 0.0, 0.9))
    ant.append_transformed(make_cylinder(0.025, 0.015, 0.24, 8), (0.15, 1.05, 0.0), rot_xyz=(0.0, 0.0, -0.35))
    ant.append_transformed(make_cylinder(0.018, 0.01, 0.11, 8), (0.22, 1.08, 0.0), rot_xyz=(0.0, 0.0, -0.9))
    b.add_part("antlers", ant, wood)
    b.save(os.path.join(acc_dir, "acc_antlers.glb"))

    # 9. Cozy Round Glasses
    b = GlbBuilder()
    gold = b.material("glasses_gold", (0.95, 0.78, 0.26, 1.0), metallic=0.8, roughness=0.2)
    gl = MeshData()
    gl.append_transformed(make_torus(0.062, 0.012, 14, 8), (-0.085, 0.75, 0.235), rot_xyz=(math.pi * 0.5, 0.0, 0.0))
    gl.append_transformed(make_torus(0.062, 0.012, 14, 8), (0.085, 0.75, 0.235), rot_xyz=(math.pi * 0.5, 0.0, 0.0))
    gl.append_transformed(make_box(0.05, 0.014, 0.014), (0.0, 0.75, 0.235))
    b.add_part("glasses", gl, gold)
    b.save(os.path.join(acc_dir, "acc_glasses.glb"))

    # 10. Gift Explorer Backpack
    b = GlbBuilder()
    pack_mat = b.material("backpack_red", (0.76, 0.22, 0.26, 1.0), roughness=0.65)
    gold = b.material("buckle_gold", (0.95, 0.78, 0.24, 1.0), metallic=0.6, roughness=0.3)
    pk = MeshData()
    pk.append_transformed(make_box(0.24, 0.26, 0.14), (0.0, 0.39, -0.22))
    b.add_part("pack", pk, pack_mat)
    bk = MeshData()
    bk.append_transformed(make_box(0.07, 0.05, 0.03), (0.0, 0.42, -0.29))
    b.add_part("buckle", bk, gold)
    b.save(os.path.join(acc_dir, "acc_backpack.glb"))

    # 11. Starlight Crown
    b = GlbBuilder()
    gold = b.material("star_gold", (1.0, 0.85, 0.28, 1.0), metallic=0.75, roughness=0.2, emissive=(0.25, 0.18, 0.02))
    cr = MeshData()
    cr.append_transformed(make_torus(0.16, 0.022, 16, 8), (0.0, 0.96, 0.0))
    cr.append_transformed(make_star_3d(0.11, 0.05, 0.035), (0.0, 1.07, 0.12))
    b.add_part("star_crown", cr, gold)
    b.save(os.path.join(acc_dir, "acc_star_crown.glb"))


def _add_ribbon_and_bow(b: GlbBuilder, w: float, h: float, d: float, y_center: float, ribbon_mat: int) -> None:
    rib = MeshData()
    rib.append_transformed(make_box(w * 1.03, h * 1.02, d * 0.18), (0.0, y_center, 0.0))
    rib.append_transformed(make_box(w * 0.18, h * 1.02, d * 1.03), (0.0, y_center, 0.0))
    top_y = y_center + h * 0.5
    rib.append_transformed(make_torus(w * 0.18, w * 0.048, 12, 8), (-w * 0.12, top_y + 0.05, 0.0), rot_xyz=(math.pi * 0.5, 0.2, 0.35))
    rib.append_transformed(make_torus(w * 0.18, w * 0.048, 12, 8), (w * 0.12, top_y + 0.05, 0.0), rot_xyz=(math.pi * 0.5, -0.2, -0.35))
    rib.append_transformed(make_sphere(w * 0.065, 8, 8), (0.0, top_y + 0.03, 0.0))
    b.add_part("ribbon", rib, ribbon_mat)


def generate_gifts(out_dir: str) -> None:
    gdir = os.path.join(out_dir, "gifts")

    # 1. Classic Wrapped Present
    b = GlbBuilder()
    box_mat = b.material("body_tintable", (0.86, 0.16, 0.22, 1.0), roughness=0.45)
    rib_mat = b.material("gold_ribbon", (0.98, 0.80, 0.22, 1.0), metallic=0.55, roughness=0.25)
    bx = MeshData()
    bx.append_transformed(make_box(0.42, 0.36, 0.42), (0.0, 0.18, 0.0))
    bx.append_transformed(make_box(0.45, 0.08, 0.45), (0.0, 0.36, 0.0))
    b.add_part("body_tintable", bx, box_mat)
    _add_ribbon_and_bow(b, 0.45, 0.40, 0.45, 0.20, rib_mat)
    b.save(os.path.join(gdir, "present_classic.glb"))

    # 2. Royal Tall Gift Tower
    b = GlbBuilder()
    m1 = b.material("body_tintable", (0.18, 0.55, 0.36, 1.0), roughness=0.45)
    m2 = b.material("tier_top", (0.88, 0.18, 0.24, 1.0), roughness=0.45)
    rib = b.material("gold_ribbon", (0.98, 0.84, 0.28, 1.0), metallic=0.6, roughness=0.25)
    t1 = MeshData()
    t1.append_transformed(make_box(0.42, 0.28, 0.42), (0.0, 0.14, 0.0))
    b.add_part("body_tintable", t1, m1)
    t2 = MeshData()
    t2.append_transformed(make_box(0.30, 0.24, 0.30), (0.0, 0.40, 0.0), rot_xyz=(0.0, 0.35, 0.0))
    b.add_part("top_box", t2, m2)
    _add_ribbon_and_bow(b, 0.31, 0.24, 0.31, 0.40, rib)
    b.save(os.path.join(gdir, "present_tall.glb"))

    # 3. Peppermint Candy Box
    b = GlbBuilder()
    pink = b.material("body_tintable", (0.94, 0.32, 0.48, 1.0), roughness=0.4)
    white = b.material("cream_icing", (0.99, 0.97, 0.96, 1.0), roughness=0.35)
    cb = MeshData()
    cb.append_transformed(make_cylinder(0.24, 0.24, 0.22, 16), (0.0, 0.11, 0.0))
    b.add_part("body_tintable", cb, pink)
    lid = MeshData()
    lid.append_transformed(make_cylinder(0.255, 0.255, 0.06, 16), (0.0, 0.23, 0.0))
    lid.append_transformed(make_torus(0.09, 0.028, 12, 8), (0.0, 0.28, 0.0), rot_xyz=(math.pi * 0.5, 0.0, 0.0))
    b.add_part("candy_lid", lid, white)
    b.save(os.path.join(gdir, "candy_box.glb"))

    # 4. Christmas Stocking
    b = GlbBuilder()
    red = b.material("body_tintable", (0.86, 0.15, 0.20, 1.0), roughness=0.65)
    cuff = b.material("white_cuff", (0.98, 0.99, 1.0, 1.0), roughness=0.8)
    gold = b.material("cane_gold", (0.96, 0.80, 0.24, 1.0), metallic=0.5, roughness=0.3)
    st = MeshData()
    st.append_transformed(make_cylinder(0.12, 0.13, 0.36, 14), (-0.03, 0.25, 0.0), rot_xyz=(0.0, 0.0, 0.1))
    st.append_transformed(make_sphere(0.135, 10, 12), (0.06, 0.10, 0.0), (1.35, 0.85, 0.95))
    b.add_part("body_tintable", st, red)
    cf = MeshData()
    cf.append_transformed(make_cylinder(0.145, 0.145, 0.10, 14), (-0.05, 0.44, 0.0), rot_xyz=(0.0, 0.0, 0.1))
    b.add_part("cuff", cf, cuff)
    peek = MeshData()
    peek.append_transformed(make_box(0.11, 0.11, 0.11), (-0.06, 0.52, 0.0), rot_xyz=(0.2, 0.3, 0.15))
    b.add_part("peeking_gift", peek, gold)
    b.save(os.path.join(gdir, "stocking.glb"))

    # 5. Magical Snow Globe
    b = GlbBuilder()
    wood = b.material("wood_base", (0.42, 0.24, 0.14, 1.0), roughness=0.55)
    pine = b.material("body_tintable", (0.14, 0.58, 0.34, 1.0), roughness=0.55)
    snow = b.material("inner_snow", (0.98, 0.99, 1.0, 1.0), roughness=0.6)
    glass = b.material("glass_dome", (0.78, 0.93, 1.0, 0.42), metallic=0.1, roughness=0.08)
    base = MeshData()
    base.append_transformed(make_cylinder(0.23, 0.19, 0.12, 18), (0.0, 0.06, 0.0))
    b.add_part("base", base, wood)
    inner_snow = MeshData()
    inner_snow.append_transformed(make_cylinder(0.18, 0.18, 0.04, 16), (0.0, 0.14, 0.0))
    inner_snow.append_transformed(make_sphere(0.045, 8, 8), (0.06, 0.19, 0.03))
    inner_snow.append_transformed(make_sphere(0.032, 8, 8), (0.06, 0.25, 0.03))
    b.add_part("snow_inside", inner_snow, snow)
    tree = MeshData()
    tree.append_transformed(make_cylinder(0.08, 0.01, 0.18, 10), (-0.05, 0.24, -0.02))
    b.add_part("body_tintable", tree, pine)
    dome = MeshData()
    dome.append_transformed(make_sphere(0.22, 14, 18), (0.0, 0.29, 0.0))
    b.add_part("dome", dome, glass)
    b.save(os.path.join(gdir, "snow_globe.glb"))

    # 6. Starlight Ornament
    b = GlbBuilder()
    orn = b.material("body_tintable", (0.85, 0.16, 0.30, 1.0), metallic=0.65, roughness=0.18)
    gold = b.material("gold_cap", (0.98, 0.82, 0.24, 1.0), metallic=0.8, roughness=0.2)
    sp = MeshData()
    sp.append_transformed(make_sphere(0.22, 16, 20), (0.0, 0.23, 0.0))
    b.add_part("body_tintable", sp, orn)
    cap = MeshData()
    cap.append_transformed(make_torus(0.222, 0.018, 18, 8), (0.0, 0.23, 0.0))
    cap.append_transformed(make_cylinder(0.065, 0.055, 0.07, 12), (0.0, 0.45, 0.0))
    cap.append_transformed(make_torus(0.045, 0.012, 12, 8), (0.0, 0.51, 0.0), rot_xyz=(math.pi * 0.5, 0.0, 0.0))
    b.add_part("gold_trim", cap, gold)
    b.save(os.path.join(gdir, "ornament.glb"))

    # 7. Holiday Teddy Gift
    b = GlbBuilder()
    fur = b.material("body_tintable", (0.72, 0.46, 0.26, 1.0), roughness=0.78)
    red = b.material("heart_red", (0.90, 0.16, 0.24, 1.0), roughness=0.4)
    dark = b.material("eyes", (0.12, 0.12, 0.15, 1.0), roughness=0.3)
    td = MeshData()
    td.append_transformed(make_sphere(0.16, 12, 14), (0.0, 0.17, 0.0), (1.05, 1.0, 0.95))
    td.append_transformed(make_sphere(0.14, 12, 14), (0.0, 0.40, 0.0))
    td.append_transformed(make_sphere(0.05, 8, 8), (-0.11, 0.51, 0.0))
    td.append_transformed(make_sphere(0.05, 8, 8), (0.11, 0.51, 0.0))
    td.append_transformed(make_sphere(0.055, 8, 8), (-0.12, 0.08, 0.10))
    td.append_transformed(make_sphere(0.055, 8, 8), (0.12, 0.08, 0.10))
    b.add_part("body_tintable", td, fur)
    heart = MeshData()
    heart.append_transformed(make_sphere(0.075, 10, 10), (0.0, 0.21, 0.15), (1.15, 1.0, 0.65))
    b.add_part("heart", heart, red)
    eyes = MeshData()
    eyes.append_transformed(make_sphere(0.02, 6, 8), (-0.05, 0.42, 0.13))
    eyes.append_transformed(make_sphere(0.02, 6, 8), (0.05, 0.42, 0.13))
    b.add_part("eyes", eyes, dark)
    b.save(os.path.join(gdir, "teddy_bear.glb"))

    # 8. Decorated Mini Pine
    b = GlbBuilder()
    pine = b.material("body_tintable", (0.12, 0.56, 0.30, 1.0), roughness=0.65)
    pot = b.material("pot_red", (0.76, 0.22, 0.18, 1.0), roughness=0.6)
    star = b.material("star_gold", (1.0, 0.84, 0.22, 1.0), metallic=0.7, roughness=0.2, emissive=(0.25, 0.18, 0.02))
    pt = MeshData()
    pt.append_transformed(make_cylinder(0.09, 0.11, 0.12, 12), (0.0, 0.06, 0.0))
    b.add_part("pot", pt, pot)
    foliage = MeshData()
    foliage.append_transformed(make_cylinder(0.22, 0.04, 0.22, 12), (0.0, 0.21, 0.0))
    foliage.append_transformed(make_cylinder(0.17, 0.03, 0.20, 12), (0.0, 0.34, 0.0))
    foliage.append_transformed(make_cylinder(0.12, 0.01, 0.18, 12), (0.0, 0.46, 0.0))
    b.add_part("body_tintable", foliage, pine)
    st = MeshData()
    st.append_transformed(make_star_3d(0.075, 0.035, 0.025), (0.0, 0.58, 0.0))
    b.add_part("star", st, star)
    b.save(os.path.join(gdir, "mini_tree.glb"))

    # 9. Festive Gift Bag
    b = GlbBuilder()
    bag = b.material("body_tintable", (0.20, 0.48, 0.84, 1.0), roughness=0.55)
    tissue = b.material("tissue_white", (0.99, 0.98, 0.96, 1.0), roughness=0.7)
    gold = b.material("rope_gold", (0.96, 0.78, 0.24, 1.0), metallic=0.5, roughness=0.35)
    bg = MeshData()
    bg.append_transformed(make_box(0.36, 0.42, 0.20), (0.0, 0.21, 0.0))
    b.add_part("body_tintable", bg, bag)
    ts = MeshData()
    ts.append_transformed(make_cylinder(0.11, 0.01, 0.12, 6), (-0.06, 0.45, 0.0), rot_xyz=(0.1, 0.3, 0.15))
    ts.append_transformed(make_cylinder(0.11, 0.01, 0.12, 6), (0.06, 0.45, 0.0), rot_xyz=(-0.1, -0.2, -0.15))
    b.add_part("tissue", ts, tissue)
    handles = MeshData()
    handles.append_transformed(make_torus(0.075, 0.014, 12, 8, math.pi), (0.0, 0.42, 0.09))
    handles.append_transformed(make_torus(0.075, 0.014, 12, 8, math.pi), (0.0, 0.42, -0.09))
    b.add_part("handles", handles, gold)
    b.save(os.path.join(gdir, "gift_bag.glb"))

    # 10. Ribbon Candy Cane
    b = GlbBuilder()
    red = b.material("body_tintable", (0.90, 0.14, 0.20, 1.0), roughness=0.3)
    white = b.material("candy_white", (0.99, 0.99, 1.0, 1.0), roughness=0.3)
    grn = b.material("bow_green", (0.14, 0.68, 0.36, 1.0), roughness=0.45)
    r_mesh = MeshData()
    w_mesh = MeshData()
    for seg_i in range(6):
        target = r_mesh if seg_i % 2 == 0 else w_mesh
        target.append_transformed(make_cylinder(0.048, 0.048, 0.075, 12), (-0.05, 0.04 + seg_i * 0.072, 0.0))
    r_mesh.append_transformed(make_torus(0.09, 0.048, 12, 10, math.pi), (0.04, 0.46, 0.0))
    b.add_part("body_tintable", r_mesh, red)
    b.add_part("white_stripes", w_mesh, white)
    bow = MeshData()
    bow.append_transformed(make_torus(0.075, 0.022, 10, 8), (-0.11, 0.30, 0.04), rot_xyz=(0.0, 0.0, 0.4))
    bow.append_transformed(make_torus(0.075, 0.022, 10, 8), (0.01, 0.30, 0.04), rot_xyz=(0.0, 0.0, -0.4))
    b.add_part("bow", bow, grn)
    b.save(os.path.join(gdir, "candy_cane_bundle.glb"))

    # 11. Warm Holiday Lantern
    b = GlbBuilder()
    frame = b.material("body_tintable", (0.20, 0.22, 0.28, 1.0), metallic=0.65, roughness=0.35)
    glow = b.material("warm_glow", (1.0, 0.86, 0.42, 1.0), roughness=0.2, emissive=(0.85, 0.58, 0.15))
    fr = MeshData()
    fr.append_transformed(make_box(0.28, 0.05, 0.28), (0.0, 0.025, 0.0))
    fr.append_transformed(make_cylinder(0.20, 0.06, 0.12, 4), (0.0, 0.42, 0.0), rot_xyz=(0.0, math.pi * 0.25, 0.0))
    fr.append_transformed(make_torus(0.055, 0.014, 12, 8), (0.0, 0.51, 0.0), rot_xyz=(math.pi * 0.5, 0.0, 0.0))
    for sx in (-0.11, 0.11):
        for sz in (-0.11, 0.11):
            fr.append_transformed(make_cylinder(0.015, 0.015, 0.32, 8), (sx, 0.21, sz))
    b.add_part("body_tintable", fr, frame)
    gl = MeshData()
    gl.append_transformed(make_cylinder(0.09, 0.09, 0.24, 12), (0.0, 0.20, 0.0))
    b.add_part("lantern_core", gl, glow)
    b.save(os.path.join(gdir, "lantern_gift.glb"))

    # 12. Legendary Golden Star Box
    b = GlbBuilder()
    chest = b.material("body_tintable", (0.58, 0.22, 0.78, 1.0), metallic=0.35, roughness=0.3)
    gold = b.material("royal_gold", (1.0, 0.84, 0.25, 1.0), metallic=0.82, roughness=0.18, emissive=(0.22, 0.15, 0.02))
    ch = MeshData()
    ch.append_transformed(make_box(0.46, 0.34, 0.40), (0.0, 0.17, 0.0))
    b.add_part("body_tintable", ch, chest)
    _add_ribbon_and_bow(b, 0.47, 0.34, 0.41, 0.17, gold)
    star = MeshData()
    star.append_transformed(make_star_3d(0.14, 0.062, 0.045), (0.0, 0.49, 0.0))
    b.add_part("star_crest", star, gold)
    b.save(os.path.join(gdir, "golden_star_box.glb"))


def generate_environment_props(out_dir: str) -> None:
    edir = os.path.join(out_dir, "environment")

    # 1. Snowy Gift Mountain Base
    b = GlbBuilder()
    snow = b.material("body_tintable", (0.93, 0.97, 1.0, 1.0), roughness=0.78)
    ice = b.material("glacial_rock", (0.72, 0.83, 0.95, 1.0), roughness=0.65)
    mnt = MeshData()
    mnt.append_transformed(make_cylinder(3.2, 2.8, 0.24, 24), (0.0, -0.12, 0.0))
    mnt.append_transformed(make_cylinder(1.65, 0.95, 0.85, 18), (0.0, 0.42, -0.25))
    mnt.append_transformed(make_cylinder(1.05, 0.32, 0.95, 16), (-0.15, 1.22, -0.35))
    mnt.append_transformed(make_sphere(0.42, 10, 14), (-0.15, 1.68, -0.35), (1.0, 0.65, 1.0))
    mnt.append_transformed(make_sphere(0.85, 10, 14), (0.95, 0.28, -0.45), (1.2, 0.65, 1.0))
    b.add_part("body_tintable", mnt, snow)

    crag = MeshData()
    crag.append_transformed(make_cylinder(0.85, 0.25, 0.95, 10), (0.65, 0.48, -0.75))
    b.add_part("mountain_ridge", crag, ice)
    b.save(os.path.join(edir, "mountain_base.glb"))

    # 2. Decorated Christmas Pine Tree
    b = GlbBuilder()
    trunk = b.material("trunk", (0.38, 0.23, 0.13, 1.0), roughness=0.85)
    pine = b.material("body_tintable", (0.11, 0.48, 0.27, 1.0), roughness=0.68)
    snow = b.material("snow_cap", (0.96, 0.99, 1.0, 1.0), roughness=0.75)
    gold = b.material("lights_gold", (1.0, 0.86, 0.28, 1.0), metallic=0.6, roughness=0.2, emissive=(0.45, 0.35, 0.06))
    red = b.material("bauble_red", (0.92, 0.16, 0.22, 1.0), metallic=0.5, roughness=0.25, emissive=(0.25, 0.02, 0.04))

    tr = MeshData()
    tr.append_transformed(make_cylinder(0.14, 0.11, 0.36, 10), (0.0, 0.18, 0.0))
    b.add_part("trunk", tr, trunk)

    fol = MeshData()
    fol.append_transformed(make_cylinder(0.68, 0.15, 0.62, 14), (0.0, 0.62, 0.0))
    fol.append_transformed(make_cylinder(0.54, 0.12, 0.56, 14), (0.0, 1.02, 0.0))
    fol.append_transformed(make_cylinder(0.38, 0.04, 0.52, 14), (0.0, 1.40, 0.0))
    b.add_part("body_tintable", fol, pine)

    sn = MeshData()
    sn.append_transformed(make_torus(0.56, 0.055, 14, 6), (0.0, 0.36, 0.0))
    sn.append_transformed(make_torus(0.44, 0.048, 14, 6), (0.0, 0.78, 0.0))
    b.add_part("snow_trim", sn, snow)

    lg = MeshData()
    lg.append_transformed(make_star_3d(0.16, 0.07, 0.045), (0.0, 1.74, 0.0))
    rd = MeshData()
    for idx in range(8):
        ang = idx * (2.0 * math.pi / 8.0)
        r = 0.48 - (idx % 3) * 0.11
        y = 0.52 + (idx % 3) * 0.36
        target = lg if idx % 2 == 0 else rd
        target.append_transformed(make_sphere(0.048, 8, 8), (math.cos(ang) * r, y, math.sin(ang) * r))
    b.add_part("gold_lights", lg, gold)
    b.add_part("red_baubles", rd, red)
    b.save(os.path.join(edir, "pine_tree.glb"))

    # 3. Cozy Christmas Cabin
    b = GlbBuilder()
    walls = b.material("cabin_wood", (0.52, 0.32, 0.18, 1.0), roughness=0.78)
    roof = b.material("snow_roof", (0.96, 0.98, 1.0, 1.0), roughness=0.72)
    win = b.material("warm_window", (1.0, 0.85, 0.38, 1.0), roughness=0.2, emissive=(0.85, 0.62, 0.16))
    wl = MeshData()
    wl.append_transformed(make_box(0.95, 0.65, 0.82), (0.0, 0.325, 0.0))
    b.add_part("walls", wl, walls)
    rf = MeshData()
    rf.append_transformed(make_cylinder(0.76, 0.08, 0.55, 4), (0.0, 0.90, 0.0), rot_xyz=(0.0, math.pi * 0.25, 0.0))
    b.add_part("roof", rf, roof)
    wn = MeshData()
    wn.append_transformed(make_box(0.20, 0.20, 0.04), (-0.22, 0.36, 0.41))
    wn.append_transformed(make_box(0.20, 0.20, 0.04), (0.22, 0.36, 0.41))
    b.add_part("windows", wn, win)
    b.save(os.path.join(edir, "cozy_cabin.glb"))

    # 4. Candy Cane Prop
    b = GlbBuilder()
    red = b.material("cane_red", (0.90, 0.14, 0.20, 1.0), roughness=0.3)
    white = b.material("cane_white", (0.99, 0.99, 1.0, 1.0), roughness=0.3)
    rm = MeshData()
    wm = MeshData()
    for i in range(6):
        (rm if i % 2 == 0 else wm).append_transformed(make_cylinder(0.05, 0.05, 0.11, 10), (0.0, 0.055 + i * 0.11, 0.0))
    rm.append_transformed(make_torus(0.11, 0.05, 12, 8, math.pi), (0.11, 0.72, 0.0))
    b.add_part("red", rm, red)
    b.add_part("white", wm, white)
    b.save(os.path.join(edir, "candy_cane_prop.glb"))


def main() -> None:
    target = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "models"))
    generate_characters(target)
    generate_accessories(target)
    generate_gifts(target)
    generate_environment_props(target)

    count = 0
    for root, _, files in os.walk(target):
        for fn in files:
            if fn.endswith(".glb"):
                count += 1
    print(f"Generated {count} valid glTF 2.0 .glb models in {target}")


if __name__ == "__main__":
    main()
