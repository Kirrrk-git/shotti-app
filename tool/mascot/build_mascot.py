"""Parametric SVG mascot generator for Shotti (26 states + silhouette path).

Generates crisp, resolution-independent SVG files from shared vector body parts
under assets/mascot/svg/ and writes lib/core/widgets/mascot/shotti_silhouette.dart
for the splash circle-to-mascot morph. Uses Python standard library only.
"""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SVG_DIR = ROOT / "assets" / "mascot" / "svg"
SILHOUETTE_DART = ROOT / "lib" / "core" / "widgets" / "mascot" / "shotti_silhouette.dart"

# Shared palette constants (Heartbeat coral & warm plum studio)
OUTLINE = "#B8204B"
INK = "#3B0B24"
BLUSH = "#FFA8C8"
INNER_EAR = "#FFB6D4"
INNER_EAR_HI = "#FFDDE9"
TONGUE = "#FF4D79"
ROSE = "#C92450"
APRICOT = "#FFB046"
CORAL_SPARK = "#FF4D79"
MINT = "#35D6C0"
SLATE_DARK = "#5E5256"
SLATE_BORDER = "#8B7980"

# Canonical untransformed full-body silhouette (pose_floaty contour).
# Clockwise from top crown center in a 256x256 viewBox.
# Head + ears occupy ~55% of height; torso tapers into a right-curled tail.
BODY_FLOATY_PATH = (
    "M 128 42 "
    "C 141 42 151 44 159 47 "
    "C 171 30 184 21 193 23 "
    "C 202 25 206 47 204 75 "
    "C 214 95 213 127 184 138 "
    "C 190 158 186 188 164 205 "
    "C 172 216 186 219 193 211 "
    "C 194 226 175 239 147 237 "
    "C 103 234 72 206 72 164 "
    "C 72 151 74 143 72 138 "
    "C 43 127 42 95 52 75 "
    "C 50 47 54 25 63 23 "
    "C 72 21 85 30 97 47 "
    "C 105 44 115 42 128 42 Z"
)

# Balanced centered teardrop silhouette (for upright / front-facing poses)
BODY_UPRIGHT_PATH = (
    "M 128 42 "
    "C 141 42 151 44 159 47 "
    "C 171 30 184 21 193 23 "
    "C 202 25 206 47 204 75 "
    "C 214 95 213 127 184 138 "
    "C 191 159 186 196 160 215 "
    "C 146 225 140 232 146 239 "
    "C 132 241 118 232 114 220 "
    "C 78 206 67 166 72 138 "
    "C 43 127 42 95 52 75 "
    "C 50 47 54 25 63 23 "
    "C 72 21 85 30 97 47 "
    "C 105 44 115 42 128 42 Z"
)

# Head-only chubby contour in a 256x200 viewBox (rounded ears + chubby cheeks)
HEAD_ONLY_PATH = (
    "M 128 38 "
    "C 143 38 155 40 163 44 "
    "C 176 23 191 13 201 16 "
    "C 211 19 215 44 213 76 "
    "C 225 99 223 139 194 157 "
    "C 176 169 154 174 128 174 "
    "C 102 174 80 169 62 157 "
    "C 33 139 31 99 43 76 "
    "C 41 44 45 19 55 16 "
    "C 65 13 80 23 93 44 "
    "C 101 40 113 38 128 38 Z"
)


def shared_defs(grad_id: str = "bodyGrad", clip_id: str = "bodyClip", clip_path: str = BODY_FLOATY_PATH) -> str:
    return f"""  <defs>
    <radialGradient id="{grad_id}" cx="45%" cy="28%" r="72%" fx="40%" fy="24%">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="56%" stop-color="#FFF3F8"/>
      <stop offset="100%" stop-color="#FFD1E2"/>
    </radialGradient>
    <linearGradient id="armGrad" x1="20%" y1="0%" x2="80%" y2="100%">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="100%" stop-color="#FFDCE8"/>
    </linearGradient>
    <linearGradient id="cloudGrad" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="100%" stop-color="#FFE5EE"/>
    </linearGradient>
    <linearGradient id="heartGrad" x1="20%" y1="0%" x2="80%" y2="100%">
      <stop offset="0%" stop-color="#FF8BB4"/>
      <stop offset="100%" stop-color="#C92450"/>
    </linearGradient>
    <linearGradient id="blanketGrad" x1="20%" y1="0%" x2="80%" y2="100%">
      <stop offset="0%" stop-color="#FFF0F5"/>
      <stop offset="100%" stop-color="#FFACC9"/>
    </linearGradient>
    <clipPath id="{clip_id}">
      <path d="{clip_path}"/>
    </clipPath>
  </defs>"""


def inner_ears(dy: float = 0.0, head_wide: bool = False) -> str:
    if head_wide:
        return f"""    <path d="M 61 32 C 69 33 80 41 86 52 C 75 55 64 62 58 71 C 55 56 56 41 61 32 Z" fill="{INNER_EAR}" transform="translate(0,{dy})"/>
    <path d="M 63 39 C 69 40 76 46 79 52 C 72 54 65 58 61 63 C 60 54 60 45 63 39 Z" fill="{INNER_EAR_HI}" opacity="0.65" transform="translate(0,{dy})"/>
    <path d="M 195 32 C 187 33 176 41 170 52 C 181 55 192 62 198 71 C 201 56 200 41 195 32 Z" fill="{INNER_EAR}" transform="translate(0,{dy})"/>
    <path d="M 193 39 C 187 40 180 46 177 52 C 184 54 191 58 195 63 C 196 54 196 45 193 39 Z" fill="{INNER_EAR_HI}" opacity="0.65" transform="translate(0,{dy})"/>"""
    return f"""    <path d="M 65 36 C 72 37 82 44 87 53 C 77 56 67 62 61 70 C 59 56 60 44 65 36 Z" fill="{INNER_EAR}" transform="translate(0,{dy})"/>
    <path d="M 67 42 C 72 43 78 48 81 53 C 74 55 68 58 64 63 C 63 54 64 47 67 42 Z" fill="{INNER_EAR_HI}" opacity="0.65" transform="translate(0,{dy})"/>
    <path d="M 191 36 C 184 37 174 44 169 53 C 179 56 189 62 195 70 C 197 56 196 44 191 36 Z" fill="{INNER_EAR}" transform="translate(0,{dy})"/>
    <path d="M 189 42 C 184 43 178 48 175 53 C 182 55 188 58 192 63 C 193 54 192 47 189 42 Z" fill="{INNER_EAR_HI}" opacity="0.65" transform="translate(0,{dy})"/>"""


