#!/usr/bin/env python3
"""
Generate the expanded town square and branching forest map in `scenes/world/world.tscn`
with the Player, Cook NPC, Doctor NPC, Tied Goat, mushroom spawn spots inside
the forest loop, and outer tree + collider boundaries.
Map size: 80x100 tiles (1280x1600 px).
"""

import os
import struct

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_TSCN = os.path.join(ROOT, "scenes", "world", "world.tscn")

MAP_W = 80
MAP_H = 100

# Atlas source IDs in data/world_tileset.tres
SRC_FOREST = 0
SRC_PROPS32 = 1
SRC_TREES = 2
SRC_TOWN = 3


def pack_tile_map_data(cells):
    buf = bytearray()
    buf.extend(struct.pack("<H", 0))
    for x, y, src, ax, ay, alt in cells:
        buf.extend(struct.pack("<hhHHHH", x, y, src, ax, ay, alt))
    return "PackedByteArray(" + ", ".join(str(b) for b in buf) + ")"


def autotile_dirt_mask(dirt_set):
    """
    Return {(x, y): (ax, ay)} using GentleForest_v01's 4x4 dirt block + inner corners.
    """
    result = {}
    for x, y in dirt_set:
        n = (x, y - 1) in dirt_set
        s = (x, y + 1) in dirt_set
        w = (x - 1, y) in dirt_set
        e = (x + 1, y) in dirt_set
        nw = (x - 1, y - 1) in dirt_set
        ne = (x + 1, y - 1) in dirt_set
        sw = (x - 1, y + 1) in dirt_set
        se = (x + 1, y + 1) in dirt_set

        if n and s and w and e:
            if not nw:
                ax, ay = 5, 1
            elif not ne:
                ax, ay = 4, 1
            elif not sw:
                ax, ay = 5, 0
            elif not se:
                ax, ay = 4, 0
            else:
                ax, ay = 1 + (x % 2), 1 + (y % 2)
        elif not n and not w and s and e:
            ax, ay = 0, 0
        elif not n and not e and s and w:
            ax, ay = 3, 0
        elif not s and not w and n and e:
            ax, ay = 0, 3
        elif not s and not e and n and w:
            ax, ay = 3, 3
        elif not n:
            ax, ay = 1 + (x % 2), 0
        elif not s:
            ax, ay = 1 + (x % 2), 3
        elif not w:
            ax, ay = 0, 1 + (y % 2)
        elif not e:
            ax, ay = 3, 1 + (y % 2)
        else:
            ax, ay = 1, 1
        result[(x, y)] = (ax, ay)
    return result


