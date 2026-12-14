// Adapt the two CC0 meshes to the Casual Walker bind pose. Measurements are
// in metres, Y up, +Z forward. Source revisions and licences are in CREDITS.
import {createRequire} from 'node:module';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
const resolve=createRequire(process.cwd()+'/build/driver/package.json');
const {compactPrimitive,copyToDocument,unpartition,weld}=resolve('@gltf-transform/functions');
const {MeshoptSimplifier}=await import(resolve.resolve('meshoptimizer'));
const {abs,min,max,hypot,sign}=Math;
const clamp=t=>max(0,min(1,t));
const mix=(a,b,t)=>a+(b-a)*t;
const blend=(a,b,t)=>a.map((v,i)=>mix(v,b[i],t));
function fade(a,b,x){
    const t=clamp((x-a)/(b-a));
    return t*t*(3-2*t);
}
const origin=[0,.89378,.03061],scale=.8938;
const toMesh=p=>p.map((x,k)=>(x-origin[k])/scale);

async function source(io,name,sha){
    const bytes=readFileSync('build/head/'+name+'.glb');
    if(createHash('sha256').update(bytes).digest('hex')!==sha)throw Error('Unexpected '+name+' revision');
    return io.readBinary(bytes);
}

function trim(p,keep){
    const faces=p.getIndices().getArray(),accepted=[];
    for(let i=0;i<faces.length;i+=3){
        const a=faces[i],b=faces[i+1],c=faces[i+2];
        if(keep(a,b,c))accepted.push(a,b,c);
    }
    p.getIndices().setArray(new Uint32Array(accepted));
    compactPrimitive(p);
}

// Most of the source triangles are individual locks under the hat. Discard
// only hidden areas, then preserve normals and UVs around eyelids and lips.
async function faceMesh(io){
    const doc=await source(io,'human-head','b9efff5201185d38d7ecd9b525cc60535b3666aaf29661df03bed78f07bfd2f4');
    await doc.transform(weld());
    const p=doc.getRoot().listMeshes()[0].listPrimitives()[0];
    const xyz=p.getAttribute('POSITION').getArray();
    const belowCap=i=>xyz[3*i+1]<.185+.26*xyz[3*i+2];
    trim(p,(a,b,c)=>belowCap(a)||belowCap(b)||belowCap(c));
    const pos=p.getAttribute('POSITION'),normal=p.getAttribute('NORMAL'),uv=p.getAttribute('TEXCOORD_0');
    const attr=new Float32Array(pos.getCount()*5);
    for(let i=0;i<pos.getCount();i++){
        attr.set(normal.getElement(i,[]),i*5);
        attr.set(uv.getElement(i,[]),i*5+3);
    }
    await MeshoptSimplifier.ready;
    const [faces]=MeshoptSimplifier.simplifyWithAttributes(new Uint32Array(p.getIndices().getArray()),
        pos.getArray(),3,attr,5,[.017,.017,.017,.35,.35],null,31750*3,.0027,['Regularize','Prune']);
    p.getIndices().setArray(faces);
    compactPrimitive(p);
    return doc;
}

function head([x,y,z]){
    // The model ends at the neck. Extend the lower edge beneath the coat,
    // tapering the influence of the head joint before the standing collar.
    const bottom=fade(.043,.001,y);
    const skull=fade(.151,.195,y);
    const head=fade(.0,.062,y+.027*fade(.01,.08,z));
    const neck=(1-head)*fade(.0,.024,y);
    return [[x*(1-.09*bottom-.068*skull),1.493+y-.054*bottom,z-.004-.009*bottom],
            {head,neck,chest:1-head-neck}];
}