def body_layer(path: str, show_chin: bool = True, clip_id: str = "bodyClip", is_head_only: bool = False) -> str:
    chin = (
        f'    <path d="M 96 141 Q 128 149 160 141" fill="none" stroke="{OUTLINE}" '
        f'stroke-width="2.4" stroke-linecap="round" opacity="0.42"/>\n'
        if show_chin
        else ""
    )
    shadow_y = 178 if is_head_only else 212
    shadow_ry = 26 if is_head_only else 44
    return f"""    <path d="{path}" fill="url(#bodyGrad)"/>
    <g clip-path="url(#{clip_id})">
      <ellipse cx="140" cy="{shadow_y}" rx="98" ry="{shadow_ry}" fill="#FFACC9" opacity="0.26"/>
      <ellipse cx="110" cy="60" rx="50" ry="20" fill="#FFFFFF" opacity="0.58"/>
    </g>
{chin}    <path d="{path}" fill="none" stroke="{OUTLINE}" stroke-width="3.6" stroke-linejoin="round" stroke-linecap="round"/>"""


def cheeks(cy: float = 115.0, lx: float = 79.0, rx: float = 177.0, rx_size: float = 12.5, opacity: float = 0.75) -> str:
    return (
        f'    <ellipse cx="{lx}" cy="{cy}" rx="{rx_size}" ry="{rx_size * 0.56:.1f}" fill="{BLUSH}" opacity="{opacity}"/>\n'
        f'    <ellipse cx="{rx}" cy="{cy}" rx="{rx_size}" ry="{rx_size * 0.56:.1f}" fill="{BLUSH}" opacity="{opacity}"/>'
    )


def glossy_eye(cx: float, cy: float, rx: float = 11.4, ry: float = 14.8, look_dx: float = 0.0, look_dy: float = 0.0) -> str:
    hx = cx - 3.6 + look_dx
    hy = cy - 5.2 + look_dy
    sx = cx + 3.6 + look_dx * 0.7
    sy = cy + 4.8 + look_dy * 0.7
    return (
        f'    <ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{INK}"/>\n'
        f'    <ellipse cx="{cx + look_dx * 0.5}" cy="{cy + ry * 0.48}" rx="{rx * 0.58:.1f}" ry="{ry * 0.24:.1f}" fill="#7A1C46" opacity="0.72"/>\n'
        f'    <circle cx="{hx:.1f}" cy="{hy:.1f}" r="{rx * 0.36:.1f}" fill="#FFFFFF"/>\n'
        f'    <circle cx="{sx:.1f}" cy="{sy:.1f}" r="{rx * 0.16:.1f}" fill="#FFFFFF"/>'
    )


