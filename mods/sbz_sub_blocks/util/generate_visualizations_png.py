#!/usr/bin/env python3

import os
import cairosvg
from PIL import Image

OCTANT_MASKS = {
    "air": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
    "clump": [0x01, 0x02, 0x08, 0x04, 0x10, 0x20, 0x02, 0x01, 0x04, 0x08, 0x80, 0x40, 0x02, 0x20, 0x80, 0x08, 0x10, 0x01, 0x04, 0x40, 0x20, 0x10, 0x40, 0x80],
    "hateful_bow": [0x06, 0x09, 0x06, 0x09, 0x21, 0x12, 0x21, 0x12, 0x48, 0x84, 0x48, 0x84, 0x28, 0x82, 0x28, 0x82, 0x41, 0x14, 0x41, 0x14, 0x90, 0x60, 0x90, 0x60],
    "step": [0x03, 0x0A, 0x0C, 0x05, 0x30, 0x22, 0x03, 0x11, 0x0C, 0x88, 0xC0, 0x44, 0x22, 0xA0, 0x88, 0x0A, 0x11, 0x05, 0x44, 0x50, 0x30, 0x50, 0xC0, 0xA0],
    "chevron": [0x0E, 0x0D, 0x07, 0x0B, 0x23, 0x13, 0x31, 0x32, 0xC8, 0xC4, 0x4C, 0x8C, 0xA8, 0x8A, 0x2A, 0xA2, 0x45, 0x54, 0x51, 0x15, 0xD0, 0xE0, 0xB0, 0x70],
    "triagonal": [0x81, 0x42, 0x18, 0x24, 0x18, 0x24, 0x42, 0x81, 0x24, 0x18, 0x81, 0x42, 0x42, 0x24, 0x81, 0x18, 0x18, 0x81, 0x24, 0x42, 0x24, 0x18, 0x42, 0x81],
    "boot": [0x46, 0x19, 0x26, 0x89, 0x25, 0x52, 0xA1, 0x1A, 0x58, 0x85, 0x4A, 0xA4, 0xC2, 0x83, 0x38, 0xC2, 0xC1, 0x34, 0x43, 0x1C, 0x98, 0x62, 0x91, 0x64],
    "triple_diagonal": [0x49, 0x16, 0x29, 0x86, 0x16, 0x61, 0x92, 0x29, 0x94, 0x49, 0x86, 0x68, 0x86, 0x92, 0x92, 0x68, 0x94, 0x61, 0x16, 0x49, 0x68, 0x92, 0x61, 0x94],
    "sconce": [0xB4, 0xE1, 0xD2, 0x78, 0xC9, 0x9C, 0x6C, 0xC6, 0x63, 0x36, 0x39, 0x93, 0x59, 0x56, 0x65, 0x95, 0x6A, 0x9A, 0xA9, 0xA6, 0x87, 0x2D, 0x1E, 0x4B],
    "lefty": [0x2E, 0x8D, 0x47, 0x1B, 0xA3, 0x1B, 0x35, 0x72, 0xCA, 0xE4, 0x5C, 0x8D, 0xB8, 0xCA, 0x2E, 0xA3, 0x47, 0x5C, 0xD1, 0x35, 0xD1, 0xE4, 0xB8, 0x72],
    "righty": [0x4E, 0x1D, 0x27, 0x8B, 0x27, 0x53, 0xB1, 0x3A, 0xD8, 0xC5, 0x4E, 0xAC, 0xAC, 0x8B, 0x3A, 0xE2, 0xC5, 0x74, 0x53, 0x1D, 0xD8, 0xE2, 0xB1, 0x74],
    "hinge": [0x66, 0x99, 0x66, 0x99, 0xA5, 0x5A, 0xA5, 0x5A, 0x5A, 0xA5, 0x5A, 0xA5, 0x3C, 0xC3, 0x3C, 0xC3, 0xC3, 0x3C, 0xC3, 0x3C, 0x99, 0x66, 0x99, 0x66],
    "hedgehog": [0x4D, 0x17, 0x2B, 0x8E, 0x17, 0x71, 0xB2, 0x2B, 0xD4, 0x4D, 0x8E, 0xE8, 0x8E, 0x2B, 0xB2, 0xE8, 0xD4, 0x71, 0x17, 0x4D, 0xE8, 0xB2, 0x71, 0xD4],
    "slab": [0x0F, 0x0F, 0x0F, 0x0F, 0x33, 0x33, 0x33, 0x33, 0xCC, 0xCC, 0xCC, 0xCC, 0xAA, 0xAA, 0xAA, 0xAA, 0x55, 0x55, 0x55, 0x55, 0xF0, 0xF0, 0xF0, 0xF0],
    "cubby": [0x5E, 0x3D, 0xA7, 0xCB, 0x67, 0xD3, 0xB9, 0x3E, 0xD9, 0xC7, 0x6E, 0xBC, 0xAD, 0x9B, 0x7A, 0xE6, 0xE5, 0x76, 0x5B, 0x9D, 0xDA, 0xE3, 0xB5, 0x7C],
    "corner": [0x8F, 0x4F, 0x1F, 0x2F, 0x3B, 0x37, 0x73, 0xB3, 0xEC, 0xDC, 0xCD, 0xCE, 0xEA, 0xAE, 0xAB, 0xBA, 0x5D, 0xD5, 0x75, 0x57, 0xF4, 0xF8, 0xF2, 0xF1],
    "checkered": [0x96, 0x69, 0x96, 0x69, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x96, 0x69, 0x96, 0x69],
    "triple_notched": [0xB6, 0xE9, 0xD6, 0x79, 0xE9, 0x9E, 0x6D, 0xD6, 0x6B, 0xB6, 0x79, 0x97, 0x79, 0x6D, 0x6D, 0x97, 0x6B, 0x9E, 0xE9, 0xB6, 0x97, 0x6D, 0x9E, 0x6B],
    "stair": [0xCF, 0x5F, 0x3F, 0xAF, 0x3F, 0x77, 0xF3, 0xBB, 0xFC, 0xDD, 0xCF, 0xEE, 0xEE, 0xAF, 0xBB, 0xFA, 0xDD, 0xF5, 0x77, 0x5F, 0xFC, 0xFA, 0xF3, 0xF5],
    "triagonally_notched": [0x7E, 0xBD, 0xE7, 0xDB, 0xE7, 0xDB, 0xBD, 0x7E, 0xDB, 0xE7, 0x7E, 0xBD, 0xBD, 0xDB, 0x7E, 0xE7, 0xE7, 0x7E, 0xDB, 0xBD, 0xDB, 0xE7, 0xBD, 0x7E],
    "rabbit": [0x6F, 0x9F, 0x6F, 0x9F, 0xB7, 0x7B, 0xB7, 0x7B, 0xDE, 0xED, 0xDE, 0xED, 0xBE, 0xEB, 0xBE, 0xEB, 0xD7, 0x7D, 0xD7, 0x7D, 0xF9, 0xF6, 0xF9, 0xF6],
    "notched": [0xEF, 0xDF, 0x7F, 0xBF, 0xBF, 0x7F, 0xF7, 0xFB, 0xFE, 0xFD, 0xDF, 0xEF, 0xFE, 0xEF, 0xBF, 0xFB, 0xDF, 0xFD, 0xF7, 0x7F, 0xFD, 0xFE, 0xFB, 0xF7],
    "full": [0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF],
}

