// Run from the project root with packages installed under build/driver.
// Source, SHA and tools are documented in CREDITS.md and README.md.
import {createRequire} from 'node:module';
import {readFileSync,writeFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {detailDriver} from './driver_detail.mjs';
import {dressDriver} from './driver_outfit.mjs';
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
await io.write('assets/models/Resident.glb',document);
await dressDriver(document,io);
// The brim is low over the ears and the nape, but rises at the temples.
// Dimensions are in the new head's coordinates. The band folds back onto
// itself, so there is fabric between its outside edge and the hair.
const pos=[], norm=[], uv=[], faces=[];
const rows=[
// lateral radius, depth radius, lowest height, forehead lift
    [.073,.087,.139,.043],[.082,.096,.131,.043],[.087,.101,.129,.043],
    [.091,.105,.132,.043],[.092,.106,.14,.042],[.093,.108,.166,.037],
    [.092,.107,.173,.036],[.09,.105,.175,.036],[.085,.102,.176,.036],
    [.086,.103,.18,.035],[.083,.1,.201,.023],[.076,.093,.222,.012],
    [.066,.08,.239,.006],[.052,.062,.251,.002],[.038,.047,.259,.001],
    [.021,.029,.264,0],[.008,.012,.266,0],[.0001,.0001,.266,0]
];
const steps=144;
function point(i,j){
    const [w,d,y,lift]=rows[j],a=i*2*Math.PI/steps;
    const c=Math.cos(a),s=Math.sin(a);
    const t=Math.max(0,Math.min(1,(c+.17)/1.17));
    const r=1+.006*Math.cos(48*a)+.007*Math.sin(a*4+j*.25);
    return [w*s*r,y+lift*t*t*(3-2*t)-.09662-.014+.005*t*lift/.043,d*c*r+.0015];
}
const sub=(u,v)=>u.map((x,k)=>x-v[k]);
for(let j=0;j<rows.length;j++){
    for(let i=0;i<steps;i++){
        pos.push(...point(i,j));
        const [x,y,z]=sub(point(i+1,j),point(i-1,j));
        const [a,b,c]=sub(point(i,Math.min(j+1,rows.length-1)),point(i,Math.max(j-1,0)));
        const n=[y*c-z*b,z*a-x*c,x*b-y*a];
        norm.push(...n.map(t=>t/Math.hypot(...n)));
        uv.push(rows[j][2],rows[j][0]);
        if(j>0){
            const u=(j-1)*steps+i,v=(j-1)*steps+(i+1)%steps;
            faces.push(u,v,u+steps,v,v+steps,u+steps);
        }
    }
}
const buffer=document.getRoot().listBuffers()[0];
const attr=(type,data)=>document.createAccessor().setBuffer(buffer).setType(type).setArray(data);
const wool=document.createMaterial('Шерсть').setBaseColorFactor([.182,.053,.021,1])
    .setMetallicFactor(0).setRoughnessFactor(.93).setDoubleSided(true);
const hat=document.createPrimitive().setMaterial(wool)
    .setAttribute('POSITION',attr('VEC3',new Float32Array(pos)))
    .setAttribute('NORMAL',attr('VEC3',new Float32Array(norm)))
    .setAttribute('TEXCOORD_0',attr('VEC2',new Float32Array(uv)))
    .setIndices(attr('SCALAR',new Uint16Array(faces)));
const head=document.getRoot().listNodes().find(n=>n.getName()==='head');
head.addChild(document.createNode('WatchCap').setMesh(document.createMesh('WatchCap').addPrimitive(hat)));
await io.write('assets/models/Driver.glb', document);