def eyes(kind: str, cy: float = 95.0, lx: float = 95.0, rx_pos: float = 161.0, scale: float = 1.0) -> str:
    s = scale
    if kind == "open":
        return glossy_eye(lx, cy, 11.4 * s, 14.8 * s) + "\n" + glossy_eye(rx_pos, cy, 11.4 * s, 14.8 * s)
    if kind == "surprised":
        return glossy_eye(lx, cy, 13.6 * s, 16.5 * s) + "\n" + glossy_eye(rx_pos, cy, 13.6 * s, 16.5 * s)
    if kind == "side_shy":
        return (
            glossy_eye(lx, cy + 2, 11.5 * s, 14.6 * s, look_dx=3.2, look_dy=1.2)
            + "\n"
            + glossy_eye(rx_pos, cy + 2, 11.5 * s, 14.6 * s, look_dx=3.2, look_dy=1.2)
            + f'\n    <path d="M {lx - 11 * s} {cy - 19 * s} Q {lx - 1} {cy - 24 * s} {lx + 10 * s} {cy - 20 * s}" fill="none" stroke="{INK}" stroke-width="3.4" stroke-linecap="round"/>'
            + f'\n    <path d="M {rx_pos - 10 * s} {cy - 20 * s} Q {rx_pos + 1} {cy - 24 * s} {rx_pos + 11 * s} {cy - 19 * s}" fill="none" stroke="{INK}" stroke-width="3.4" stroke-linecap="round"/>'
        )
    if kind == "happy":
        w = 13.0 * s
        h = 12.5 * s
        return (
            f'    <path d="M {lx - w} {cy + 3} Q {lx} {cy - h} {lx + w} {cy + 3}" fill="none" stroke="{INK}" stroke-width="{4.6 * s:.1f}" stroke-linecap="round"/>\n'
            f'    <path d="M {rx_pos - w} {cy + 3} Q {rx_pos} {cy - h} {rx_pos + w} {cy + 3}" fill="none" stroke="{INK}" stroke-width="{4.6 * s:.1f}" stroke-linecap="round"/>'
        )
    if kind == "proud":
        w = 13.5 * s
        h = 13.5 * s
        return (
            f'    <path d="M {lx - w} {cy + 4} Q {lx} {cy - h} {lx + w} {cy + 4}" fill="none" stroke="{INK}" stroke-width="{4.8 * s:.1f}" stroke-linecap="round"/>\n'
            f'    <path d="M {rx_pos - w} {cy + 4} Q {rx_pos} {cy - h} {rx_pos + w} {cy + 4}" fill="none" stroke="{INK}" stroke-width="{4.8 * s:.1f}" stroke-linecap="round"/>\n'
            f'    <path d="M {lx - 10} {cy - 16} Q {lx} {cy - 22} {lx + 10} {cy - 16}" fill="none" stroke="{OUTLINE}" stroke-width="3.2" stroke-linecap="round"/>\n'
            f'    <path d="M {rx_pos - 10} {cy - 16} Q {rx_pos} {cy - 22} {rx_pos + 10} {cy - 16}" fill="none" stroke="{OUTLINE}" stroke-width="3.2" stroke-linecap="round"/>'
        )
    if kind == "wink":
        w = 13.0 * s
        return (
            glossy_eye(lx, cy, 11.4 * s, 14.8 * s)
            + f'\n    <path d="M {rx_pos - w} {cy + 3} Q {rx_pos} {cy - 11 * s} {rx_pos + w} {cy + 3}" fill="none" stroke="{INK}" stroke-width="{4.6 * s:.1f}" stroke-linecap="round"/>'
        )
    if kind == "closed":
        w = 13.5 * s
        return (
            f'    <path d="M {lx - w} {cy - 2} Q {lx} {cy + 11 * s} {lx + w} {cy - 2}" fill="none" stroke="{INK}" stroke-width="{4.4 * s:.1f}" stroke-linecap="round"/>\n'
            f'    <path d="M {rx_pos - w} {cy - 2} Q {rx_pos} {cy + 11 * s} {rx_pos + w} {cy - 2}" fill="none" stroke="{INK}" stroke-width="{4.4 * s:.1f}" stroke-linecap="round"/>'
        )
    if kind == "excited":
        dx = 12.0 * s
        dy = 10.5 * s
        return (
            f'    <path d="M {lx - dx} {cy - dy} L {lx + dx * 0.85} {cy + 1} L {lx - dx} {cy + dy + 2}" fill="none" stroke="{INK}" stroke-width="{5.0 * s:.1f}" stroke-linecap="round" stroke-linejoin="round"/>\n'
            f'    <path d="M {rx_pos + dx} {cy - dy} L {rx_pos - dx * 0.85} {cy + 1} L {rx_pos + dx} {cy + dy + 2}" fill="none" stroke="{INK}" stroke-width="{5.0 * s:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
        )
    if kind == "in_love":
        def heart_eye(x: float, y: float) -> str:
            hs = s * 1.15
            return (
                f'    <path d="M {x} {y + 13 * hs:.1f} '
                f'C {x - 17 * hs:.1f} {y + 1} {x - 17 * hs:.1f} {y - 13 * hs:.1f} {x - 6 * hs:.1f} {y - 13 * hs:.1f} '
                f'C {x - 1} {y - 13 * hs:.1f} {x} {y - 8 * hs:.1f} {x} {y - 8 * hs:.1f} '
                f'C {x} {y - 8 * hs:.1f} {x + 1} {y - 13 * hs:.1f} {x + 6 * hs:.1f} {y - 13 * hs:.1f} '
                f'C {x + 17 * hs:.1f} {y - 13 * hs:.1f} {x + 17 * hs:.1f} {y + 1} {x} {y + 13 * hs:.1f} Z" '
                f'fill="url(#heartGrad)" stroke="#BE2B57" stroke-width="2.2" stroke-linejoin="round"/>\n'
                f'    <circle cx="{x - 6 * hs:.1f}" cy="{y - 5.5 * hs:.1f}" r="{2.8 * hs:.1f}" fill="#FFFFFF" opacity="0.88"/>'
            )

        return heart_eye(lx, cy) + "\n" + heart_eye(rx_pos, cy)
    if kind == "focused":
        r = 13.0 * s
        return (
            f'    <path d="M {lx - r} {cy - 4} L {lx + r} {cy - 1} A {r} {r * 1.1:.1f} 0 1 1 {lx - r} {cy - 4} Z" fill="{INK}"/>\n'
            f'    <circle cx="{lx - 3.5}" cy="{cy + 3}" r="{3.1 * s:.1f}" fill="#FFFFFF"/>\n'
            f'    <path d="M {lx - r - 2} {cy - 8} L {lx + r + 1} {cy - 2}" fill="none" stroke="{INK}" stroke-width="4.2" stroke-linecap="round"/>\n'
            f'    <path d="M {rx_pos - r} {cy - 1} L {rx_pos + r} {cy - 4} A {r} {r * 1.1:.1f} 0 1 1 {rx_pos - r} {cy - 1} Z" fill="{INK}"/>\n'
            f'    <circle cx="{rx_pos - 3.5}" cy="{cy + 3}" r="{3.1 * s:.1f}" fill="#FFFFFF"/>\n'
            f'    <path d="M {rx_pos - r - 1} {cy - 2} L {rx_pos + r + 2} {cy - 8}" fill="none" stroke="{INK}" stroke-width="4.2" stroke-linecap="round"/>'
        )
    if kind == "thinking":
        r = 12.5 * s
        return (
            f'    <path d="M {lx - r} {cy - 4} Q {lx} {cy - 7} {lx + r} {cy - 4} L {lx + r - 1} {cy + 6} Q {lx} {cy + 13} {lx - r + 1} {cy + 6} Z" fill="{INK}"/>\n'
            f'    <circle cx="{lx + 3.5}" cy="{cy + 1.5}" r="2.8" fill="#FFFFFF"/>\n'
            f'    <path d="M {lx - r - 2} {cy - 9} L {lx + r + 2} {cy - 9}" fill="none" stroke="{INK}" stroke-width="3.8" stroke-linecap="round"/>\n'
            + glossy_eye(rx_pos, cy - 1, 12.0 * s, 14.5 * s, look_dx=3.8, look_dy=-3.8)
            + f'\n    <path d="M {rx_pos - 11} {cy - 21} Q {rx_pos} {cy - 27} {rx_pos + 11} {cy - 20}" fill="none" stroke="{INK}" stroke-width="3.4" stroke-linecap="round"/>'
        )
    raise ValueError(f"Unknown eyes kind: {kind}")