def build_world():
    ground = {}
    detail = {}
    props = {}

    # Deterministic, hand-routed world: a town square above a branching forest.
    import random
    rng = random.Random(784)
    for y in range(MAP_H):
        for x in range(MAP_W):
            ground[x, y] = (SRC_FOREST, 1 + rng.randrange(2), 5 + rng.randrange(2), 0)

    # Wide civic square, with guildhalls and homes around its perimeter.
    for y in range(4, 24):
        for x in range(24, 56):
            ground[x, y] = (SRC_TOWN, 3 + ((x + y) % 2), 0, 0)
    for gx, gy in [(26,20), (51,20), (38,10), (42,10)]:
        for dx in range(2):
            for dy in range(2):
                ground[gx+dx,gy+dy] = (SRC_FOREST,1,5,0)
                detail[gx+dx,gy+dy] = (SRC_FOREST,8+(dx+dy)%3,6,0)
    for x in range(23, 57):
        props[x, 2] = (SRC_TOWN, 6, 0, 0)
        if not 38 <= x <= 42:
            props[x, 25] = (SRC_TOWN, 6, 0, 0)
    for y in range(3, 26):
        for x in (23, 56):
            props[x, y] = (SRC_TOWN, 10, 0, 0)
    for x, y, atlas in [(29, 6, 0), (50, 6, 4), (29, 15, 0), (50, 15, 4),
                         (36, 6, 0), (43, 6, 4)]:
        props[x, y] = (SRC_TOWN, atlas, 3, 0)
    for x, y, ax, ay in [(40, 14, 5, 8), (35, 19, 0, 10), (26, 9, 10, 8),
                          (53, 9, 7, 9), (26, 8, 8, 8), (53, 8, 9, 8),
                          (34, 12, 11, 8), (46, 12, 11, 8), (34, 22, 11, 8),
                          (46, 22, 11, 8), (37, 28, 7, 8), (45, 28, 4, 8)]:
        props[x, y] = (SRC_TOWN, ax, ay, 0)
    for x in range(46, 50):
        props[x, 28] = (SRC_TOWN, 1, 8, 0)

    # Main trail meanders to the ferry. Side trails join secluded groves.
    dirt_cells = set()
    routes = [([(40, 24), (40, 35), (34, 42), (34, 50), (44, 59), (44, 69),
                (38, 77), (38, 89)], 2),
              ([(34, 42), (24, 42), (19, 49), (19, 58), (28, 64), (44, 64)], 1),
              ([(19, 49), (12, 49), (12, 43)], 1),
              ([(34, 50), (48, 47), (57, 41), (71, 43)], 1),
              ([(44, 59), (55, 59), (61, 66), (57, 73), (44, 73)], 1),
              ([(61, 66), (67, 60), (67, 54)], 1),
              ([(28, 64), (20, 73), (15, 76)], 1)]
    for points, radius in routes:
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            steps = max(abs(x1-x0), abs(y1-y0))
            for i in range(steps + 1):
                x, y = round(x0+(x1-x0)*i/steps), round(y0+(y1-y0)*i/steps)
                for dy in range(-radius, radius+1):
                    for dx in range(-radius, radius+1):
                        dirt_cells.add((x+dx, y+dy))
    groves = [(19, 55, 5), (57, 43, 4), (55, 69, 5), (24, 74, 4)]
    clear = set(dirt_cells)
    for gx, gy, radius in groves:
        for y in range(gy-radius, gy+radius+1):
            for x in range(gx-radius, gx+radius+1):
                if (x-gx)**2+(y-gy)**2 <= radius**2:
                    clear.add((x,y))
    for (x,y),(ax,ay) in autotile_dirt_mask(dirt_cells).items():
        ground[x,y] = (SRC_FOREST,ax,ay,0)
    for gx,gy,radius in groves:
        for i in range(12):
            x,y = gx+rng.randint(-radius+1,radius-1),gy+rng.randint(-radius+1,radius-1)
            if (x,y) not in dirt_cells:
                detail[x,y] = (SRC_FOREST,8+rng.randrange(3),6,0)
        sx, sy = (gx-2, gy+3) if gx == 57 else (gx-2, gy)
        props[sx,sy] = (SRC_PROPS32,0,0,0)
        props[gx+2,gy+2] = (SRC_PROPS32,6,0,0)

    # Solid river spans the world; a narrow landing stops at its north bank.
    for y in range(90,100):
        for x in range(80):
            ground[x,y] = (SRC_FOREST,1+x%2,8 if y==90 else 9+y%2,0)
    # Western cliff face: continuous visual boundary, collision added by world script.
    for y in range(30,90):
        for x in range(3,8):
            ground[x,y] = (SRC_FOREST, 3, 13, 0) if x == 7 else (SRC_FOREST, 1, 5, 0)

    # Dense stands with guaranteed clear corridors and glades.
    for y in range(0,90,3):
        for x in range(8,80,3):
            tx,ty = x+rng.randrange(2),y+rng.randrange(2)
            if 20 <= tx <= 59 and ty < 30:
                continue
            if any((tx+dx,ty+dy) in clear for dx in range(-1,2) for dy in range(0,5)):
                continue
            props[tx,ty] = (SRC_TREES,5*rng.randrange(2),0,0)
    for x,y in [(27,38),(47,53),(29,69),(49,80),(63,76),(14,63)]:
        props[x,y] = (SRC_TOWN,12,11,0)

    # Art pass: use original Pixel Crawler sheets for every terrain/prop cell.
    # Keep the established paths and actor coordinates independent of atlas layout.
    new_ground = {}
    new_detail = {}
    new_props = {}
    for (x,y),(source,ax,ay,alt) in ground.items():
        if y >= 90:
            new_ground[x,y] = (5, 2 if y == 90 else 1+x%3, 4 if y == 90 else 12+y%2, 0)
        elif source == SRC_TOWN:
            new_ground[x,y] = (0,6+x%3,10+y%2,0)
        elif (x,y) in dirt_cells:
            new_ground[x,y] = (0,11+(x*7+y*3)%3,11,0)
            n, south, w, e = [(x+dx,y+dy) not in dirt_cells for dx,dy in [(0,-1),(0,1),(-1,0),(1,0)]]
            edge = None
            if n and w: edge=(1,1)
            elif n and e: edge=(3,1)
            elif south and w: edge=(1,3)
            elif south and e: edge=(3,3)
            elif n: edge=(2,0)
            elif south: edge=(2,4)
            elif w: edge=(0,2)
            elif e: edge=(4,2)
            if edge: new_detail[x,y]=(0,*edge,0)
        elif x <= 7 and y >= 30:
            new_ground[x,y] = (4,2+x%3,5+y%2,0) if x >= 5 else (0,11+x%3,11,0)
        else:
            new_ground[x,y] = (0,1+(x*7+y*3)%3,11,0)
    for x,y in detail:
        new_detail[x,y] = (1,3+(x+y)%3,23,0)
    for (x,y),(source,ax,ay,alt) in props.items():
        if source == SRC_TREES:
            new_props[x,y] = (2,5 if (x*7+y)%5 == 0 else 0,0,0)
        elif source == SRC_PROPS32:
            new_props[x,y] = (6,8,1,0) if ax == 0 else (1,4,10,0)
        elif source == SRC_TOWN:
            if ay == 3:
                continue  # Modular building sprites are placed by the world scene.
            if ay == 0:
                new_props[x,y] = (4,7+(x%3),16,0)
            elif (ax,ay) == (12,11):
                new_props[x,y] = (6,6,1,0)
            elif (ax,ay) == (5,8):
                new_props[x,y] = (7,0,1,0)  # Central market table.
            elif (ax,ay) == (0,10):
                new_props[x,y] = (7,0,1,0)
            elif ax == 11:
                new_props[x,y] = (7,9,26,0)
            elif ax in (4,7) and ay == 8:
                new_props[x,y] = (3,0,8,0)
            elif ax == 1:
                new_props[x,y] = (3,1,11,0)
            else:
                new_props[x,y] = (7,46+(x%3),5,0)
    ground,detail,props = new_ground,new_detail,new_props

    def to_list(d):
        return [(x, y, *d[(x, y)]) for (x, y) in sorted(d.keys())]

    ground_data = pack_tile_map_data(to_list(ground))
    detail_data = pack_tile_map_data(to_list(detail))
    props_data = pack_tile_map_data(to_list(props))

    # Persistent patches hold optional fruit, not a fixed species. Four groves
    # plus six trail-side patches; capacity and fruiting profile are independent.
    mushroom_spawns = []
    profiles = ["woodland", "glade", "secluded", "woodland", "glade", "occasional"]
    for gi,(gx,gy,_) in enumerate(groves):
        for i,(dx,dy) in enumerate([(-2,-2),(1,-2),(3,0),(-3,2),(0,3),(2,1)]):
            mushroom_spawns.append((f"SpawnPoint{gi*6+i+1}", (gx+dx)*16+8, (gy+dy)*16+8, profiles[i], 1 if i in (1,5) else 3))
    for i,(x,y) in enumerate([(38,34),(25,42),(35,50),(46,59),(41,76),(37,85)]):
        mushroom_spawns.append((f"TrailSpawn{i+1}",x*16+8,y*16+8,"occasional" if i%2 else "secluded",1 if i%2 else 3))
    mush_nodes = "\n".join(
        f'[node name="{name}" type="Marker2D" parent="YSortGroup/Entities/Mushrooms"]\n'
        f'position = Vector2({mx}, {my})\ny_sort_enabled = true\n'
        f'script = ExtResource("4_mush")\nprofile_id = "{profile}"\ncapacity = {capacity}\n'
        for name, mx, my, profile, capacity in mushroom_spawns
    )

    building_nodes = "\n".join(
        f'[node name="Building{i+1}" type="StaticBody2D" parent="YSortGroup/Entities"]\n'
        f'position = Vector2({x*16+8}, {y*16+34})\n'
        f'script = ExtResource("10_building")\n'
        f'teal_roof = {str(teal).lower()}\n'
        for i,(x,y,teal) in enumerate([(29,6,False),(50,6,True),(29,15,False),(50,15,True),(36,6,False),(43,6,True)])
    )

    tscn = f"""[gd_scene load_steps=17 format=3 uid="uid://hxnr5s3xwti"]

[ext_resource type="TileSet" uid="uid://1bsymdtg11ag" path="res://data/world_tileset.tres" id="1_tileset"]
[ext_resource type="PackedScene" path="res://scenes/actors/player.tscn" id="2_player"]
[ext_resource type="PackedScene" path="res://scenes/actors/goat.tscn" id="3_goat"]
[ext_resource type="Script" path="res://scripts/mushroom_spawn_point.gd" id="4_mush"]
[ext_resource type="Script" path="res://scripts/mushroom_spawner.gd" id="11_spawner"]
[ext_resource type="Texture2D" path="res://assets/sprites/characters/villagers/Old_man_idle.png" id="5_cook"]
[ext_resource type="Texture2D" path="res://assets/sprites/characters/villagers/Woman_idle.png" id="6_doc"]
[ext_resource type="PackedScene" path="res://scenes/ui/hud.tscn" id="7_hud"]
[ext_resource type="Script" path="res://scripts/town_npc.gd" id="8_npc"]

[ext_resource type="Script" path="res://scripts/world_expansion.gd" id="9_world"]
[ext_resource type="Script" path="res://scripts/modular_building.gd" id="10_building"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_top"]
size = Vector2(1280, 24)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_bottom"]
size = Vector2(1280, 32)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_left"]
size = Vector2(24, 1600)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_right"]
size = Vector2(24, 1600)

[sub_resource type="CircleShape2D" id="CircleShape2D_npc"]
radius = 4.0

[node name="World" type="Node2D"]
script = ExtResource("9_world")

[node name="GroundLayer" type="TileMapLayer" parent="."]
tile_map_data = {ground_data}
tile_set = ExtResource("1_tileset")

[node name="GroundDetail" type="TileMapLayer" parent="."]
tile_map_data = {detail_data}
tile_set = ExtResource("1_tileset")

[node name="YSortGroup" type="Node2D" parent="."]
y_sort_enabled = true

[node name="PropsLayer" type="TileMapLayer" parent="YSortGroup"]
y_sort_enabled = true
tile_map_data = {props_data}
tile_set = ExtResource("1_tileset")

[node name="Entities" type="Node2D" parent="YSortGroup"]
y_sort_enabled = true

{building_nodes}

[node name="Player" parent="YSortGroup/Entities" instance=ExtResource("2_player")]
position = Vector2(648, 344)

[node name="CookNPC" type="StaticBody2D" parent="YSortGroup/Entities"]
position = Vector2(472, 156)
collision_layer = 2
collision_mask = 3
script = ExtResource("8_npc")
npc_id = "cook"

[node name="Sprite2D" type="Sprite2D" parent="YSortGroup/Entities/CookNPC"]
texture = ExtResource("5_cook")
offset = Vector2(12, -24)
hframes = 4

[node name="CollisionShape2D" type="CollisionShape2D" parent="YSortGroup/Entities/CookNPC"]
position = Vector2(0, -3)
shape = SubResource("CircleShape2D_npc")

[node name="DoctorNPC" type="StaticBody2D" parent="YSortGroup/Entities"]
position = Vector2(808, 156)
collision_layer = 2
collision_mask = 3
script = ExtResource("8_npc")
npc_id = "doctor"

[node name="Sprite2D" type="Sprite2D" parent="YSortGroup/Entities/DoctorNPC"]
texture = ExtResource("6_doc")
offset = Vector2(12, -24)
hframes = 4

[node name="CollisionShape2D" type="CollisionShape2D" parent="YSortGroup/Entities/DoctorNPC"]
position = Vector2(0, -3)
shape = SubResource("CircleShape2D_npc")

[node name="Goat" parent="YSortGroup/Entities" instance=ExtResource("3_goat")]
position = Vector2(730, 484)

[node name="Mushrooms" type="Node2D" parent="YSortGroup/Entities"]
y_sort_enabled = true
script = ExtResource("11_spawner")

{mush_nodes}

[node name="CanopyLayer" type="TileMapLayer" parent="."]
z_index = 2
tile_set = ExtResource("1_tileset")

[node name="WorldBounds" type="StaticBody2D" parent="."]

[node name="TopWall" type="CollisionShape2D" parent="WorldBounds"]
position = Vector2(640, 12)
shape = SubResource("RectangleShape2D_top")

[node name="BottomWall" type="CollisionShape2D" parent="WorldBounds"]
position = Vector2(640, 1592)
shape = SubResource("RectangleShape2D_bottom")

[node name="LeftWall" type="CollisionShape2D" parent="WorldBounds"]
position = Vector2(12, 800)
shape = SubResource("RectangleShape2D_left")

[node name="RightWall" type="CollisionShape2D" parent="WorldBounds"]
position = Vector2(1272, 800)
shape = SubResource("RectangleShape2D_right")

[node name="HUD" parent="." instance=ExtResource("7_hud")]
"""

    os.makedirs(os.path.dirname(OUT_TSCN), exist_ok=True)
    with open(OUT_TSCN, "w", encoding="utf-8") as f:
        f.write(tscn)
    print(
        f"Wrote {OUT_TSCN}: {len(ground)} ground, {len(detail)} detail, {len(props)} prop tiles, {len(mushroom_spawns)} mushroom spawns."
    )


if __name__ == "__main__":
    build_world()
