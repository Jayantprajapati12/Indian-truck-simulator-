"""Generate original, modular truck and trailer GLB assets with Blender 4.3.

Run from the repository root:
  blender --background --python tools/blender/generate_hd_vehicle_assets.py

Outputs:
  assets/models/generated/indian_haulage_truck.glb
  assets/models/generated/box_cargo_trailer.glb

These are original procedural assets, not OEM replicas. Review and test the
exported GLBs in Godot before replacing runtime vehicle scenes.
"""
from pathlib import Path
import bpy
import math
from mathutils import Matrix

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "models" / "generated"
OUT.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    # Keep shared material datablocks alive: PAINT/DARK/etc. are module-level
    # references and are reused when the trailer is built after the truck.


def material(name, color, metallic=0.0, roughness=0.45):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bs = nodes.get("Principled BSDF")
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = roughness

    # Pack a generated albedo image into each GLB material; avoid flat-only
    # materials while keeping generation deterministic and reproducible.
    # 1024px is a practical prototype step; production assets still need authored 2K/4K maps.
    # The primary truck paint receives a real 2K source PBR set. Other
    # procedural prototype materials remain 1K until their authored art pass.
    size = 2048 if name == "Paint | deep enamel" else 1024
    image = bpy.data.images.new(name + " | albedo", width=size, height=size, alpha=True)
    pixels = [0.0] * (size * size * 4)
    seed = sum(ord(ch) for ch in name) * 0.013
    for y in range(size):
        for x in range(size):
            wave = math.sin(x * 0.071 + seed) * math.cos(y * 0.053 - seed)
            fine = math.sin((x * 1.73 + y * 2.17) + seed * 3.0)
            grain = (wave * 0.018) + (fine * 0.009)
            idx = (y * size + x) * 4
            pixels[idx] = max(0.0, min(1.0, color[0] * (1.0 + grain)))
            pixels[idx + 1] = max(0.0, min(1.0, color[1] * (1.0 + grain)))
            pixels[idx + 2] = max(0.0, min(1.0, color[2] * (1.0 + grain)))
            pixels[idx + 3] = 1.0
    image.pixels.foreach_set(pixels)
    image.pack()
    tex = nodes.new("ShaderNodeTexImage")
    tex.name = name + " | packed albedo"
    tex.image = image
    mat.node_tree.links.new(tex.outputs["Color"], bs.inputs["Base Color"])

    # A packed tangent-space normal map adds small-scale surface response.
    normal_image = bpy.data.images.new(name + " | normal", width=size, height=size, alpha=True)
    normal_pixels = [0.0] * (size * size * 4)
    for y in range(size):
        for x in range(size):
            phase = x * 0.071 + seed
            phase_y = y * 0.053 - seed
            nx = -0.055 * math.cos(phase) * math.cos(phase_y)
            ny = 0.040 * math.sin(phase) * math.sin(phase_y)
            idx = (y * size + x) * 4
            normal_pixels[idx] = 0.5 + nx
            normal_pixels[idx + 1] = 0.5 + ny
            normal_pixels[idx + 2] = 0.997
            normal_pixels[idx + 3] = 1.0
    normal_image.pixels.foreach_set(normal_pixels)
    normal_image.pack()
    normal_tex = nodes.new("ShaderNodeTexImage")
    normal_tex.name = name + " | packed tangent normal"
    normal_tex.image = normal_image
    normal_tex.image.colorspace_settings.name = "Non-Color"
    normal_node = nodes.new("ShaderNodeNormalMap")
    mat.node_tree.links.new(normal_tex.outputs["Color"], normal_node.inputs["Color"])
    mat.node_tree.links.new(normal_node.outputs["Normal"], bs.inputs["Normal"])

    # Export an explicit non-color roughness map instead of relying only on a
    # scalar Principled value. Keep the variation subtle so it remains a
    # reproducible prototype map, not a claim of authored production materials.
    roughness_image = bpy.data.images.new(name + " | roughness", width=size, height=size, alpha=True)
    roughness_pixels = [0.0] * (size * size * 4)
    base_roughness = max(0.08, min(0.92, roughness))
    for y in range(size):
        for x in range(size):
            wave = math.sin(x * 0.037 + seed) * math.cos(y * 0.029 - seed)
            value = max(0.04, min(0.96, base_roughness + wave * 0.045))
            idx = (y * size + x) * 4
            roughness_pixels[idx] = value
            roughness_pixels[idx + 1] = value
            roughness_pixels[idx + 2] = value
            roughness_pixels[idx + 3] = 1.0
    roughness_image.pixels.foreach_set(roughness_pixels)
    roughness_image.pack()
    roughness_tex = nodes.new("ShaderNodeTexImage")
    roughness_tex.name = name + " | packed roughness"
    roughness_tex.image = roughness_image
    roughness_tex.image.colorspace_settings.name = "Non-Color"
    mat.node_tree.links.new(roughness_tex.outputs["Color"], bs.inputs["Roughness"])

    # Publish the 2K paint PBR maps as standalone PNG source assets as well
    # as packing them into the truck GLB. PNG dimensions are checked in CI.
    if name == "Paint | deep enamel":
        texture_out = ROOT / "assets" / "textures" / "truck"
        texture_out.mkdir(parents=True, exist_ok=True)
        for generated_image, filename in (
            (image, "paint_albedo.png"),
            (normal_image, "paint_normal.png"),
            (roughness_image, "paint_roughness.png"),
        ):
            generated_image.filepath_raw = str(texture_out / filename)
            generated_image.file_format = "PNG"
            generated_image.save()
    return mat