def mouth(kind: str, cx: float = 128.0, cy: float = 107.0, scale: float = 1.0) -> str:
    s = scale
    if kind == "cat_w":
        return (
            f'    <path d="M {cx - 12 * s} {cy - 1} Q {cx - 6 * s} {cy + 8 * s} {cx} {cy} '
            f'Q {cx + 6 * s} {cy + 8 * s} {cx + 12 * s} {cy - 1}" '
            f'fill="none" stroke="{INK}" stroke-width="{3.6 * s:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
        )
    if kind == "open_smile":
        return (
            f'    <path d="M {cx - 12 * s} {cy - 1} Q {cx - 6 * s} {cy + 6.5 * s} {cx} {cy} '
            f'Q {cx + 6 * s} {cy + 6.5 * s} {cx + 12 * s} {cy - 1}" '
            f'fill="none" stroke="{INK}" stroke-width="{3.6 * s:.1f}" stroke-linecap="round" stroke-linejoin="round"/>\n'
            f'    <path d="M {cx - 8 * s} {cy + 2.5 * s} Q {cx} {cy + 18 * s} {cx + 8 * s} {cy + 2.5 * s} Q {cx} {cy + 5.5 * s} {cx - 8 * s} {cy + 2.5 * s} Z" '
            f'fill="{INK}" stroke="{INK}" stroke-width="2.0" stroke-linejoin="round"/>\n'
            f'    <ellipse cx="{cx}" cy="{cy + 9.8 * s}" rx="{4.8 * s:.1f}" ry="{3.4 * s:.1f}" fill="{TONGUE}"/>'
        )
    if kind == "o_small":
        return f'    <ellipse cx="{cx}" cy="{cy + 4}" rx="{4.8 * s:.1f}" ry="{6.2 * s:.1f}" fill="{TONGUE}" stroke="{INK}" stroke-width="3.0"/>'
    if kind == "o_surprised":
        return f'    <ellipse cx="{cx}" cy="{cy + 7}" rx="{8.2 * s:.1f}" ry="{10.6 * s:.1f}" fill="{TONGUE}" stroke="{INK}" stroke-width="3.2"/>'
    if kind == "thinking":
        return f'    <path d="M {cx - 7} {cy + 6} Q {cx} {cy + 1} {cx + 7} {cy + 5}" fill="none" stroke="{INK}" stroke-width="3.4" stroke-linecap="round"/>'
    if kind == "cheeky_tongue":
        return (
            f'    <path d="M {cx - 12 * s} {cy - 1} Q {cx - 6 * s} {cy + 6.5 * s} {cx} {cy} '
            f'Q {cx + 6 * s} {cy + 6.5 * s} {cx + 12 * s} {cy - 1}" '
            f'fill="none" stroke="{INK}" stroke-width="{3.6 * s:.1f}" stroke-linecap="round" stroke-linejoin="round"/>\n'
            f'    <path d="M {cx - 7 * s} {cy + 3.5 * s} L {cx + 7 * s} {cy + 3.5 * s} C {cx + 7 * s} {cy + 18 * s} {cx - 7 * s} {cy + 18 * s} {cx - 7 * s} {cy + 3.5 * s} Z" '
            f'fill="{TONGUE}" stroke="{INK}" stroke-width="2.8" stroke-linejoin="round"/>\n'
            f'    <line x1="{cx}" y1="{cy + 5 * s}" x2="{cx}" y2="{cy + 12.5 * s}" stroke="{INK}" stroke-width="2.2" stroke-linecap="round"/>'
        )
    raise ValueError(f"Unknown mouth kind: {kind}")


def paw_pads(cx: float, cy: float, angle: float = 0.0) -> str:
    return (
        f'    <g transform="translate({cx},{cy}) rotate({angle})">\n'
        f'      <ellipse cx="0" cy="2.5" rx="4.6" ry="3.4" fill="{INNER_EAR}"/>\n'
        f'      <circle cx="-5.2" cy="-3.5" r="2.0" fill="{INNER_EAR}"/>\n'
        f'      <circle cx="0" cy="-5.2" r="2.0" fill="{INNER_EAR}"/>\n'
        f'      <circle cx="5.2" cy="-3.5" r="2.0" fill="{INNER_EAR}"/>\n'
        f'    </g>'
    )


def arm_nub(d: str) -> str:
    return (
        f'    <path d="{d}" fill="url(#armGrad)" stroke="{OUTLINE}" '
        f'stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>'
    )


def arms(kind: str) -> str:
    left_relaxed = arm_nub("M 74 148 C 54 156 44 176 54 184 C 63 190 77 177 82 164")
    right_relaxed = arm_nub("M 182 148 C 202 156 212 176 202 184 C 193 190 179 177 174 164")
    left_wave = (
        arm_nub("M 72 156 C 50 156 24 144 25 123 C 26 108 43 107 52 119 C 59 128 66 138 77 142")
        + "\n"
        + paw_pads(38, 125, -24)
    )
    right_wave = (
        arm_nub("M 184 156 C 206 156 232 144 231 123 C 230 108 213 107 204 119 C 197 128 190 138 179 142")
        + "\n"
        + paw_pads(218, 125, 24)
    )
    if kind == "relaxed":
        return left_relaxed + "\n" + right_relaxed
    if kind == "wave_left":
        return left_wave + "\n" + right_relaxed
    if kind == "wave_right":
        return left_relaxed + "\n" + right_wave
    if kind == "wave_both":
        return left_wave + "\n" + right_wave
    if kind == "paws_mouth":
        # Arms emerging cleanly from torso edges and curling up toward cheeks
        p_l = arm_nub("M 74 146 C 68 164 82 182 99 177 C 113 173 116 151 107 141 C 99 135 90 143 87 154")
        p_r = arm_nub("M 182 146 C 188 164 174 182 157 177 C 143 173 140 151 149 141 C 157 135 166 143 169 154")
        return p_l + "\n" + p_r
    if kind == "shy_together":
        # Arms tucking bashfully inward from outer sides to touch fingertips at center
        p_l = arm_nub("M 74 147 C 72 167 96 180 116 176 C 125 174 125 160 113 155 C 103 151 94 155 88 160")
        p_r = arm_nub("M 182 147 C 184 167 160 180 140 176 C 131 174 131 160 143 155 C 153 151 162 155 168 160")
        return p_l + "\n" + p_r
    if kind == "dash_left":
        p_l = arm_nub("M 72 146 C 48 144 35 153 38 163 C 41 171 60 168 76 159")
        p_r = arm_nub("M 108 152 C 92 164 85 177 95 182 C 104 187 120 172 126 158")
        return p_l + "\n" + p_r
    raise ValueError(f"Unknown arms kind: {kind}")


def sparkle(cx: float, cy: float, r: float, color: str) -> str:
    ir = r * 0.28
    pts = [
        (cx, cy - r),
        (cx + ir, cy - ir),
        (cx + r, cy),
        (cx + ir, cy + ir),
        (cx, cy + r),
        (cx - ir, cy + ir),
        (cx - r, cy),
        (cx - ir, cy - ir),
    ]
    d = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"
    return f'    <path d="{d}" fill="{color}"/>'


def mini_heart(cx: float, cy: float, s: float, color: str = ROSE) -> str:
    return (
        f'    <path d="M {cx} {cy + s * 0.9} '
        f'C {cx - s * 1.2} {cy + s * 0.1} {cx - s * 1.2} {cy - s * 0.9} {cx - s * 0.45} {cy - s * 0.9} '
        f'C {cx - s * 0.1} {cy - s * 0.9} {cx} {cy - s * 0.55} {cx} {cy - s * 0.55} '
        f'C {cx} {cy - s * 0.55} {cx + s * 0.1} {cy - s * 0.9} {cx + s * 0.45} {cy - s * 0.9} '
        f'C {cx + s * 1.2} {cy - s * 0.9} {cx + s * 1.2} {cy + s * 0.1} {cx} {cy + s * 0.9} Z" '
        f'fill="{color}"/>'
    )


def wrap_svg(content: str, viewbox: str = "0 0 256 256", clip_path: str = BODY_FLOATY_PATH) -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{viewbox}">\n'
        f"{shared_defs(clip_path=clip_path)}\n"
        f"{content}\n"
        f"</svg>\n"
    )