CLUMP_TO_XYZ = {
    0: (1, 0, 0),
    1: (0, 0, 0),
    2: (1, 0, 1),
    3: (0, 0, 1),
    4: (1, 1, 0),
    5: (0, 1, 0),
    6: (1, 1, 1),
    7: (0, 1, 1),
}

# --- Global colors -----------------------------------------------------
BACKGROUND_COLOR = "#FFFFFF"    # "none" keeps the PNG background transparent
LINE_COLOR = "#000000"       # frame/grid strokes
TITLE_TEXT_COLOR = "#000000"
LABEL_TEXT_COLOR = "#000000"

# --- Isometric block drawing --------------------------------------------
# Tweak these to adjust how filled octant cubes are rendered.

# Outline drawn around every block face
ISO_STROKE_COLOR = "#000000"
ISO_STROKE_WIDTH = 2
ISO_STROKE_OPACITY = 0.15    # faint

# Reference diamond frames (top/bottom guides)
ISO_FRAME_STROKE_COLOR = LINE_COLOR
ISO_FRAME_STROKE_WIDTH = 3
ISO_FRAME_OPACITY = 1

# Top layer (y=1) faces
ISO_TOP_FACE_FILL_UPPER = "#D07B4E"
ISO_TOP_FACE_OPACITY_UPPER = 1.0
ISO_SIDE_FILL_UPPER = "#BFBFBF"
ISO_SIDE_OPACITY_UPPER = 0        # no fill, outline only