PAINT = material("Paint | deep enamel", (0.62, 0.055, 0.025), 0.72, 0.27)
DARK = material("Rubber | charcoal", (0.018, 0.022, 0.026), 0.0, 0.78)
METAL = material("Metal | brushed steel", (0.34, 0.38, 0.42), 0.82, 0.3)
GLASS = material("Glass | blue tint", (0.035, 0.11, 0.16), 0.25, 0.16)
LAMP = material("Lamp | warm lens", (0.95, 0.72, 0.32), 0.08, 0.22)
WHITE = material("Trailer | ivory", (0.78, 0.79, 0.76), 0.18, 0.38)


def finish_mesh(obj, mat, bevel=0.0):
    obj.data.materials.append(mat)
    if bevel > 0:
        mod = obj.modifiers.new("Machined edge radii", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(28)
        obj.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    return obj


def box(name, loc, scale, mat, bevel=0.04):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish_mesh(obj, mat, bevel)


def cylinder(name, loc, radius, depth, mat, rotation=(0, math.pi / 2, 0)):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=48, radius=radius, depth=depth,
        end_fill_type="NGON", location=loc, rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    return finish_mesh(obj, mat, 0.012)


def wheel_assembly(prefix, x, z, y=0.58):
    cylinder(prefix + "_tyre", (x, y, z), 0.49, 0.30, DARK)
    cylinder(prefix + "_rim", (x, y, z), 0.285, 0.315, METAL)
    cylinder(prefix + "_hub", (x, y, z), 0.105, 0.33, DARK)
    # Wheel axles run laterally along X; lug heads sit on the outward rim face.
    side = -1 if x < 0 else 1
    for i in range(10):
        a = math.tau * i / 10
        cylinder(prefix + "_lug_%02d" % i,
                 (x + side * 0.17, y + math.cos(a) * 0.19,
                  z + math.sin(a) * 0.19),
                 0.025, 0.035, METAL)


def export_asset(filename, prefix):
    bpy.ops.object.select_all(action="DESELECT")
    selected = [o for o in bpy.context.scene.objects if o.name.startswith(prefix)]
    for obj in selected:
        obj.select_set(True)
        if obj.type == "MESH":
            bpy.context.view_layer.objects.active = obj
            if not obj.data.uv_layers:
                bpy.ops.object.mode_set(mode="EDIT")
                bpy.ops.mesh.select_all(action="SELECT")
                bpy.ops.uv.smart_project(island_margin=0.015)
                bpy.ops.object.mode_set(mode="OBJECT")
    if not selected:
        raise RuntimeError("No objects found for export prefix " + prefix)
    # The generator authors dimensions as X=lateral, Y=up, Z=length.
    # Blender is Z-up; rotate the complete asset into Blender's Z-up frame
    # before glTF's Y-up conversion so Godot receives X=lateral, Y=up,
    # Z=length instead of a truck lying on its side.
    to_blender_z_up = Matrix.Rotation(math.pi * 0.5, 4, "X")
    for obj in selected:
        obj.matrix_world = to_blender_z_up @ obj.matrix_world
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / filename), export_format="GLB",
        use_selection=True, export_apply=True,
        export_texcoords=True, export_normals=True,
        export_materials="EXPORT", export_cameras=False,
        export_lights=False)
    print("EXPORTED", OUT / filename, "objects=", len(selected))