def build_standard_pose(
    *,
    body_path: str = BODY_FLOATY_PATH,
    eye_kind: str = "open",
    mouth_kind: str = "cat_w",
    arm_kind: str = "relaxed",
    transform: str = "",
    extra_before: str = "",
    extra_after: str = "",
    show_chin: bool = True,
) -> str:
    inner = "\n".join(
        [
            body_layer(body_path, show_chin=show_chin),
            inner_ears(),
            cheeks(),
            eyes(eye_kind),
            mouth(mouth_kind),
            arms(arm_kind),
        ]
    )
    if transform:
        inner = f'  <g transform="{transform}">\n{inner}\n  </g>'
    parts = [p for p in (extra_before, inner, extra_after) if p]
    return wrap_svg("\n".join(parts), clip_path=body_path)


def build_peekaboo() -> str:
    shotti = "\n".join(
        [
            body_layer(BODY_FLOATY_PATH, show_chin=True),
            inner_ears(),
            cheeks(),
            eyes("open"),
            mouth("cat_w"),
        ]
    )
    # Visible slate wall on both light and dark canvases
    wall = (
        f'  <rect x="34" y="22" width="32" height="212" rx="7" fill="{SLATE_DARK}" stroke="{SLATE_BORDER}" stroke-width="3.2"/>\n'
        '  <line x1="59" y1="28" x2="59" y2="228" stroke="#BBA4AC" stroke-width="2.0" stroke-linecap="round" opacity="0.65"/>'
    )
    grip_paw = arm_nub("M 79 138 C 54 134 49 154 66 159 C 78 162 86 152 85 144")
    defs_extra = (
        '  <defs>\n'
        '    <clipPath id="peekClip"><rect x="64" y="0" width="192" height="256"/></clipPath>\n'
        '  </defs>\n'
    )
    body = (
        f"{defs_extra}"
        f'  <g clip-path="url(#peekClip)">\n'
        f'    <g transform="translate(8, 6) rotate(5 128 128)">\n{shotti}\n    </g>\n'
        f"  </g>\n"
        f"{wall}\n"
        f"{grip_paw}"
    )
    return wrap_svg(body, clip_path=BODY_FLOATY_PATH)


def build_dreamer() -> str:
    cloud = (
        '  <path d="M 48 210 C 26 210 19 186 37 172 C 33 152 52 138 72 145 '
        'C 86 128 112 128 128 139 C 145 128 172 128 186 145 '
        'C 206 138 223 152 219 172 C 237 186 230 210 208 210 '
        'C 188 220 156 218 128 216 C 100 218 68 220 48 210 Z" '
        f'fill="url(#cloudGrad)" stroke="{OUTLINE}" stroke-width="3.6" stroke-linejoin="round"/>\n'
        '  <path d="M 48 198 Q 128 211 208 198" fill="none" stroke="#FFACC9" stroke-width="3.0" stroke-linecap="round" opacity="0.48"/>'
    )
    # Cozy sleeping body tucked onto cloud with gentle tail curl on the right
    sleep_body = (
        "M 122 50 C 135 50 145 52 153 55 "
        "C 164 39 176 31 184 33 C 192 35 196 56 194 82 "
        "C 206 102 206 132 188 148 "
        "C 202 151 214 158 216 147 C 219 162 202 172 174 168 "
        "C 158 167 142 167 122 167 "
        "C 98 167 78 162 64 150 "
        "C 42 134 41 102 51 82 "
        "C 49 56 53 35 61 33 C 69 31 81 39 91 55 "
        "C 99 52 109 50 122 50 Z"
    )
    cat = "\n".join(
        [
            body_layer(sleep_body, show_chin=False, clip_id="sleepClip"),
            inner_ears(dy=8),
            cheeks(cy=122, lx=73, rx=171),
            eyes("closed", cy=103, lx=89, rx_pos=155),
            mouth("cat_w", cx=122, cy=115),
            arm_nub("M 74 147 C 82 157 100 163 112 159 C 116 153 107 146 92 145"),
            arm_nub("M 170 147 C 162 157 144 163 132 159 C 128 153 137 146 152 145"),
        ]
    )
    sparkles = sparkle(216, 52, 10, CORAL_SPARK) + "\n" + sparkle(38, 66, 8, APRICOT)
    return wrap_svg(cloud + "\n" + cat + "\n" + sparkles, clip_path=sleep_body)


def build_heartful() -> str:
    heart = (
        '  <path d="M 128 212 '
        'C 82 183 78 144 102 135 C 116 130 125 140 128 147 '
        'C 131 140 140 130 154 135 C 178 144 174 183 128 212 Z" '
        'fill="url(#heartGrad)" stroke="#BE2B57" stroke-width="3.2" stroke-linejoin="round"/>\n'
        '  <ellipse cx="107" cy="153" rx="7" ry="4" transform="rotate(-30 107 153)" fill="#FFFFFF" opacity="0.55"/>'
    )
    hug_arms = (
        arm_nub("M 74 146 C 72 164 90 174 108 169 C 115 166 114 154 101 151")
        + "\n"
        + arm_nub("M 182 146 C 184 164 166 174 148 169 C 141 166 142 154 155 151")
    )
    base = "\n".join(
        [
            body_layer(BODY_UPRIGHT_PATH, show_chin=True),
            inner_ears(),
            cheeks(),
            eyes("happy"),
            mouth("cat_w"),
            heart,
            hug_arms,
            mini_heart(212, 66, 8.5),
            mini_heart(44, 82, 6.5, BLUSH),
        ]
    )
    return wrap_svg(base, clip_path=BODY_UPRIGHT_PATH)


