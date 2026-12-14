// Final geometry pass on the dequantized Casual Walker. Work in bind-space
// metres so that clothing folds follow the original joints in every clip.
const {abs, sin, cos, exp, hypot, min, max, sign} = Math;
const fade = (a,b,x) => {
    const t = max(0,min(1,(x-a)/(b-a)));
    return t*t*(3-2*t);
};
const bell = x => exp(-x*x);
const band = (x,a,b,c,d) => fade(a,b,x)*fade(d,c,x);
const unit = v => v.map(x=>x/(hypot(...v)||1));
const avg = (a,b) => a.map((v,k)=>(v+b[k])/2);

// Each raised fold has a narrower trough along one edge.
const fold = a => sin(a)*.74 + sin(2*a+.63)*.26;
function sculpt([x,y,z],legSide) {
    const a=abs(x), side=sign(x);
    let dx=0,dy=0,dz=0;
    if (y>1.43 && a<.19) {
        const neck=band(y,1.43,1.516,1.546,1.607)*fade(.169,.083,a)*fade(.056,.013,z);
        dx-=x*.234*neck;
        dz-=(z+.037)*.19*neck;
        dy+=.015*fade(1.46,1.56,y)*fade(.19,.097,a)-.005*neck;
        const front=fade(.019,.065,z)*fade(.092,.061,a);
        const jaw=fade(-.02,.054,z)*bell((y-1.571)/.03);
        const cheek=front*bell((y-1.626)/.017)*bell((a-.045)/.022);
        const brow=front*bell((y-1.667)/.011)*bell((a-.033)/.023);
        const socket=front*bell((y-1.652)/.012)*bell((a-.032)/.019);
        const nose=fade(.085,.108,z)*bell((y-1.618)/.024);
        const mouth=front*bell((y-1.582)/.012)*bell(a/.033);
        // The entire eye socket moves with the lids, including the eyeball.
        dx+=side*fade(0,.034,a)*(.005*jaw+.0011*cheek)+x*(.29*mouth-.13*nose);
        dz+=.003*jaw+.003*cheek+.0022*brow-.0018*socket-.006*nose+.001*mouth;
        dy+=.18*(1.651-y)*socket-.002*brow+.001*nose;
        dy+=.26*(1.582-y)*mouth+(.0035+.001*side)*mouth*fade(.005,.02,a);
        dy+=.006*front*bell((y-1.534)/.023);
    }
    // Lift the inseam and the hem together. Leave wrists, knees and ankles
    // in the original rig so the driver still meets the wheel and pedals.
    dy+=band(y,.43,.675,.72,1.19)*(.067+.043*fade(.162,.018,a)*fade(.87,.675,y))*fade(.265,.194,a);
    const body=band(y,.8,.854,1.35,1.465)*fade(.24,.156,a);
    if (body) {
        const waist=bell((y-1.025)/.172);
        const drape=.0058*fold(82*y+5*sin(9*x+2*z)+sin(15*x)*.22)*waist
            +.0039*fold(101*y+18*x-9*z)*bell((y-.92)/.071)
            +.0029*fold(42*y+16*x+2*sin(17*x))*bell((y-1.241)/.165);
        // Suppress the flare over the hips and keep a little ease at the waist.
        const edge=bell((a-.094+(y-1.015)*.32)/.012)*band(y,.932,.967,1.082,1.11)*fade(.045,.1,z);
        dx+=body*x*(.013*bell((y-1.308)/.14)-.105*bell((y-.88)/.09)+drape/.195);
        dz+=body*(.006*edge+z*(.024*bell((y-1.321)/.117)+drape/.14));
    }
    const sleeve=band(a,.163,.255,.526,.578)*bell((a+y-1.62)/.187);
    if (sleeve) {
        const u=(a-y+1.26)*.7071, v=(a+y-1.62)*.7071;
        const r=.0027*fold(86*u+12*z+4*sin(8*v))+.0019*fold(47*u-15*v+side);
        const pull=sleeve*(-.148+r/.065);
        dx+=side*pull*v*.7071;dy+=pull*v*.7071;dz+=pull*(z+.011-.072*fade(.31,.58,a));
    }
    const leg=band(y,.104,.153,.741,.837);
    if (leg) {
        const ankle=bell((y-.198)/.095), knee=bell((y-.485)/.092);
        const creases=.007*ankle*fold(104*y+25*x-8*z)
            +.006*knee*fold(81*y-17*a+9*z+side*.7)
            +.0031*fold(44*y+25*a)*bell((y-.651)/.176);
        const r=leg*(-.093-.04*ankle+.71*creases/.077);
        dx+=r*(x-legSide*.094);dz+=r*z;
    }
    return [x+dx,y+dy,z+dz];
}