# Bottom layer (y=0) faces
ISO_TOP_FACE_FILL_LOWER = "#D5D5D5"
ISO_TOP_FACE_OPACITY_LOWER = 0    # no fill, outline only
ISO_SIDE_FILL_LOWER = "#8F8F8F"
ISO_SIDE_OPACITY_LOWER = 0        # no fill, outline only

# Right-side face fill (shared by both layers; opacity follows the layer's side opacity)
ISO_RIGHT_FACE_FILL = "#707070"

# Floor highlight drawn under bottom-layer (y=0) blocks
ISO_FLOOR_FILL = "#4EA3D0"
ISO_FLOOR_OPACITY = 1.0

# Top and bottom frames to help visually anchor the full node
# block space that the shape resides in at a given rotation, as
# well as framing the highlighted top-most and bottom-most faces
TOP_FRAME_PY = 100 - 30 * 1
BOTTOM_FRAME_PY = (100 - 30 * 0) + 30

# Composite grid layout: 4 diagrams per row.
# Source diagram coordinate space is viewBox "20 30 200 140" (200 wide, 140 tall).
COLS = 4
CELL_W = 190
DIAGRAM_SCALE = CELL_W / 200.0
DIAGRAM_H = 140 * DIAGRAM_SCALE  # scaled diagram height, so labels never overlap it
LABEL_H = 50
CELL_H = DIAGRAM_H + LABEL_H
TITLE_H = 50


def generate_frame_polys(base_py, stroke_color=ISO_FRAME_STROKE_COLOR, opacity=ISO_FRAME_OPACITY):
    """Generates a single outer diamond outline spanning the full 2x2
    reference grid centered at base_py. Unfilled + solid so it reads as a
    guide, not a block, with no internal grid divisions crossing it."""
    top_pt = (120, base_py - 30)
    right_pt = (172, base_py)
    bottom_pt = (120, base_py + 30)
    left_pt = (68, base_py)

    pts = f"{top_pt[0]},{top_pt[1]} {right_pt[0]},{right_pt[1]} {bottom_pt[0]},{bottom_pt[1]} {left_pt[0]},{left_pt[1]}"
    return [
    f'    <polygon points="{pts}" fill="none" stroke="{stroke_color}" '
    f'stroke-width="{ISO_FRAME_STROKE_WIDTH}" opacity="{opacity}" stroke-opacity="1"/>'
]