def build_zoom() -> str:
    # Horizontal gliding silhouette dashing left with swept-back wispy tail
    zoom_body = (
        "M 86 48 "
        "C 99 45 109 47 118 50 "
        "C 131 35 144 27 152 30 C 159 33 158 56 151 82 "
        "C 162 103 161 128 145 144 "
        "C 164 158 190 164 214 156 C 204 172 184 182 162 180 "
        "C 178 188 194 189 204 184 C 188 202 152 208 118 197 "
        "C 74 184 44 154 44 114 "
        "C 41 96 42 74 52 57 "
        "C 48 34 52 17 61 17 C 70 17 80 28 86 48 Z"
    )
    inner = "\n".join(
        [
            body_layer(BODY_FLOATY_PATH, show_chin=True),
            inner_ears(),
            cheeks(),
            eyes("wink"),
            mouth("open_smile"),
            arms("dash_left"),
        ]
    )
    speed = (
        f'  <line x1="176" y1="88" x2="236" y2="88" stroke="{CORAL_SPARK}" stroke-width="4.4" stroke-linecap="round"/>\n'
        f'  <line x1="190" y1="110" x2="244" y2="110" stroke="{CORAL_SPARK}" stroke-width="3.8" stroke-linecap="round" opacity="0.82"/>\n'
        f'  <line x1="184" y1="132" x2="230" y2="132" stroke="{CORAL_SPARK}" stroke-width="3.2" stroke-linecap="round" opacity="0.62"/>'
    )
    # Tilted forward dash (~-26 deg) so Shotti genuinely zooms horizontally left
    del zoom_body
    return wrap_svg(
        speed + f'\n  <g transform="translate(-10, 8) rotate(-26 128 128) scale(0.95)">\n{inner}\n  </g>'
    )


def build_cozy() -> str:
    blanket_back = (
        '  <path d="M 128 24 C 174 24 206 60 212 126 '
        'C 217 174 226 210 202 224 C 178 236 154 228 128 228 '
        'C 102 228 78 236 54 224 C 30 210 39 174 44 126 '
        'C 50 60 82 24 128 24 Z" '
        f'fill="url(#blanketGrad)" stroke="{OUTLINE}" stroke-width="3.6" stroke-linejoin="round"/>'
    )
    hood_inner = (
        '  <ellipse cx="128" cy="108" rx="68" ry="62" fill="#FF6B9A" opacity="0.24"/>\n'
        f'  <ellipse cx="128" cy="105" rx="65" ry="59" fill="url(#bodyGrad)" stroke="{OUTLINE}" stroke-width="3.2"/>'
    )
    face = "\n".join(
        [
            cheeks(cy=124, lx=84, rx=172),
            eyes("open", cy=103, lx=100, rx_pos=156),
            mouth("cat_w", cx=128, cy=114),
        ]
    )
    blanket_drapes = (
        f'  <path d="M 64 134 C 78 168 84 196 86 226" fill="none" stroke="{OUTLINE}" stroke-width="3.0" stroke-linecap="round"/>\n'
        f'  <path d="M 192 134 C 178 168 172 196 170 226" fill="none" stroke="{OUTLINE}" stroke-width="3.0" stroke-linecap="round"/>\n'
        f'  <path d="M 62 128 C 78 156 102 164 128 164 C 154 164 178 156 194 128" fill="none" stroke="{OUTLINE}" stroke-width="3.2" stroke-linecap="round"/>'
    )
    mug = (
        f'  <path d="M 152 174 C 169 174 169 198 152 198" fill="none" stroke="{SLATE_BORDER}" stroke-width="4.5" stroke-linecap="round"/>\n'
        f'  <rect x="102" y="164" width="52" height="46" rx="11" fill="{SLATE_DARK}" stroke="{SLATE_BORDER}" stroke-width="3.0"/>\n'
        '  <path d="M 118 183 L 122 175 L 126 180 L 130 180 L 134 175 L 138 183 C 139 191 135 196 128 196 C 121 196 117 191 118 183 Z" fill="#FFF3F8"/>\n'
        f'  <circle cx="125" cy="187" r="1.5" fill="{INK}"/>\n'
        f'  <circle cx="131" cy="187" r="1.5" fill="{INK}"/>'
    )
    paws = (
        arm_nub("M 82 172 C 92 164 108 168 110 181 C 111 190 94 193 82 184")
        + "\n"
        + arm_nub("M 174 172 C 164 164 148 168 146 181 C 145 190 162 193 174 184")
    )
    return wrap_svg(blanket_back + "\n" + hood_inner + "\n" + face + "\n" + blanket_drapes + "\n" + mug + "\n" + paws)


def build_expression(
    *,
    eye_kind: str,
    mouth_kind: str,
    extra_before: str = "",
    extra_after: str = "",
    blush_opacity: float = 0.78,
    head_shift: str = "",
) -> str:
    head = "\n".join(
        [
            body_layer(HEAD_ONLY_PATH, show_chin=False, clip_id="headClip", is_head_only=True),
            inner_ears(dy=-6, head_wide=True),
            cheeks(cy=120, lx=70, rx=186, rx_size=14.0, opacity=blush_opacity),
            eyes(eye_kind, cy=97, lx=91, rx_pos=165, scale=1.14),
            mouth(mouth_kind, cx=128, cy=111, scale=1.12),
        ]
    )
    if head_shift:
        head = f'  <g transform="{head_shift}">\n{head}\n  </g>'
    parts = [p for p in (extra_before, head, extra_after) if p]
    return wrap_svg("\n".join(parts), viewbox="20 6 216 178", clip_path=HEAD_ONLY_PATH)


def build_act_import() -> str:
    folder = (
        f'  <path d="M 96 128 L 132 128 L 143 139 L 220 139 C 226 139 231 144 231 150 L 231 218 '
        f'C 231 224 226 229 220 229 L 96 229 C 90 229 85 224 85 218 L 85 139 C 85 133 90 128 96 128 Z" '
        f'fill="{SLATE_DARK}" stroke="{SLATE_BORDER}" stroke-width="3.2" stroke-linejoin="round"/>\n'
        '  <g transform="translate(174, 114) rotate(8)">\n'
        f'    <rect x="-20" y="0" width="44" height="36" rx="4" fill="#FFFFFF" stroke="{INK}" stroke-width="2.8"/>\n'
        '    <rect x="-15" y="5" width="34" height="23" fill="#FFEAF0"/>\n'
        '    <path d="M -15 28 L -4 14 L 5 22 L 11 16 L 19 28 Z" fill="#FF6B9A"/>\n'
        '    <circle cx="9" cy="11" r="3" fill="#FFB046"/>\n'
        '  </g>\n'
        f'  <path d="M 92 150 L 226 150 C 230 150 233 153 232 157 L 224 222 C 223 226 219 229 215 229 '
        f'L 94 229 C 88 229 84 224 85 218 L 85 156 C 85 152 88 150 92 150 Z" '
        f'fill="#7A6B70" stroke="{SLATE_BORDER}" stroke-width="3.2" stroke-linejoin="round"/>'
    )
    shotti = "\n".join(
        [
            body_layer(BODY_FLOATY_PATH, show_chin=True),
            inner_ears(),
            cheeks(),
            eyes("open"),
            mouth("open_smile"),
        ]
    )
    grip = arm_nub("M 74 148 C 90 146 102 158 96 170 C 90 179 74 174 72 164")
    body = f'  <g transform="translate(-24, -12) scale(0.88)">\n{shotti}\n  </g>\n{folder}\n{grip}'
    return wrap_svg(body, clip_path=BODY_FLOATY_PATH)


