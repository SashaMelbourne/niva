// Run from the project root with packages installed under build/driver.
// Source, SHA and tools are documented in CREDITS.md and README.md.
import {createRequire} from 'node:module';
import {readFileSync,writeFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {detailDriver} from './driver_detail.mjs';
const resolve = createRequire(process.cwd() + '/build/driver/package.json');
const {NodeIO} = resolve('@gltf-transform/core');
const {ALL_EXTENSIONS} = resolve('@gltf-transform/extensions');
const {dequantize} = resolve('@gltf-transform/functions');
const {MeshoptDecoder} = await import(resolve.resolve('meshoptimizer'));
const source = readFileSync('build/driver/Man.glb');
if (createHash('sha256').update(source).digest('hex') !== '60f7fec2c35fc46b848d99da4c67f43213eea6d8464aa05ac683ffacf2a576d7') {
    throw new Error('Unexpected Casual Walker source revision');
}
await MeshoptDecoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder': MeshoptDecoder});
const document = await io.readBinary(source);
await document.transform(dequantize());
const textures=document.getRoot().listTextures();
textures.forEach((tex,i)=>writeFileSync('build/driver/'+i+'.ktx2', tex.getImage()));
execFileSync('godot',['--headless','--path','.','--script','tools/driver_textures.gd','--',String(textures.length)],{stdio:'inherit'});
textures.forEach((tex,i)=>{
    tex.setImage(readFileSync('build/driver/'+i+'.png')).setMimeType('image/png');
});
for (const ext of document.getRoot().listExtensionsUsed()) {
    if (['EXT_meshopt_compression','KHR_texture_basisu'].includes(ext.extensionName)) ext.dispose();
}
detailDriver(document);
// A ribbed watch cap. Coordinates are relative to the head joint in metres.
const pos=[], norm=[], faces=[];
const rows=[[.081,.054],[.093,.055],[.098,.06],[.099,.071],[.098,.105],
    [.096,.111],[.091,.113],[.092,.122],[.089,.144],[.081,.162],
    [.066,.186],[.046,.202],[.023,.21],[.001,.212]];
const steps=144;
for(let y=0;y<rows.length;y++){
    const [radius,h]=rows[y];
    const [r0,h0]=rows[Math.max(0,y-1)];
    const [r1,h1]=rows[Math.min(rows.length-1,y+1)];
    for(let i=0;i<steps;i++){
        const angle=i*2*Math.PI/steps;
        const s=Math.sin(angle), c=Math.cos(angle);
        const r=radius*.946*(1+.01*Math.cos(36*angle));
        pos.push(s*r,h+.015+c*radius*.30,c*r*1.285-.006);
        const up=(r0-r1)/Math.max(.001,h1-h0), fold=.22*Math.sin(36*angle);
        const v=[s+c*fold,up,(c-s*fold)*.8-up*.19];
        norm.push(...v.map(q=>q/Math.hypot(...v)));
        if(y>0){
            const a=(y-1)*steps+i,b=(y-1)*steps+(i+1)%steps;
            faces.push(a,b,a+steps,b,b+steps,a+steps);
        }
    }
}
const buffer=document.getRoot().listBuffers()[0];
const attr=(type,data)=>document.createAccessor().setBuffer(buffer).setType(type).setArray(data);
const wool=document.createMaterial('Шерсть').setBaseColorFactor([.314,.091,.028,1])
    .setMetallicFactor(0).setRoughnessFactor(.93).setDoubleSided(true);
const hat=document.createPrimitive().setMaterial(wool)
    .setAttribute('POSITION',attr('VEC3',new Float32Array(pos)))
    .setAttribute('NORMAL',attr('VEC3',new Float32Array(norm)))
    .setIndices(attr('SCALAR',new Uint16Array(faces)));
const head=document.getRoot().listNodes().find(n=>n.getName()==='head');
head.addChild(document.createNode('WatchCap').setMesh(document.createMesh('WatchCap').addPrimitive(hat)));
await io.write('assets/models/Driver.glb', document);