def generate_diagram_group(mask):
    """Generates the isometric diagram (as inner SVG markup, no outer <svg>
    tag) for a single bitmask, ready to be embedded inside a composite cell."""
    svg_elements = []

    # BACKGROUND FRAME (bottom reference grid)
    svg_elements.append('    <!-- Background frame: bottom reference grid -->')
    svg_elements.extend(generate_frame_polys(BOTTOM_FRAME_PY))

    # PAINTER'S ALGORITHM
    # Render from back to front so internal/obscured faces are safely drawn over.
    for y in [0, 1]:
        for z in [1, 0]:
            for x in [0, 1]:
                clump_id = None
                for cid, coords in CLUMP_TO_XYZ.items():
                    if coords == (x, y, z):
                        clump_id = cid
                        break

                # Check if this clump is filled in the bitmask
                if mask & (1 << clump_id):
                    # Exact geometric vectors
                    px = 94 + (x * 26) + (z * 26)
                    py = 100 + (x * 15) - (z * 15) - (y * 30)

                    top_pts = f"{px},{py-15} {px+26},{py} {px},{py+15} {px-26},{py}"
                    left_pts = f"{px-26},{py} {px},{py+15} {px},{py+45} {px-26},{py+30}"
                    right_pts = f"{px},{py+15} {px+26},{py} {px+26},{py+30} {px},{py+45}"

                    # Bottom face points (visible only for y=0)
                    bottom_pts = f"{px-26},{py+30} {px},{py+45} {px+26},{py+30} {px},{py+15}"

                    svg_elements.append(f'    <!-- Clump {clump_id} -->')

                    # If it's the bottom layer, draw a floor highlight
                    if y == 0:
                        svg_elements.append(
                            f'<polygon points="{bottom_pts}" '
                            f'fill="{ISO_FLOOR_FILL}" fill-opacity="{ISO_FLOOR_OPACITY}"/>'
                        )

                    # Top and side logic
                    if y == 1:
                        top_fill = ISO_TOP_FACE_FILL_UPPER
                        top_opacity = ISO_TOP_FACE_OPACITY_UPPER
                        side_fill = ISO_SIDE_FILL_UPPER
                        side_opacity = ISO_SIDE_OPACITY_UPPER
                    else:
                        top_fill = ISO_TOP_FACE_FILL_LOWER
                        top_opacity = ISO_TOP_FACE_OPACITY_LOWER
                        side_fill = ISO_SIDE_FILL_LOWER
                        side_opacity = ISO_SIDE_OPACITY_LOWER

                    svg_elements.append(f'<polygon points="{top_pts}" fill="{top_fill}" fill-opacity="{top_opacity}"/>')
                    svg_elements.append(f'<polygon points="{left_pts}" fill="{side_fill}" fill-opacity="{side_opacity}"/>')
                    svg_elements.append(f'<polygon points="{right_pts}" fill="{ISO_RIGHT_FACE_FILL}" fill-opacity="{side_opacity}"/>')

    # FOREGROUND FRAME
    svg_elements.append('    <!-- Foreground frame: top reference grid -->')
    svg_elements.extend(generate_frame_polys(TOP_FRAME_PY))

    return "\n".join(svg_elements)


def generate_cell_svg(facedir, mask, x_offset, y_offset):
    """Wraps a single diagram plus its label into a positioned <g>, sized to
    fit one CELL_W x CELL_H slot in the composite grid."""
    hex_str = f"0x{mask:02X}"
    diagram = generate_diagram_group(mask)

    # The diagram's native coordinate space is viewBox "20 30 200 140";
    # scale/translate it to fit within the cell's diagram area.
    # Left-justified but roughly centered as a block under the diagram
    label_x = CELL_W / 2 - 65

    return f'''  <g transform="translate({x_offset},{y_offset})">
    <g stroke="{ISO_STROKE_COLOR}" stroke-width="{ISO_STROKE_WIDTH}" stroke-linejoin="round" stroke-opacity="{ISO_STROKE_OPACITY}"
       transform="translate({-20 * DIAGRAM_SCALE},{-30 * DIAGRAM_SCALE}) scale({DIAGRAM_SCALE})">
{diagram}
    </g>
    <text x="{label_x}" y="{DIAGRAM_H + 8}" text-anchor="start"
          font-family="monospace" font-size="16" fill="{LABEL_TEXT_COLOR}">Facedir: {facedir}</text>
    <text x="{label_x}" y="{DIAGRAM_H + 25}" text-anchor="start"
          font-family="monospace" font-size="16" fill="{LABEL_TEXT_COLOR}">Bitmask: {hex_str}</text>
  </g>'''