def build_act_opacity() -> str:
    shotti = "\n".join(
        [
            body_layer(BODY_FLOATY_PATH, show_chin=True),
            inner_ears(),
            cheeks(),
            eyes("wink"),
            mouth("open_smile"),
            arms("wave_right"),
        ]
    )
    slider = (
        f'  <rect x="208" y="42" width="14" height="172" rx="7" fill="#FFE5EE" stroke="{OUTLINE}" stroke-width="3.0"/>\n'
        f'  <rect x="208" y="84" width="14" height="130" rx="7" fill="{ROSE}"/>\n'
        f'  <circle cx="215" cy="84" r="14" fill="#FF4D79" stroke="#FFFFFF" stroke-width="2.6"/>\n'
        f'  <circle cx="215" cy="84" r="14" fill="none" stroke="{OUTLINE}" stroke-width="2.8"/>\n'
        f'  <circle cx="211" cy="79" r="3.5" fill="#FFFFFF" opacity="0.75"/>'
    )
    return wrap_svg(f'  <g transform="translate(-16, 4) scale(0.90)">\n{shotti}\n  </g>\n{slider}')


def build_act_align() -> str:
    skeleton = (
        '  <g stroke="#FF6B9A" stroke-width="2.6" fill="none" stroke-linecap="round" stroke-linejoin="round">\n'
        '    <ellipse cx="64" cy="56" rx="14" ry="17" fill="#FFFFFF" fill-opacity="0.16"/>\n'
        '    <line x1="64" y1="73" x2="64" y2="128"/>\n'
        '    <path d="M 38 92 L 64 82 L 90 92"/>\n'
        '    <path d="M 38 92 L 31 124 M 90 92 L 98 122"/>\n'
        '    <path d="M 48 128 L 80 128 L 64 148 Z"/>\n'
        '    <path d="M 52 136 L 47 180 L 44 214 M 76 136 L 81 180 L 84 214"/>\n'
        '    <circle cx="64" cy="82" r="2.8" fill="#FF6B9A"/>\n'
        '    <circle cx="38" cy="92" r="2.8" fill="#FF6B9A"/>\n'
        '    <circle cx="90" cy="92" r="2.8" fill="#FF6B9A"/>\n'
        '    <circle cx="52" cy="136" r="2.8" fill="#FF6B9A"/>\n'
        '    <circle cx="76" cy="136" r="2.8" fill="#FF6B9A"/>\n'
        '    <circle cx="47" cy="180" r="2.8" fill="#FF6B9A"/>\n'
        '    <circle cx="81" cy="180" r="2.8" fill="#FF6B9A"/>\n'
        '  </g>'
    )
    shotti = "\n".join(
        [
            body_layer(BODY_FLOATY_PATH, show_chin=True),
            inner_ears(),
            cheeks(),
            eyes("open"),
            mouth("cat_w"),
            arm_nub("M 74 150 C 55 152 44 154 44 162 C 44 169 62 169 78 164"),
            arm_nub("M 182 148 C 202 156 212 176 202 184 C 193 190 179 177 174 164"),
        ]
    )
    return wrap_svg(skeleton + f'\n  <g transform="translate(52, 14) scale(0.84)">\n{shotti}\n  </g>')


def build_act_capture() -> str:
    cam = (
        f'  <rect x="86" y="136" width="84" height="58" rx="13" fill="{SLATE_DARK}" stroke="{SLATE_BORDER}" stroke-width="3.2"/>\n'
        f'  <path d="M 107 136 L 114 125 L 142 125 L 149 136 Z" fill="{SLATE_DARK}" stroke="{SLATE_BORDER}" stroke-width="3.0" stroke-linejoin="round"/>\n'
        f'  <circle cx="128" cy="165" r="20" fill="#8B7980" stroke="{INK}" stroke-width="3.0"/>\n'
        f'  <circle cx="128" cy="165" r="12.5" fill="{INK}"/>\n'
        f'  <circle cx="123" cy="160" r="4.0" fill="#FFFFFF" opacity="0.88"/>\n'
        f'  <circle cx="133" cy="170" r="2.4" fill="{MINT}" opacity="0.95"/>\n'
        f'  <circle cx="156" cy="148" r="3.6" fill="{APRICOT}"/>'
    )
    hold_arms = (
        arm_nub("M 74 146 C 72 164 83 175 94 171 C 100 168 99 156 89 153")
        + "\n"
        + arm_nub("M 182 146 C 184 164 173 175 162 171 C 156 168 157 156 167 153")
    )
    shotti = "\n".join(
        [
            body_layer(BODY_UPRIGHT_PATH, show_chin=True),
            inner_ears(),
            cheeks(),
            eyes("open"),
            mouth("cat_w"),
            cam,
            hold_arms,
        ]
    )
    return wrap_svg(shotti, clip_path=BODY_UPRIGHT_PATH)


def build_act_saved() -> str:
    polaroid = (
        '  <g transform="translate(170, 152) rotate(12)">\n'
        f'    <rect x="-27" y="-33" width="54" height="66" rx="5" fill="#FFFFFF" stroke="{OUTLINE}" stroke-width="3.0"/>\n'
        '    <rect x="-20" y="-26" width="40" height="42" fill="#FFF0F5"/>\n'
        f'    <path d="M -9 -14 L -6 -20 L -2 -16 L 2 -16 L 6 -20 L 9 -14 C 13 -6 11 9 2 14 C -2 17 -7 12 -9 5 C -12 -3 -11 -10 -9 -14 Z" fill="{INK}"/>\n'
        '  </g>'
    )
    shotti = "\n".join(
        [
            body_layer(BODY_FLOATY_PATH, show_chin=True),
            inner_ears(),
            cheeks(),
            eyes("wink"),
            mouth("cat_w"),
            arm_nub("M 74 148 C 54 156 44 176 54 184 C 63 190 77 177 82 164"),
        ]
    )
    hold_paw = arm_nub("M 152 146 C 138 150 134 164 146 169 C 156 172 164 160 160 150")
    content = (
        f'  <g transform="translate(-20, 4) scale(0.90)">\n{shotti}\n  </g>\n'
        f"{polaroid}\n"
        f"{hold_paw}\n"
        f"{mini_heart(202, 94, 8.5, ROSE)}"
    )
    return wrap_svg(content)