// Inverse-transpose of the deformation Jacobian, using the original smooth
// normal at each UV seam. The normal map remains in the same tangent frame.
function sculptNormal(v,n,q,legSide) {
    const grad=v.map((_,axis)=>{
        const offset=v.slice(); offset[axis]+=.0001;
        return sculpt(offset,legSide).map((value,k)=>(value-q[k])*10000);
    });
    const [u,w,t]=grad;
    const cross=([a,b,c],[d,e,f])=>[b*f-c*e,c*d-a*f,a*e-b*d];
    const cof=[cross(w,t),cross(t,u),cross(u,w)];
    return unit(n.map((_,i)=>cof.reduce((sum,c,k)=>sum+c[i]*n[k],0)));
}

// Folded rim of the hood. Both sides tuck into the hoodie over the collarbone.
// The chest joint carries the roll, so the neck can turn inside it.
function collar(vertex,indices,chest,origin,scale) {
    const around=72, section=16;
    for(let i=0;i<=around;i++){
        const u=i/around, angle=2*Math.PI*u, a=sin(angle), b=cos(angle);
        const height=1.496-.003*b-.011*bell(a/.42)*max(0,b)+.004*sin(angle*5);
        const radius=.031-.007*b+.002*cos(angle*8);
        for(let j=0;j<=section;j++){
            const v=j/section, t=v*2*Math.PI;
            const r=radius*(1+.085*fold(3*t+.57*sin(7*angle)));
            const p=[a*(.097+r*cos(t)),height+r*sin(t)*1.18,-.026+b*(.102+r*cos(t))];
            const index=vertex.length;
            vertex.push({
                POSITION:p.map((x,k)=>(x-origin[k])/scale),
                NORMAL:unit([a*cos(t),sin(t),b*cos(t)]),
                TEXCOORD_0:[.31+.07*u,.53+.042*v],
                TEXCOORD_1:[1.5,p[1]*.5],
                JOINTS_0:[chest,0,0,0],WEIGHTS_0:[1,0,0,0]
            });
            if(i && j){
                const prev=index-section-1;
                indices.push(prev-1,index-1,prev, prev,index-1,index);
            }
        }
    }
}

// Relax the stretched folds at the inseam and the corners of the shoulders.
// Treat UV duplicates as a single point and smooth their influences together.
function relaxCloth(vertex,faces){
    const groups=new Map();
    const points=vertex.map(v=>{
        const key=v.POSITION.map(x=>Math.round(x*1e5)).join('/');
        if(!groups.has(key))groups.set(key,{members:[],neighbours:new Set()});
        const p=groups.get(key);
        p.members.push(v);
        return p;
    });
    for(let i=0;i<faces.length;i+=3){
        const triangle=[points[faces[i]],points[faces[i+1]],points[faces[i+2]]];
        for(const a of triangle)for(const b of triangle)if(a!==b)a.neighbours.add(b);
    }
    const cloth=[];
    for(const point of groups.values()){
        const [x,y]=point.members[0].POSITION;
        const hip=band(y,.52,.62,.75,.832)*fade(.118,.032,abs(x));
        const arm=band(y,1.22,1.33,1.46,1.50)*band(abs(x),.135,.19,.305,.38);
        point.amount=.57*hip+.34*arm;
        if(point.amount && point.neighbours.size)cloth.push(point);
    }
    for(let step=0;step<6;step++){
        for(const point of cloth){
            const v=point.members[0];
            const sum={POSITION:[0,0,0],NORMAL:[0,0,0]};
            const influence=new Map();
            function add(other,t){
                for(const key of ['POSITION','NORMAL'])for(let k=0;k<3;k++)sum[key][k]+=other[key][k]*t;
                other.JOINTS_0.forEach((j,k)=>influence.set(j,(influence.get(j)||0)+other.WEIGHTS_0[k]*t));
            }
            add(v,1-point.amount);
            for(const q of point.neighbours)add(q.members[0],point.amount/point.neighbours.size);
            sum.NORMAL=unit(sum.NORMAL);
            [sum.JOINTS_0,sum.WEIGHTS_0]=strongest(influence);
            point.next=sum;
        }
        for(const point of cloth)for(const v of point.members)Object.assign(v,point.next);
    }
}

function strongest(weights){
    const best=Array.from(weights).sort((a,b)=>b[1]-a[1]).slice(0,4);
    const total=best.reduce((w,e)=>w+e[1],0);
    while(best.length<4)best.push([0,0]);
    return [best.map(e=>e[0]),best.map(e=>e[1]/total)];
}

