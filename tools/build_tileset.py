#!/usr/bin/env python3
"""Register original Pixel Crawler sheets directly; never synthesize house artwork."""
from pathlib import Path
import struct
ROOT = Path(__file__).resolve().parents[1]
BASE = 'assets/tilesets/pixel_crawler/'

def box(x1,y1,x2,y2):
    return f'PackedVector2Array({x1}, {y1}, {x2}, {y1}, {x2}, {y2}, {x1}, {y2})'

def main():
    sources = [
        ('Tilesets/Floors_Tiles.png', None),
        ('Props/Static/Vegetation.png', [(0,0,2,2,10,(-12,-2,12,12)), (4,10,1,2,10,None), (3,23,1,1,0,None), (4,23,1,1,0,None), (5,23,1,1,0,None)]),
        ('Props/Static/Trees/Model_01/Size_04.png', [(0,0,5,8,36,(-10,28,10,44)),(5,0,5,8,36,(-10,28,10,44))]),
        ('Structures/Buildings/Props.png', [(0,11,1,2,14,(-5,0,5,16)),(1,11,1,2,14,(-8,0,8,16)),(0,8,1,3,18,(-3,10,3,24)),(5,10,4,1,4,(-26,0,26,7))]),
        ('Tilesets/Wall_Tiles.png', None),
        ('Tilesets/Water_tiles.png', None),
        ('Props/Static/Rocks.png', [(6,1,2,3,16,(-12,0,12,22)),(8,1,2,2,10,(-12,-2,12,14))]),
        ('Props/Static/Furniture.png', [(47,5,1,1,4,(-6,-4,6,7)),(46,5,1,1,4,(-6,-4,6,7)),(48,5,1,1,4,(-6,-4,6,7)),(0,1,3,2,10,(-20,0,20,14)),(9,26,1,2,12,(-3,6,3,15))]),
    ]
    out=[f'[gd_resource type="TileSet" load_steps={len(sources)*2+1} format=3 uid="uid://1bsymdtg11ag"]','']
    for i,(path,_) in enumerate(sources):
        out.append(f'[ext_resource type="Texture2D" path="res://{BASE+path}" id="tex_{i}"]')
    for i,(path,tiles) in enumerate(sources):
        out += ['',f'[sub_resource type="TileSetAtlasSource" id="atlas_{i}"]',f'resource_name = "PixelCrawler_{Path(path).stem}"',f'texture = ExtResource("tex_{i}")']
        if tiles is None:
            w,h=struct.unpack('>II',(ROOT/BASE/path).read_bytes()[16:24])
            tiles=[(x,y,1,1,0,None) for y in range(h//16) for x in range(w//16)]
        for x,y,w,h,sort,collision in tiles:
            key=f'{x}:{y}'
            if w!=1 or h!=1: out.append(f'{key}/size_in_atlas = Vector2i({w}, {h})')
            out.append(f'{key}/0 = 0')
            if sort: out.append(f'{key}/0/y_sort_origin = {sort}')
            if i==2: out.append(f'{key}/0/texture_origin = Vector2i(0, 16)')
            if collision: out.append(f'{key}/0/physics_layer_0/polygon_0/points = {box(*collision)}')
            if i==4 and y==16:
                out.append(f'{key}/0/physics_layer_0/polygon_0/points = {box(-8,-8,8,8)}')
    out += ['','[resource]','physics_layer_0/collision_layer = 1']
    out += [f'sources/{i} = SubResource("atlas_{i}")' for i in range(len(sources))]
    (ROOT/'data/world_tileset.tres').write_text('\n'.join(out)+'\n')
    print('Registered 8 original Pixel Crawler atlas sheets.')
if __name__=='__main__': main()
