#!/usr/bin/env python3
"""Original Skinstealer sculpture. Requires numpy and scikit-image.

Run from the repository root:
  python tools/sculpt_skinstealer.py [--blender /path/to/blender]
The sculpt is an authored signed-field surface, extracted as one closed mesh,
then decimated, painted, skinned and animated by rig_skinstealer.py.
Coordinates are metres in Blender space; +Y is the face, +Z is up.
"""
import argparse
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from skimage.measure import marching_cubes

ROOT = Path(__file__).resolve().parents[1]
GRID = 0.0105

# Shared anatomical anchors, also used for animation. The two profiles are
# deliberately different: one shoulder hangs lower and the left leg bows.
def anchors(sign):
    return (
        [(0.223, 0.003, 1.865), (.350, .035, 1.799), (.476, .035, 1.397),
         (.564, .135, 1.028), (.571, .155, .910), (.558, .162, .839)],
        [(.132, -.014, 1.200), (.173, .063, .731), (.165, -.014, .203),
         (.168, .183, .071)],
    ) if sign > 0 else (
        [(-.225, -.022, 1.923), (-.343, -.036, 1.858), (-.477, -.080, 1.470),
         (-.573, .016, 1.088), (-.593, .041, .962), (-.576, .050, .902)],
        [(-.140, -.031, 1.199), (-.188, .025, .720), (-.190, -.038, .181),
         (-.195, .162, .061)],
    )


def add_bone(table, name, parent, start, end, radius):
    table.append((name, parent, start, end, radius))
    return name