def build_truck_variants(base_prefix):
    """Create four clearly-labelled platform blockouts for early fleet integration.

    These variants reuse the current procedural platform and paint maps. They
    are fleet-layout prototypes, not authored production truck models.
    """
    variants = [
        ("indian_rigid_4x2.glb", "HDTruckA_", (1.00, 1.00, 0.92), (0.0, 0.0, 0.0)),
        ("indian_tipper_6x4.glb", "HDTruckB_", (1.04, 0.96, 1.04), (0.0, 0.0, 0.18)),
        ("indian_longhaul_6x4.glb", "HDTruckC_", (1.08, 1.03, 1.12), (0.0, 0.04, -0.12)),
        ("indian_heavy_8x4.glb", "HDTruckD_", (1.12, 1.06, 1.18), (0.0, 0.06, 0.24)),
    ]
    source = [obj for obj in bpy.context.scene.objects if obj.name.startswith(base_prefix)]
    if not source:
        raise RuntimeError("Base truck geometry missing for variant generation")
    for filename, prefix, scale, offset in variants:
        bpy.ops.object.select_all(action="DESELECT")
        for obj in source:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = source[0]
        bpy.ops.object.duplicate(linked=False)
        duplicates = list(bpy.context.selected_objects)
        for obj in duplicates:
            original_name = obj.name.split(".", 1)[0]
            suffix = original_name[len(base_prefix):]
            obj.name = prefix + suffix
            obj.location.x += offset[0]
            obj.location.y += offset[1]
            obj.location.z += offset[2]
            if obj.type == "MESH":
                # Distinguish cab proportions while retaining wheel/axle geometry.
                if any(part in suffix for part in ("cab_", "windscreen", "side_window", "door_panel", "roof_visor", "sunshield")):
                    obj.scale.x *= scale[0]
                    obj.scale.y *= scale[1]
                    obj.scale.z *= scale[2]
        export_asset(filename, prefix)


