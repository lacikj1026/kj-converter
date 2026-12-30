# Writes small made-up models and textures for the tests: make.py <folder>
import os, struct, sys
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
def dds(path, colour, n=64):
    r, g, b = colour; c = (r >> 3) << 11 | (g >> 2) << 5 | b >> 3
    blocks = struct.pack('<HHI', c, 0, 0) * ((n // 4) ** 2)
    pf = struct.pack('<II4s5I', 32, 4, b'DXT1', 0, 0, 0, 0, 0)
    open(path, 'wb').write(b'DDS ' + struct.pack('<7I44x', 124, 0x81007, n, n, len(blocks), 0, 1) + pf + struct.pack('<5I', 0x1000, 0, 0, 0, 0) + blocks)
def tex(name): return f'''<Item><Name>{name}</Name><Unk32 value="128"/><Usage>DIFFUSE</Usage><UsageFlags>NOT_HALF</UsageFlags><ExtraFlags value="0"/><Width value="64"/><Height value="64"/><MipLevels value="1"/><Format>D3DFMT_DXT1</Format><FileName>{name}.dds</FileName></Item>'''
def body(name, textures):
    verts = '\n'.join(f'{x} {y} {z}   0 0 1   255 255 255 255   {u} {v}' for x, y, z, u, v in [(0,0,0,0,0),(1,0,0,1,0),(1,1,0,1,1),(0,1,0,0,1)])
    return f'''<BoundingSphereCenter x="0.5" y="0.5" z="0"/><BoundingSphereRadius value="0.75"/><BoundingBoxMin x="0" y="0" z="0"/><BoundingBoxMax x="1" y="1" z="0"/>
<LodDistHigh value="100"/><LodDistMed value="9998"/><LodDistLow value="9998"/><LodDistVlow value="9998"/><FlagsHigh value="1"/><FlagsMed value="0"/><FlagsLow value="0"/><FlagsVlow value="0"/>
<ShaderGroup>{('<TextureDictionary>' + ''.join(map(tex, textures)) + '</TextureDictionary>') if textures else ''}
<Shaders><Item><Name>vehicle_paint1</Name><FileName>vehicle_paint1.sps</FileName><RenderBucket value="0"/><Parameters><Item name="DiffuseSampler" type="Texture"><Name>{(textures or ['outside'])[0]}</Name><Unk32 value="128"/></Item><Item name="matMaterialColorScale" type="Vector" x="1" y="0" z="0" w="1"/></Parameters></Item></Shaders></ShaderGroup>
<DrawableModelsHigh><Item><RenderMask value="255"/><Flags value="0"/><HasSkin value="0"/><BoneIndex value="0"/><Unknown1 value="0"/><Geometries><Item><ShaderIndex value="0"/><BoundingBoxMin x="0" y="0" z="0" w="0"/><BoundingBoxMax x="1" y="1" z="0" w="0"/>
<VertexBuffer><Flags value="0"/><Layout type="GTAV1"><Position/><Normal/><Colour0/><TexCoord0/></Layout><Data>
{verts}
</Data></VertexBuffer><IndexBuffer><Data>0 1 2 0 2 3</Data></IndexBuffer></Item></Geometries></Item></DrawableModelsHigh>'''
H = '<?xml version="1.0" encoding="UTF-8"?>\n'
def put(name, xml, textures=()):
    open(os.path.join(out, name), 'w', encoding='utf-8').write(H + xml)
    d = os.path.join(out, name.split('.')[0])
    for i, t in enumerate(textures): os.makedirs(d, exist_ok=True); dds(os.path.join(d, t + '.dds'), [(255, 80, 60), (40, 90, 255)][i % 2])
put('paint.ytd.xml', '<TextureDictionary>' + tex('red') + tex('blue') + '</TextureDictionary>', ['red', 'blue'])
put('prop.ydr.xml', '<Drawable><Name>prop.#dr</Name>' + body('prop', ['skin']) + '</Drawable>', ['skin'])
put('parts.ydd.xml', '<DrawableDictionary>' + ''.join(f'<Item><Name>{n}</Name>{body(n, [t])}</Item>' for n, t in [('head', 'face'), ('hair', 'strand')]) + '</DrawableDictionary>', ['face', 'strand'])
frag = lambda t: '<Fragment><Name>pack:/car</Name><BoundingSphereCenter x="0.5" y="0.5" z="0"/><BoundingSphereRadius value="0.75"/><GravityFactor value="1"/><BuoyancyFactor value="1"/><Drawable><Name>skel</Name><Matrix>1 0 0\n0 1 0\n0 0 1\n0 0 0</Matrix>' + body('car', t) + '</Drawable></Fragment>'
put('car.yft.xml', frag(['paint']), ['paint'])
put('bare.yft.xml', frag([]))
put('lost.ytd.xml', '<TextureDictionary>' + tex('gone') + '</TextureDictionary>')
open(os.path.join(out, 'locked.yft'), 'wb').write(b'FXAP' + bytes(200))
open(os.path.join(out, 'wrong.ydd'), 'wb').write(struct.pack('<4s3I', b'RSC7', 13, 0, 0) + bytes(64))