const upright=([x,y,z])=>[x*.948,(y+.947)*.948,z*.948];
function outfit([x,y,z]){
    const a=abs(x),s=sign(x),side=s>0?'_L':'_R';
    if(y<.929 && a<.234){
        // Straighten the splayed legs, bring the heels onto the ground and
        // place both ankle pivots under the shins, matching the mocap rig.
        const thigh=fade(.41,.595,y),hip=fade(.77,.942,y),ankle=fade(.165,.064,y);
        const toe=ankle*fade(.034,.12,z);
        const shift=.033*fade(.82,.43,y);
        const px=x-s*shift*fade(.0,.04,a);
        const pz=z+.062*fade(.68,.24,y)-.013*fade(.45,.87,y);
        return [[px,y,pz],{hips:hip,['thigh'+side]:thigh-hip,['calf'+side]:1-thigh-ankle,
            ['foot'+side]:ankle-toe,['toe'+side]:toe}];
    }
    const pelvis=1-fade(.962,1.067,y),lower=fade(.962,1.067,y)-fade(1.05,1.153,y);
    const chest=fade(1.136,1.272,y);
    const torso=[x*.863,y-.059*fade(1.43,1.55,y),z*.818-.012];
    // Map the hanging sleeves to the A-pose using the shoulder, elbow and
    // wrist as landmarks. Under the arm the sleeve is separate from the hem.
    const seam=.203+.254*max(0,1.104-y);
    const width=.002+.082*fade(1.075,1.36,y);
    const arm=fade(seam-width,seam+width,a)*fade(1.54,1.463,y);
    const upper=clamp((1.436-y)/.28),lowerArm=(1.156-y)/.224;
    const u=.182+.215*upper+.176*max(0,lowerArm);
    const h=1.437-.215*upper-.176*max(0,lowerArm)+max(0,y-1.436);
    const off=(a-(.196+.224*(1.436-y)))*.626;
    const depth=z+.044-.074*fade(1.18,.927,y);
    const sleeve=[s*(u+off),h+off,.008-.018*(1-upper)+.068*max(0,lowerArm)+depth*.862];
    const elbow=fade(1.231,1.08,y),shoulder=fade(1.342,1.502,y)*.53;
    return [blend(torso,sleeve,arm),{hips:pelvis*(1-arm),spine:lower*(1-arm),
        spine1:(1-pelvis-lower-chest)*(1-arm),chest:chest*(1-arm),
        ['shoulder'+side]:arm*shoulder,['upperarm'+side]:arm*(1-elbow-shoulder),
        ['forearm'+side]:arm*elbow}];
}

function skinMesh(doc,actor,src,name,project){
    const mesh=src.getRoot().listMeshes()[0];
    const copy=copyToDocument(doc,src,[mesh]).get(mesh).setName(name);
    const p=copy.listPrimitives()[0],pos=p.getAttribute('POSITION');
    const joints=actor.getSkin().listJoints().map(j=>j.getName());
    const bones=new Uint8Array(pos.getCount()*4),weights=new Float32Array(bones.length);
    const seam=new Float32Array(pos.getCount()*2);
    for(let i=0;i<pos.getCount();i++){
        const [q,influence]=project(pos.getElement(i,[]));
        seam.set([q[0]+.5,q[1]*.5*fade(.0,.065,q[2])],2*i);
        pos.setElement(i,toMesh(q));
        const active=Object.entries(influence).filter(([,w])=>w>0).sort((a,b)=>b[1]-a[1]).slice(0,4);
        const sum=active.reduce((a,b)=>a+b[1],0);
        active.forEach(([joint,w],k)=>{
            if(!joints.includes(joint))throw Error('Missing joint '+joint);
            bones[i*4+k]=joints.indexOf(joint);
            weights[i*4+k]=w/sum;
        });
    }
    const attr=data=>doc.createAccessor().setBuffer(pos.getBuffer()).setType('VEC4').setArray(data);
    p.setAttribute('JOINTS_0',attr(bones)).setAttribute('WEIGHTS_0',attr(weights));
    if(name==='Outfit')p.setAttribute('TEXCOORD_1',attr(seam).setType('VEC2'));
    if(pos.getCount()>65535)throw Error('Exceeded mobile index budget for '+name);
    p.getIndices().setArray(new Uint16Array(p.getIndices().getArray()));
    p.getMaterial().setName(name).setDoubleSided(true);
    const node=doc.createNode(name).setMesh(copy).setSkin(actor.getSkin()).setMatrix(actor.getMatrix());
    (actor.getParentNode()||doc.getRoot().listScenes()[0]).addChild(node);
    console.log(name,pos.getCount(),'vertices,',p.getIndices().getCount()/3,'triangles');
    return p;
}