def build_truck():
    p = "HDTruck_"
    # Coordinates: X lateral, Y height, Z longitudinal; front is negative Z.
    box(p+"chassis", (0, 0.83, 0.05), (2.05, 0.42, 5.35), DARK, 0.08)
    box(p+"front_bumper", (0, 0.88, -2.77), (2.35, 0.25, 0.24), METAL, 0.07)
    box(p+"cab_lower", (0, 1.30, -1.78), (2.12, 1.05, 2.0), PAINT, 0.13)
    box(p+"cab_roof", (0, 2.42, -1.75), (2.08, 0.18, 1.95), PAINT, 0.07)
    box(p+"windscreen", (0, 1.95, -2.795), (1.66, 0.67, 0.035), GLASS, 0.035)
    for side in (-1, 1):
        box(p+f"side_window_{side}", (side*1.075, 1.98, -1.76),
            (0.035, 0.62, 0.72), GLASS, 0.025)
        box(p+f"door_panel_{side}", (side*1.075, 1.40, -1.55),
            (0.045, 0.68, 1.05), PAINT, 0.035)
        box(p+f"step_{side}", (side*1.12, 0.78, -0.85),
            (0.22, 0.12, 0.72), METAL, 0.025)
        box(p+f"mirror_arm_{side}", (side*1.25, 2.05, -2.12),
            (0.28, 0.045, 0.045), METAL, 0.015)
        box(p+f"mirror_{side}", (side*1.39, 2.06, -2.12),
            (0.08, 0.32, 0.22), DARK, 0.025)
        box(p+f"headlamp_{side}", (side*0.78, 1.08, -2.81),
            (0.42, 0.24, 0.055), LAMP, 0.025)
        box(p+f"mudguard_{side}", (side*1.03, 0.85, 1.25),
            (0.13, 0.45, 1.12), DARK, 0.04)
    box(p+"grille", (0, 1.32, -2.82), (0.86, 0.48, 0.055), DARK, 0.025)
    for i in range(5):
        box(p+f"grille_bar_{i}", (0, 1.13+i*0.095, -2.86),
            (0.78, 0.025, 0.025), METAL, 0.008)
    box(p+"roof_visor", (0, 2.51, -2.63), (1.9, 0.13, 0.24), DARK, 0.035)
    # Six wheels, including tandem rear axles.
    for x in (-1.06, 1.06):
        wheel_assembly(p+f"front_wheel_{x}", x, -1.72)
        wheel_assembly(p+f"rear_wheel_a_{x}", x, 1.18)
        wheel_assembly(p+f"rear_wheel_b_{x}", x, 2.02)
    # Add recognizable Indian heavy-haul details: twin exhaust stacks,
    # side fuel tank steps, rear lamps, and a layered front fascia.
    for side in (-1, 1):
        box(p+f"exhaust_guard_{side}", (side*0.92, 1.82, 0.55),
            (0.16, 1.38, 0.18), DARK, 0.035)
        cylinder(p+f"exhaust_stack_{side}", (side*0.92, 2.30, 0.55),
                 0.075, 1.48, METAL, rotation=(math.pi/2, 0, 0))
        box(p+f"rear_lamp_{side}", (side*0.92, 0.95, 2.76),
            (0.18, 0.32, 0.07), LAMP, 0.025)
        box(p+f"fuel_tank_step_{side}", (side*0.58, 0.52, 0.15),
            (0.34, 0.10, 0.70), DARK, 0.025)
    box(p+"front_lower_grille", (0, 0.98, -2.84), (1.20, 0.10, 0.06), METAL, 0.018)
    box(p+"sunshield_center", (0, 2.58, -2.72), (1.15, 0.08, 0.16), PAINT, 0.025)
    box(p+"fuel_tank", (0.0, 0.75, 0.15), (0.72, 0.42, 0.86), METAL, 0.08)
    box(p+"rear_coupling", (0, 0.94, 2.82), (0.62, 0.18, 0.48), METAL, 0.04)
    build_truck_variants(p)
    export_asset("indian_haulage_truck.glb", p)


def build_trailer():
    p = "HDTrailer_"
    box(p+"main_deck", (0, 1.10, 0.0), (2.52, 0.22, 8.0), DARK, 0.04)
    box(p+"cargo_body", (0, 2.45, 0.05), (2.48, 2.48, 7.82), WHITE, 0.09)
    for side in (-1, 1):
        box(p+f"side_rail_{side}", (side*1.27, 1.22, 0),
            (0.10, 0.24, 8.0), METAL, 0.025)
        for z in (-3.65, -2.4, -1.2, 0, 1.2, 2.4, 3.65):
            box(p+f"side_rib_{side}_{z}", (side*1.255, 2.42, z),
                (0.045, 2.18, 0.075), METAL, 0.012)
    for x in (-0.85, 0.85):
        for z in (-2.45, -1.72, 1.72, 2.45):
            box(p+f"underframe_{x}_{z}", (x, 0.92, z),
                (0.12, 0.28, 0.16), METAL, 0.025)
    for x in (-1.28, 1.28):
        for z in (1.72, 2.55):
            wheel_assembly(p+f"wheel_{x}_{z}", x, z, 0.53)
    box(p+"front_bulkhead", (0, 2.45, -3.92), (2.46, 2.48, 0.10), WHITE, 0.04)
    box(p+"rear_door_left", (-0.62, 2.45, 4.00), (1.20, 2.38, 0.08), WHITE, 0.035)
    box(p+"rear_door_right", (0.62, 2.45, 4.00), (1.20, 2.38, 0.08), WHITE, 0.035)
    for x in (-0.60, 0.60):
        box(p+f"door_bar_{x}", (x, 2.45, 4.06), (0.045, 2.15, 0.04), METAL, 0.01)
    box(p+"landing_leg_left", (-0.72, 0.68, -2.75), (0.13, 0.82, 0.13), METAL, 0.025)
    box(p+"landing_leg_right", (0.72, 0.68, -2.75), (0.13, 0.82, 0.13), METAL, 0.025)
    export_asset("box_cargo_trailer.glb", p)