def generate_shape_svg(shape_name, masks):
    """Composes all facedir diagrams for one shape into a single SVG grid,
    laid out in rows of COLS columns."""
    rows = (len(masks) + COLS - 1) // COLS
    width = COLS * CELL_W
    height = TITLE_H + rows * CELL_H

    cells = []
    for facedir, mask in enumerate(masks):
        col = facedir % COLS
        row = facedir // COLS
        x_offset = col * CELL_W
        y_offset = TITLE_H + row * CELL_H
        cells.append(generate_cell_svg(facedir, mask, x_offset, y_offset))

    cells_svg = "\n".join(cells)

    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">
  <rect width="{width}" height="{height}" fill="{BACKGROUND_COLOR}"/>
  <text x="20" y="32" font-family="sans-serif" font-size="26" font-weight="bold" fill="{TITLE_TEXT_COLOR}">{shape_name}</text>
{cells_svg}
</svg>'''


# --- Thruple compositing ------------------------------------------------
# Groups the generated PNGs into strips of three (joined side by side with
# a thin gray separator), then stacks all those strips into one tall
# composite. Replaces what make_thruples.sh + cat_thruples.sh did via
# ImageMagick, using Pillow instead so no external CLI tools are needed.

THRUPLE_GROUP_SIZE = 3
SEPARATOR_COLOR = (0x80, 0x80, 0x80, 0xFF)
SEPARATOR_THICKNESS = 2


def make_thruples(png_dir, thruples_dir):
    """Groups PNGs in png_dir (sorted by filename) into sets of three and
    horizontally joins each set with a separator strip. A trailing
    incomplete group is skipped, matching the original bash behavior."""
    os.makedirs(thruples_dir, exist_ok=True)

    filenames = sorted(f for f in os.listdir(png_dir) if f.lower().endswith(".png"))
    usable = len(filenames) - (len(filenames) % THRUPLE_GROUP_SIZE)
    thruple_paths = []

    for count, i in enumerate(range(1, usable, THRUPLE_GROUP_SIZE), start=1):
        group = [
            Image.open(os.path.join(png_dir, name)).convert("RGBA")
            for name in filenames[i:i + THRUPLE_GROUP_SIZE]
        ]
        height = group[1].height
        total_width = sum(img.width for img in group) + SEPARATOR_THICKNESS * (len(group) - 1)
        canvas = Image.new("RGBA", (total_width, height), (0, 0, 0, 0))

        x = 0
        for j, img in enumerate(group):
            canvas.paste(img, (x, 0), img)
            x += img.width
            if j < len(group) - 1:
                sep = Image.new("RGBA", (SEPARATOR_THICKNESS, height), SEPARATOR_COLOR)
                canvas.paste(sep, (x, 0))
                x += SEPARATOR_THICKNESS

        thruple_path = os.path.join(thruples_dir, f"thruple_{count}.png")
        canvas.save(thruple_path)
        thruple_paths.append(thruple_path)

    leftover = len(filenames) % THRUPLE_GROUP_SIZE
    if leftover:
        print(f"Note: {leftover} leftover PNG(s) didn't fill a full thruple and were skipped.")

    return thruple_paths


def concatenate_thruples(thruple_paths, output_path):
    """Vertically stacks the thruple PNGs, in order, into one composite,
    with a thin separator between each."""
    if not thruple_paths:
        return

    images = [Image.open(p).convert("RGBA") for p in thruple_paths]
    width = images[0].width
    total_height = sum(img.height for img in images) + SEPARATOR_THICKNESS * (len(images) - 1)
    canvas = Image.new("RGBA", (width, total_height), (0, 0, 0, 0))

    y = 0
    for i, img in enumerate(images):
        canvas.paste(img, (0, y), img)
        y += img.height
        if i < len(images) - 1:
            sep = Image.new("RGBA", (width, SEPARATOR_THICKNESS), SEPARATOR_COLOR)
            canvas.paste(sep, (0, y))
            y += SEPARATOR_THICKNESS

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    canvas.save(output_path)


def main():
    output_dir = "output_pngs"
    os.makedirs(output_dir, exist_ok=True)

    for index, (shape_name, masks) in enumerate(OCTANT_MASKS.items()):
        svg = generate_shape_svg(shape_name, masks)
        png_path = os.path.join(output_dir, f"{index:02d}_{shape_name}.png")
        cairosvg.svg2png(bytestring=svg.encode("utf-8"), write_to=png_path, scale=2)
        print(f"Generated '{png_path}'")

    print(f"Done! {len(OCTANT_MASKS)} PNG files written to '{output_dir}'.")

    thruples_dir = os.path.join(output_dir, "thruples")
    thruple_paths = make_thruples(output_dir, thruples_dir)
    print(f"Grouped PNGs into {len(thruple_paths)} thruple(s) in '{thruples_dir}'.")

    concatenated_path = os.path.join(thruples_dir, "concatenated", "concatenated.png")
    concatenate_thruples(thruple_paths, concatenated_path)
    print(f"Wrote combined image to '{concatenated_path}'.")


if __name__ == "__main__":
    main()