def main() -> None:
    SVG_DIR.mkdir(parents=True, exist_ok=True)
    SILHOUETTE_DART.parent.mkdir(parents=True, exist_ok=True)

    states: dict[str, str] = {
        # 10 Poses
        "pose_floaty": build_standard_pose(eye_kind="open", mouth_kind="open_smile", arm_kind="wave_left"),
        "pose_peekaboo": build_peekaboo(),
        "pose_dreamer": build_dreamer(),
        "pose_happy_wave": build_standard_pose(eye_kind="happy", mouth_kind="open_smile", arm_kind="wave_left"),
        "pose_little_boo": build_standard_pose(body_path=BODY_UPRIGHT_PATH, eye_kind="open", mouth_kind="cat_w", arm_kind="paws_mouth"),
        "pose_curious": build_standard_pose(
            eye_kind="open",
            mouth_kind="o_small",
            arm_kind="wave_right",
            transform="translate(-6, 4) rotate(-10 128 128) scale(0.94)",
            extra_after=f'  <path d="M 206 44 C 206 32 224 31 224 43 C 224 51 215 53 215 62" fill="none" stroke="{OUTLINE}" stroke-width="5.2" stroke-linecap="round"/>\n  <circle cx="215" cy="73" r="3.4" fill="{OUTLINE}"/>',
        ),
        "pose_heartful": build_heartful(),
        "pose_shy_boo": build_standard_pose(body_path=BODY_UPRIGHT_PATH, eye_kind="side_shy", mouth_kind="cat_w", arm_kind="shy_together"),
        "pose_zoom": build_zoom(),
        "pose_cozy": build_cozy(),
        # 10 Expressions (head-only, viewBox 0 0 256 200)
        "exp_happy": build_expression(eye_kind="happy", mouth_kind="cat_w"),
        "exp_excited": build_expression(
            eye_kind="excited",
            mouth_kind="open_smile",
            head_shift="translate(-4, 4) scale(0.96)",
            extra_after=sparkle(212, 26, 10, CORAL_SPARK) + "\n" + sparkle(225, 56, 7, ROSE) + "\n" + sparkle(32, 32, 7.5, APRICOT),
        ),
        "exp_wink": build_expression(eye_kind="wink", mouth_kind="cat_w"),
        "exp_in_love": build_expression(
            eye_kind="in_love",
            mouth_kind="cat_w",
            head_shift="translate(-4, 2) scale(0.96)",
            extra_after=mini_heart(220, 48, 8.0, ROSE),
        ),
        "exp_focused": build_expression(
            eye_kind="focused",
            mouth_kind="o_small",
            head_shift="translate(-4, -2) scale(0.95)",
            extra_after=arm_nub("M 180 156 C 175 136 194 126 206 135 C 217 144 212 165 194 166 C 186 166 182 162 180 156 Z"),
        ),
        "exp_thinking": build_expression(
            eye_kind="thinking",
            mouth_kind="thinking",
            head_shift="translate(-6, -4) scale(0.93)",
            extra_after=(
                arm_nub("M 111 160 C 103 144 117 131 130 140 C 139 147 136 167 122 170 C 115 171 113 166 111 160 Z")
                + f'\n  <circle cx="204" cy="44" r="3.6" fill="{OUTLINE}"/>\n'
                + f'  <circle cx="216" cy="44" r="3.6" fill="{OUTLINE}"/>\n'
                + f'  <circle cx="228" cy="44" r="3.6" fill="{OUTLINE}"/>'
            ),
        ),
        "exp_surprised": build_expression(
            eye_kind="surprised",
            mouth_kind="o_surprised",
            head_shift="translate(-6, 2) scale(0.95)",
            extra_after=f'  <line x1="220" y1="22" x2="217" y2="48" stroke="{OUTLINE}" stroke-width="5.4" stroke-linecap="round"/>\n  <circle cx="216" cy="60" r="3.4" fill="{OUTLINE}"/>',
        ),
        "exp_sleepy": build_expression(
            eye_kind="closed",
            mouth_kind="o_small",
            head_shift="translate(-6, 4) scale(0.95)",
            extra_after=(
                f'  <path d="M 202 36 L 212 36 L 202 46 L 212 46" fill="none" stroke="{OUTLINE}" stroke-width="3.0" stroke-linecap="round" stroke-linejoin="round"/>\n'
                f'  <path d="M 216 18 L 230 18 L 216 32 L 230 32" fill="none" stroke="{OUTLINE}" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/>'
            ),
        ),
        "exp_proud": build_expression(
            eye_kind="proud",
            mouth_kind="open_smile",
            blush_opacity=0.92,
            head_shift="translate(-4, 2) scale(0.96)",
            extra_after=sparkle(216, 30, 9.5, APRICOT),
        ),
        "exp_cheeky": build_expression(eye_kind="excited", mouth_kind="cheeky_tongue"),
        # 6 In-App Actions
        "act_import": build_act_import(),
        "act_opacity": build_act_opacity(),
        "act_align": build_act_align(),
        "act_nailed_it": build_standard_pose(
            eye_kind="happy",
            mouth_kind="open_smile",
            arm_kind="wave_both",
            transform="translate(0, 6) scale(0.92)",
            extra_after=(
                sparkle(42, 42, 14, CORAL_SPARK)
                + "\n"
                + sparkle(214, 42, 14, APRICOT)
                + "\n"
                + sparkle(224, 94, 9.5, ROSE)
                + "\n"
                + sparkle(32, 92, 9.5, APRICOT)
            ),
        ),
        "act_capture": build_act_capture(),
        "act_saved": build_act_saved(),
    }

    assert len(states) == 26, f"Expected 26 states, got {len(states)}"
    for name, svg_text in states.items():
        (SVG_DIR / f"{name}.svg").write_text(svg_text, encoding="utf-8", newline="\n")

    dart_src = (
        "import 'dart:ui';\n\n"
        "// GENERATED BY tool/mascot/build_mascot.py — DO NOT EDIT BY HAND.\n"
        "// Matches the exact untransformed body path of pose_floaty.svg.\n\n"
        f"const Size kShottiViewBox = Size(256, 256);\n\n"
        f"const String kShottiSilhouettePath =\n"
        f"    '{BODY_FLOATY_PATH}';\n"
    )
    SILHOUETTE_DART.write_text(dart_src, encoding="utf-8", newline="\n")
    print(f"Generated {len(states)} SVGs in {SVG_DIR} and {SILHOUETTE_DART}.")


if __name__ == "__main__":
    main()