def build_cargo_visuals():
    # One named, modular cargo prop for each game cargo family. These are
    # geometry-blockout assets pending authored UV/PBR texture production.
    p = "HDCargo_"
    cargo = [
        ("steel_coils", "Steel coils", "cylinder", METAL),
        ("cement_bags", "Cement bags", "bags", WHITE),
        ("timber", "Timber load", "timber", PAINT),
        ("grain", "Grain sacks", "sacks", LAMP),
        ("container", "Shipping container", "container", PAINT),
        ("vehicles", "Vehicle crates", "crates", METAL),
        ("machinery", "Industrial machinery", "machine", METAL),
        ("pipes", "Pipe bundles", "pipes", DARK),
        ("bricks", "Brick pallets", "bricks", PAINT),
        ("fertilizer", "Fertilizer bags", "bags", WHITE),
        ("electronics", "Electronics crates", "crates", GLASS),
        ("refrigerated", "Refrigerated goods", "container", WHITE),
    ]
    for key, label, kind, mat in cargo:
        clear_scene()
        prefix = p + key + "_"
        box(prefix + "base", (0, 0.16, 0), (1.9, 0.25, 2.5), DARK, 0.035)
        if kind == "cylinder":
            for x in (-0.52, 0.0, 0.52):
                cylinder(prefix + "coil_" + str(x), (x, 0.72, 0), 0.48, 0.58, mat,
                         rotation=(0, math.pi / 2, 0))
        elif kind in ("bags", "sacks"):
            for row in range(2):
                for col in range(3):
                    box(prefix + "bag_%d_%d" % (row, col),
                        ((col-1)*0.58, 0.48+row*0.48, (row%2)*0.18-0.09),
                        (0.52, 0.42, 0.72), mat, 0.12)
        elif kind == "timber":
            for row in range(4):
                box(prefix + "beam_%d" % row, (0, 0.38+row*0.22, 0),
                    (1.78, 0.18, 2.25), PAINT, 0.025)
        elif kind == "container":
            box(prefix + "container_body", (0, 1.15, 0), (2.0, 1.9, 2.45), mat, 0.06)
            for z in (-1.05, -0.75, -0.45, -0.15, 0.15, 0.45, 0.75, 1.05):
                box(prefix + "rib_" + str(z), (1.015, 1.15, z),
                    (0.04, 1.78, 0.055), METAL, 0.008)
        elif kind == "crates":
            for x in (-0.48, 0.48):
                for z in (-0.55, 0.55):
                    box(prefix + "crate_%s_%s" % (x, z), (x, 0.72, z),
                        (0.82, 0.9, 0.92), mat, 0.045)
        elif kind == "machine":
            box(prefix + "machine_core", (0, 0.85, 0), (1.35, 1.25, 1.75), METAL, 0.12)
            for x in (-0.62, 0.62):
                cylinder(prefix + "machine_wheel_" + str(x), (x, 0.55, 0),
                         0.3, 0.18, DARK)
        elif kind == "pipes":
            for y in (0.42, 0.72, 1.02):
                for x in (-0.55, 0.0, 0.55):
                    cylinder(prefix + "pipe_%s_%s" % (x, y), (x, y, 0),
                             0.19, 2.2, METAL, rotation=(0, 0, 0))
        elif kind == "bricks":
            for row in range(4):
                for col in range(4):
                    box(prefix + "brick_%d_%d" % (row, col),
                        ((col-1.5)*0.43, 0.35+row*0.2, (row%2)*0.2),
                        (0.4, 0.18, 0.5), PAINT, 0.015)
        # Keep an explicit readable label in the exported scene hierarchy.
        bpy.context.scene["cargo_type"] = key
        export_asset(key + ".glb", p)


def main():
    clear_scene()
    build_truck()
    clear_scene()
    build_trailer()
    build_cargo_visuals()


if __name__ == "__main__":
    main()