def sculpt(destination):
    # 0 is surface, <0 is tissue. Smooth unions precede sculpted recesses.
    grids = [np.arange(lo, hi + GRID, GRID, dtype=np.float32)
             for lo, hi in ((-.85, .85), (-.39, .48), (-.075, 2.55))]
    x, y, z = np.meshgrid(*grids, indexing="ij", sparse=True)
    shape = tuple(map(len, grids))
    field = np.full(shape, .65, np.float32)
    bones = []

    def ellipsoid(center, axes, tilt=0.):
        X = x - center[0]
        Y = y - center[1]
        Z = z - center[2]
        if tilt:
            a, b = np.cos(tilt), np.sin(tilt)
            Y, Z = a * Y + b * Z, a * Z - b * Y
        return (np.sqrt((X / axes[0]) ** 2 + (Y / axes[1]) ** 2 +
                        (Z / axes[2]) ** 2) - 1.) * min(axes)

    def add(d, blend):
        nonlocal field
        gap = np.maximum(blend - np.abs(field - d), 0.)
        field = np.minimum(field, d) - gap * gap / (4 * blend)

    def subtract(d, blend):
        nonlocal field
        d = -d
        gap = np.maximum(blend - np.abs(field - d), 0.)
        field = np.maximum(field, d) + gap * gap / (4 * blend)

    def capsule(a, b, r0, r1, depth=1.):
        dx, dy, dz = (b[0] - a[0], (b[1] - a[1]) / depth, b[2] - a[2])
        radius = dx * dx + dy * dy + dz * dz
        qx, qy, qz = x - a[0], (y - a[1]) / depth, z - a[2]
        t = np.clip((qx * dx + qy * dy + qz * dz) / radius, 0., 1.)
        return np.sqrt((qx - t * dx) ** 2 + (qy - t * dy) ** 2 +
                       (qz - t * dz) ** 2) - (r0 + t * (r1 - r0))

    def e(c, a, k=.041, tilt=0.):
        add(ellipsoid(c, a, tilt), k)

    def c(a, b, r0, r1, k=.038, depth=1.):
        add(capsule(a, b, r0, r1, depth), k)

    # Asymmetric pelvis, narrow abdomen, pronounced lats and long bowed back.
    e((.006, -.001, 1.214), (.238, .156, .177), .058)
    e((-.101, -.054, 1.198), (.126, .141, .155), .053)
    e((.108, -.063, 1.226), (.127, .142, .159), .056)
    e((.005, .014, 1.433), (.164, .119, .250), .061, -.10)
    e((-.008, -.035, 1.618), (.209, .136, .243), .065, -.20)
    e((.005, -.011, 1.737), (.255, .151, .241), .067, .21)
    e((.015, .028, 1.857), (.243, .142, .156), .051)
    c((.02, -.135, 1.335), (-.01, -.152, 1.851), .040, .056, .041)
    e((.012, .110, 1.528), (.129, .060, .165), .037, -.13)
    c((.012, .14, 1.63), (.009, .150, 1.807), .033, .040, .030, .81)

    add_bone(bones, "Root", "", (0., 0., .01), (0., 0., .28), .01)
    add_bone(bones, "Pelvis", "Root", (.002, -.011, 1.187), (.004, -.001, 1.360), .211)
    add_bone(bones, "Spine", "Pelvis", (.004, -.001, 1.360), (-.004, -.043, 1.649), .167)
    add_bone(bones, "Chest", "Spine", (-.004, -.043, 1.649), (.010, .023, 1.934), .228)
    add_bone(bones, "Neck", "Chest", (.010, .023, 1.934), (.039, .118, 2.159), .099)
    add_bone(bones, "Head", "Neck", (.039, .118, 2.159), (.031, .113, 2.460), .146)

    for sign, side in ((-1, "L"), (1, "R")):
        arm, leg = anchors(sign)
        clavicle, shoulder, elbow, wrist, palm, fingers = arm
        hip, knee, ankle, toe = leg
        e((sign * .124, .092, 1.776 + .022 * (sign < 0)),
          (.143, .088, .102), .041, .15)
        c((sign * .060, .117, 1.890), (sign * .256, .082, 1.899 + .018 * (sign < 0)),
          .033, .048, .033, .76)
        c((sign * .078, -.111, 1.847), (sign * .213, -.097, 1.649),
          .061, .048, .038, .83)
        for rib in range(4):
            height = 1.690 - rib * .055
            c((sign * (.056 + .01 * rib), .111, height - .026),
              (sign * (.181 - .014 * rib), .052, height + .006),
              .023, .032, .021, .82)
        c(clavicle, shoulder, .097, .104, .064)
        e(shoulder, (.114, .109, .128), .046)
        c(shoulder, elbow, .102, .058, .045, .912)
        a1 = np.array(shoulder) * .64 + np.array(elbow) * .36
        a2 = np.array(shoulder) * .37 + np.array(elbow) * .63
        a1[1] += .029
        a2[1] += .024
        c(a1, a2, .083, .071, .042, .93)
        e(elbow, (.059, .069, .067), .018)
        c(elbow, wrist, .063, .037, .031, .93)
        ext = np.array(elbow) * .71 + np.array(wrist) * .29
        ext[1] -= .019
        e(ext, (.057, .063, .106), .027, -.33)
        c(wrist, palm, .038, .056, .023, .68)
        c(palm, fingers, .056, .049, .022, .68)
        e(palm, (.058, .045, .084), .025, .17)

        bone_cl = add_bone(bones, "Clavicle." + side, "Chest", clavicle, shoulder, .10)
        bone_arm = add_bone(bones, "UpperArm." + side, bone_cl, shoulder, elbow, .109)
        bone_fore = add_bone(bones, "Forearm." + side, bone_arm, elbow, wrist, .072)
        bone_hand = add_bone(bones, "Hand." + side, bone_fore, wrist, fingers, .055)

        # Fingers have skeletal bases and flexion joints, and are continuous
        # with the palm instead of separate talons. Skin folds form the knuckles.
        for idx, (off, length) in enumerate(zip((-.039, -.012, .016, .044),
                                                (.120, .144, .134, .103))):
            sx, sy, sz = fingers
            finger_start = (sx + sign * off, sy + .004 * (idx - 1), sz + .010 - abs(off) * .19)
            knuckle = (finger_start[0] + sign * off * .20, finger_start[1] + .011,
                       finger_start[2] - length * .52)
            tip = (knuckle[0] - sign * .012, knuckle[1] + .023, finger_start[2] - length)
            r = .0183 - abs(off) * .095
            c(finger_start, knuckle, r, r * .76, .0105)
            e(knuckle, (r * .83, r * .83, r), .008)
            c(knuckle, tip, r * .78, r * .57, .0088)
            head = add_bone(bones, f"Finger{idx+1}.{side}", bone_hand, finger_start, knuckle, r)
            add_bone(bones, f"FingerTip{idx+1}.{side}", head, knuckle, tip, r * .67)

        tx, ty, tz = palm
        thumb_start = (tx - sign * .026, ty + .003, tz + .017)
        thumb_mid = (tx - sign * .072, ty + .024, tz - .034)
        thumb_tip = (tx - sign * .075, ty + .051, tz - .091)
        c(thumb_start, thumb_mid, .028, .020, .017)
        c(thumb_mid, thumb_tip, .020, .011, .011)
        thumb = add_bone(bones, "Thumb." + side, bone_hand, thumb_start, thumb_mid, .025)
        add_bone(bones, "ThumbTip." + side, thumb, thumb_mid, thumb_tip, .017)

        c(hip, knee, .112, .070, .061, 1.16)
        thigh = np.array(hip) * .57 + np.array(knee) * .43
        thigh[1] += .035
        e(thigh, (.106, .114, .201), .053, -.15)
        e((knee[0], knee[1] + .035, knee[2]), (.066, .073, .080), .030)
        c(knee, ankle, .070, .040, .033, .94)
        calf = np.array(knee) * .65 + np.array(ankle) * .35
        calf[1] -= .026
        e(calf, (.073, .078, .163), .031, .20)
        e((ankle[0], ankle[1] - .007, .097), (.065, .095, .074), .025)
        c((ankle[0], ankle[1], .081), (toe[0], toe[1], .059), .058, .064, .021, 1.15)
        e((toe[0] - sign * .021, toe[1] + .005, .047), (.068, .058, .038), .020)
        thigh_bone = add_bone(bones, "Thigh." + side, "Pelvis", hip, knee, .118)
        shin = add_bone(bones, "Shin." + side, thigh_bone, knee, ankle, .070)
        add_bone(bones, "Foot." + side, shin, ankle, toe, .079)

    # Neck tendons and a folded, dragged-forward face. No gore, exposed flesh
    # or luminous eyes. Cavities are carved into the same skin surface.
    c((.005, .019, 1.875), (.036, .113, 2.163), .096, .087, .052)
    for sign in (-1, 1):
        c((sign * .055, .125, 1.921), (.034 + sign * .070, .111, 2.147),
          .034, .037, .022)
    e((.038, .102, 2.279), (.139, .122, .186), .052, -.17)
    e((.033, .156, 2.238), (.119, .111, .131), .043, .11)
    e((.030, .181, 2.137), (.090, .081, .085), .048, .24)
    e((.018, .226, 2.108), (.064, .052, .045), .028)
    for sign in (-1, 1):
        e((.026 + sign * .107, .110, 2.220),
          (.041, .043, .075 if sign > 0 else .060), .023, .25)
        e((.027 + sign * .081, .226, 2.220 + sign * .009),
          (.063, .059, .044), .023, .28 * sign)
        e((.027 + sign * .063, .221, 2.306 + sign * .012),
          (.064, .054, .032), .029, -.15)
        e((.028 + sign * .037, .231, 2.171),
          (.041, .040, .032), .019)
    c((.023, .231, 2.299), (.011, .286, 2.230), .034, .031, .018)
    e((.013, .293, 2.224), (.035, .044, .028), .020, .22)
    e((.039, .275, 2.214), (.021, .029, .014), .014)
    e((-.011, .275, 2.215), (.019, .025, .015), .014)
    for sign in (-1, 1):
        # Deep unequal blind sockets read clearly in silhouette and flashlight.
        subtract(ellipsoid((.031 + sign * .063, .275, 2.278 + sign * .009),
                          (.042, .042, .029), .08), .012)
        subtract(ellipsoid((.015 + sign * .018, .309, 2.215),
                          (.011, .021, .010), .33), .006)
        c((.021 + sign * .009, .272, 2.174),
          (.023 + sign * .066, .260, 2.170 + .006 * sign),
          .014, .012, .012, .88)
        c((.022 + sign * .008, .270, 2.152),
          (.023 + sign * .064, .258, 2.163 + .006 * sign),
          .013, .010, .011, .82)
        subtract(capsule((.023, .279, 2.163), (.023 + sign * .064, .269, 2.166 + .006 * sign),
                         .009, .007, 1.20), .005)
        subtract(capsule((.028 + sign * .103, .233, 2.254),
                         (.017 + sign * .070, .251, 2.132),
                         .010, .006, 1.20), .010)

    # Subtle irregularities live in the unified surface rather than decals.
    envelope = (.56 + .44 * np.sin(15 * z + 4 * x)**2) * np.clip(z * 9., 0., 1.)
    grain = (np.sin(32 * x + 5 * np.sin(21 * z)) * np.sin(31 * y + 10 * z) +
             .65 * np.sin(54 * z + 12 * y + 3 * np.sin(27 * x))) * .0026
    folds = .0036 * np.sin(21*z + 18*y + 2*np.sin(18*x)) * np.sin(14*y-16*x)
    field += (grain + folds) * envelope
    # Flatten soles slightly without creating an extra object or hidden floor.
    field = np.maximum(field, .008 - z)

    vertices, faces, _, _ = marching_cubes(field, level=0., spacing=(GRID,) * 3,
                                            allow_degenerate=False)
    vertices += np.array([a[0] for a in grids], dtype=np.float32)
    # marching_cubes gradient convention points inwards for this SDF.
    # Calculate signed volume and flip exactly once if needed.
    tri = vertices[faces]
    signed = np.einsum("ij,ij->i", tri[:, 0], np.cross(tri[:, 1], tri[:, 2])).sum()
    if signed < 0:
        faces = faces[:, ::-1]
    np.savez(destination, verts=vertices, faces=faces,
             bones=np.array([(name, parent, *(str(q) for q in start), *(str(q) for q in end), str(radius))
                             for name, parent, start, end, radius in bones]))
    print(f"Unified sculpt: {len(vertices):,} vertices, {len(faces):,} triangles")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--blender", default="blender")
    parser.add_argument("--output", type=Path, default=ROOT / "backrooms/models/skinstealer.glb")
    parser.add_argument("--preview", type=Path)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "sculpt.npz"
        sculpt(path)
        cmd = [args.blender, "-b", "--factory-startup", "--python-exit-code", "7",
               "-P", str(ROOT / "tools/rig_skinstealer.py"), "--", str(path),
               str(args.output.resolve())]
        if args.preview:
            cmd.append(str(args.preview.resolve()))
        subprocess.run(cmd, check=True)


if __name__ == "__main__":
    main()
