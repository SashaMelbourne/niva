// Install the retargeted clips in the model. The game needs no BVH parser.
import {createRequire} from 'node:module';
import {readFileSync} from 'node:fs';
const resolve = createRequire(process.cwd() + '/build/driver/package.json');
const {NodeIO, PropertyType} = resolve('@gltf-transform/core');
const {prune} = resolve('@gltf-transform/functions');
const io = new NodeIO();
const file = 'assets/models/Driver.glb';
const doc = await io.read(file);
const root = doc.getRoot();
const nodes = new Map(root.listNodes().map(node => [node.getName(), node]));
const clips = JSON.parse(readFileSync('build/walk/clips.json', 'utf8'));
const buffer = root.listBuffers()[0];
const attr = (type, keys) => doc.createAccessor().setBuffer(buffer)
    .setType(type).setArray(new Float32Array(keys.flat()));

for (const [name, clip] of Object.entries(clips)) {
    const animation = root.listAnimations().find(a => a.getName() === name);
    for (const channel of animation.listChannels()) channel.dispose();
    for (const sampler of animation.listSamplers()) sampler.dispose();
    const times = attr('SCALAR', clip.hips.map((_, i) => i/30));
    function add(bone, path, keys) {
        if (!nodes.has(bone) || keys.length !== clip.hips.length) throw Error(bone);
        const output = attr(path === 'rotation' ? 'VEC4' : 'VEC3', keys);
        const sampler = doc.createAnimationSampler().setInput(times).setOutput(output);
        animation.addSampler(sampler).addChannel(doc.createAnimationChannel()
            .setSampler(sampler).setTargetNode(nodes.get(bone)).setTargetPath(path));
    }
    add('hips', 'translation', clip.hips);
    for (const [bone, keys] of Object.entries(clip.rotations)) add(bone, 'rotation', keys);
}
// The driver's shader uses TEXCOORD_1 even though no glTF texture uses it.
await doc.transform(prune({propertyTypes: [PropertyType.ACCESSOR], keepAttributes: true}));
await io.write(file, doc);