// Knitted cuffs and a padded stand collar cover the cut edges at the
// wrists and neck. Keep them on the forearm and chest joints respectively.
function trimClothes(doc,actor){
    const joints=actor.getSkin().listJoints().map(j=>j.getName());
    const pos=[],uv=[],faces=[],norm=[],bones=[],weights=[];
    function ring(count,profile,joint,place){
        const base=pos.length/3;
        const at=(i,j)=>place(i*Math.PI*2/count,...profile[j]);
        const sub=(u,v)=>u.map((x,k)=>x-v[k]);
        for(let j=0;j<profile.length;j++){
            for(let i=0;i<=count;i++){
                pos.push(...toMesh(at(i,j)));
                const [x,y,z]=sub(at(i+1,j),at(i-1,j));
                const [a,b,c]=sub(at(i,min(profile.length-1,j+1)),at(i,max(j-1,0)));
                const n=[y*c-z*b,z*a-x*c,x*b-y*a];
                norm.push(...n.map(t=>t/hypot(...n)));
                uv.push(i/count,j/(profile.length-1)+(joint==='chest'?0:2));
                bones.push(joints.indexOf(joint),0,0,0);
                weights.push(1,0,0,0);
                if(j && i){
                    const k=base+(j-1)*(count+1)+i-1,l=k+1;
                    faces.push(k,l,k+count+1,l,l+count+1,k+count+1);
                }
            }
        }
    }
    ring(80,[[.077,1.418],[.097,1.444],[.104,1.458],[.103,1.49],[.097,1.507],
        [.093,1.515],[.084,1.517],[.075,1.513],[.069,1.494],[.047,1.455]],'chest',
        (a,r,h)=>[Math.sin(a)*r,h-.014*max(0,Math.cos(a))**4+.003*Math.sin(a*4),Math.cos(a)*r*1.015-.02]);
    for(const s of [-1,1]){
        ring(48,[[.024,-.024],[.049,-.024],[.056,-.019],[.06,-.012],
            [.06,.021],[.06,.035],[.058,.041],[.028,.042]],s>0?'forearm_L':'forearm_R',
            (a,r,t)=>{
                const across=r*Math.sin(a);
                return [s*(.563-.682*t)+.707*across,1.056+.682*t+.707*s*across,.073-.266*t+r*Math.cos(a)];
            });
    }
    const buffer=doc.getRoot().listBuffers()[0];
    const attr=(type,data)=>doc.createAccessor().setBuffer(buffer).setType(type).setArray(data);
    const trim=doc.createPrimitive()
        .setMaterial(doc.createMaterial('Trim').setBaseColorFactor([.053,.052,.045,1]).setDoubleSided(true).setMetallicFactor(0))
        .setAttribute('POSITION',attr('VEC3',new Float32Array(pos)))
        .setAttribute('NORMAL',attr('VEC3',new Float32Array(norm)))
        .setAttribute('TEXCOORD_0',attr('VEC2',new Float32Array(uv)))
        .setAttribute('JOINTS_0',attr('VEC4',new Uint8Array(bones)))
        .setAttribute('WEIGHTS_0',attr('VEC4',new Float32Array(weights)))
        .setIndices(attr('SCALAR',new Uint16Array(faces)));
    const node=doc.createNode('Trim').setMesh(doc.createMesh('Trim').addPrimitive(trim))
        .setSkin(actor.getSkin()).setMatrix(actor.getMatrix());
    (actor.getParentNode()||doc.getRoot().listScenes()[0]).addChild(node);
}

export async function dressDriver(doc,io){
    const actor=doc.getRoot().listNodes().find(n=>n.getSkin());
    // Retain the rigged palms, fingers and the part of the forearm inside
    // each cuff. They already follow the steering, petting and digging poses.
    const hands=actor.getMesh().listPrimitives()[0];
    const pos=hands.getAttribute('POSITION');
    const hand=i=>{
        const [x,y]=pos.getElement(i,[]);
        return abs(x)*scale>.485 && (abs(x)-y)*scale-origin[1]>-.546;
    };
    trim(hands,(a,b,c)=>hand(a)&&hand(b)&&hand(c));
    hands.getMaterial().setName('Hands');
    const coat=await source(io,'man-in-winter-jacket','0e70c02ddb9348d66639ef95b6d1bea4ec3df3f3afa2c112210f0b4aee354c5e');
    const p=coat.getRoot().listMeshes()[0].listPrimitives()[0];
    const points=p.getAttribute('POSITION');
    const keep=i=>{
        const [x,y,z]=upright(points.getElement(i,[]));
        return y<1.547 && (y<1.515 || z<.077) && (abs(x)<.234 || y>.944);
    };
    trim(p,(a,b,c)=>keep(a)&&keep(b)&&keep(c));
    skinMesh(doc,actor,coat,'Outfit',p=>outfit(upright(p)));
    trimClothes(doc,actor);
    skinMesh(doc,actor,await faceMesh(io),'Face',head);
    await doc.transform(unpartition());
}
