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
function sculpt([x,y,z]) {
    const a=abs(x), side=sign(x);
    let dx=0,dy=0,dz=0;
    if (y>1.49 && a<.16) {
        const front=fade(.001,.065,z)*fade(.105,.058,a);
        const chin=front*bell((y-1.555)/.031);
        const cheek=front*bell((y-1.619)/.019)*bell((a-.041)/.023);
        const brow=front*bell((y-1.664)/.012)*bell((a-.032)/.019);
        // Keep the eye, lip and nostril seams closed.
        dx+=side*fade(0,.044,a)*(.0045*chin+.0018*cheek);
        dz+=.006*chin+.002*cheek+.0038*brow;
        dy-=.004*chin;
    }
    const body=band(y,.812,.878,1.35,1.465)*fade(.24,.156,a);
    if (body) {
        const waist=bell((y-1.025)/.172);
        const drape=.0058*fold(82*y+5*sin(9*x+2*z)+sin(15*x)*.22)*waist
            +.0039*fold(101*y+18*x-9*z)*bell((y-.92)/.071)
            +.0029*fold(42*y+16*x+2*sin(17*x))*bell((y-1.241)/.165);
        // Broader chest, less flare at the hem and raised pouch lips.
        const edge=bell((a-.094+(y-1.015)*.32)/.012)*band(y,.932,.967,1.082,1.11)*fade(.045,.1,z);
        dx+=body*x*(.067*bell((y-1.308)/.14)-.055*bell((y-.909)/.09)+drape/.166);
        dz+=body*(.008*edge+z*(.072*bell((y-1.321)/.117)+drape/.125));
    }
    const sleeve=band(a,.19,.28,.506,.568)*bell((a+y-1.62)/.144);
    if (sleeve) {
        const u=(a-y+1.26)*.7071, v=(a+y-1.62)*.7071;
        const r=.006*fold(112*u+14*z+6*sin(8*v))+.0037*fold(62*u-21*v+side);
        const pull=sleeve*(.046+r/.065);
        dx+=side*pull*v*.7071;dy+=pull*v*.7071;dz+=pull*(z-.03);
    }
    const leg=band(y,.104,.153,.741,.837);
    if (leg) {
        const ankle=bell((y-.198)/.095), knee=bell((y-.485)/.092);
        const creases=.007*ankle*fold(104*y+25*x-8*z)
            +.006*knee*fold(81*y-17*a+9*z+side*.7)
            +.0031*fold(44*y+25*a)*bell((y-.651)/.176);
        const r=leg*(.031+creases/.077);
        dx+=r*(x-side*.094);dz+=r*z;
    }
    return [x+dx,y+dy,z+dz];
}

// Inverse-transpose of the deformation Jacobian, using the original smooth
// normal at each UV seam. The normal map remains in the same tangent frame.
function sculptNormal(v,n,q) {
    const grad=v.map((_,axis)=>{
        const offset=v.slice(); offset[axis]+=.0001;
        return sculpt(offset).map((value,k)=>(value-q[k])*10000);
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
        const height=1.496-.011*b-.015*bell(a/.42)*max(0,b)+.005*sin(angle*5);
        const radius=.039-.006*b+.003*cos(angle*8);
        for(let j=0;j<=section;j++){
            const v=j/section, t=v*2*Math.PI;
            const r=radius*(1+.085*fold(3*t+.57*sin(7*angle)));
            const p=[a*(.102+r*cos(t)),height+r*sin(t)*1.07,-.024+b*(.103+r*cos(t))];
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
        const influence=Array.from(weights).sort((a,b)=>b[1]-a[1]).slice(0,4);
        const total=influence.reduce((w,e)=>w+e[1],0);
        while(influence.length<4)influence.push([0,0]);
        v.JOINTS_0=influence.map(e=>e[0]);
        v.WEIGHTS_0=influence.map(e=>e[1]/total);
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
    for(let i=0;i<faces.length;i+=3)refine(faces[i],faces[i+1],faces[i+2]);
    for(const v of vertex){
        const p=v.POSITION, m=sculpt(p);
        v.NORMAL=sculptNormal(p,v.NORMAL,m);
        v.POSITION=m.map((x,k)=>(x-origin[k])/scale);
        // Keep the sign until fragment shading to avoid breaks in the zipper.
        v.TEXCOORD_1=[.5+p[0]*.5,p[1]*.5];
    }
    const chest=actor.getSkin().listJoints().findIndex(j=>j.getName()==='chest');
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