export function detailDriver(doc) {
    const root=doc.getRoot();
    const actor=root.listNodes().find(n=>n.getSkin());
    const mesh=actor.getMesh();
    if (mesh.getExtras().tailored) throw Error('Run this pass only on the base walker.');
    const body=mesh.listPrimitives()[0], attrs=body.listSemantics();
    const pos=body.getAttribute('POSITION');
    const scale=.8938, origin=[0,.89378,.03061];
    const vertex=[];
    for (let i=0;i<pos.getCount();i++) {
        const v=Object.fromEntries(attrs.map(k=>[k,body.getAttribute(k).getElement(i,[])]));
        v.POSITION=v.POSITION.map((x,k)=>x*scale+origin[k]);
        vertex.push(v);
    }
    // Longest-edge bisection. Neighbours split at the same physical edge
    // including across UV islands. Retain the four strongest skin weights.
    const mids=new Map(), indices=[];
    function midpoint(i,j) {
        const key=min(i,j)*0x100000+max(i,j);
        if(mids.has(key))return mids.get(key);
        const v={}, a=vertex[i], b=vertex[j];
        for(const k of attrs)v[k]=avg(a[k],b[k]);
        v.NORMAL=unit(v.NORMAL);
        const weights=new Map();
        for(const e of [a,b])e.JOINTS_0.forEach((id,k)=>weights.set(id,(weights.get(id)||0)+e.WEIGHTS_0[k]));
        [v.JOINTS_0,v.WEIGHTS_0]=strongest(weights);
        mids.set(key,vertex.length);
        return vertex.push(v)-1;
    }
    function length2(i,j) {
        const a=vertex[i].POSITION,b=vertex[j].POSITION;
        return (a[0]-b[0])**2+(a[1]-b[1])**2+(a[2]-b[2])**2;
    }
    function refine(i,j,k) {
        const ij=length2(i,j),jk=length2(j,k),ki=length2(k,i);
        if(max(ij,jk,ki)<.025**2){indices.push(i,j,k);return;}
        if(jk>ij && jk>=ki)[i,j,k]=[j,k,i];
        else if(ki>ij && ki>jk)[i,j,k]=[k,i,j];
        const m=midpoint(i,j);
        refine(i,m,k);refine(m,j,k);
    }
    const faces=body.getIndices().getArray();
    relaxCloth(vertex,faces);
    for(let i=0;i<faces.length;i+=3)refine(faces[i],faces[i+1],faces[i+2]);
    const names=actor.getSkin().listJoints().map(j=>j.getName());
    const neck=names.indexOf('neck');
    for(const v of vertex){
        const p=v.POSITION;
        // Remove the shoulder pull from the jaw when the arms swing.
        if(p[1]>1.485 && p[1]<1.60){
            const weight=band(p[1],1.481,1.535,1.574,1.60)*fade(.139,.086,abs(p[0]));
            const joints=new Map([[neck,0]]);
            v.JOINTS_0.forEach((j,k)=>{
                const shift=names[j].startsWith('shoulder_')?weight*v.WEIGHTS_0[k]:0;
                joints.set(j,(joints.get(j)||0)+v.WEIGHTS_0[k]-shift);
                joints.set(neck,joints.get(neck)+shift);
            });
            [v.JOINTS_0,v.WEIGHTS_0]=strongest(joints);
        }
        // Inside leg panels overlap in the rest pose. Identify each leg by
        // bone weight, fading to the shared pelvis across the crotch.
        const side=v.JOINTS_0.reduce((s,j,k)=>s+v.WEIGHTS_0[k]*
            (names[j].endsWith('_L')?1:names[j].endsWith('_R')?-1:0),0);
        const m=sculpt(p,side);
        v.NORMAL=sculptNormal(p,v.NORMAL,m,side);
        v.POSITION=m.map((x,k)=>(x-origin[k])/scale);
        // Keep the sign until fragment shading to avoid breaks in the zipper.
        v.TEXCOORD_1=[.5+p[0]*.5,p[1]*.5];
        if(names[v.JOINTS_0[0]].startsWith('eye_')){
            // A separate UV2 range gives both eyes the same optical axis.
            v.TEXCOORD_1=[2.+(p[0]-sign(p[0])*.03186)*10,p[1]*.5];
        }
    }
    const chest=names.indexOf('chest');
    if(chest<0)throw Error('Missing chest joint');
    collar(vertex,indices,chest,origin,scale);
    const buffer=root.listBuffers()[0];
    body.setAttribute('TEXCOORD_1',doc.createAccessor().setBuffer(buffer).setType('VEC2').setArray(new Float32Array()));
    for(const k of body.listSemantics()){
        const a=body.getAttribute(k);
        a.setArray(new (a.getArray().constructor)(vertex.flatMap(v=>v[k])));
    }
    body.getIndices().setArray(vertex.length>65535?new Uint32Array(indices):new Uint16Array(indices));
    mesh.setExtras({...mesh.getExtras(),tailored:true});
    console.log('Driver body:',vertex.length,'vertices,',indices.length/3,'triangles.');
}
