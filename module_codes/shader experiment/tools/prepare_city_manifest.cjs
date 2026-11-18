// Prepare the runtime handoff for the calibrated single-frame city map.
// This verifies explicit artist data; it does not infer planes from arbitrary art.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const project = path.resolve(__dirname, '..');
const sprites = path.join(project, 'sprites');
const source = path.join(sprites, '地图.aseprite');
const record = JSON.parse(fs.readFileSync(path.join(sprites, '地图.制作记录.json'), 'utf8'));
const hash = crypto.createHash('sha256').update(fs.readFileSync(source)).digest('hex');
if (hash !== record.source_sha256) throw new Error('Master changed. Review 地图.制作记录.json calibration and source_sha256 before exporting.');
if (String(record.canvas_size) !== '1600,960' || record.frame_count !== 1) throw new Error('Expected calibrated 1600x960 single-frame city master.');
const depthAtFoot = y => 210 * (1400 / 3) / (y - 530) - 1400;
const runtime = structuredClone(record);
runtime.schema = 'city-mesh-parallax-runtime-v1';
runtime.runtime_paper_depths = {
  sky: 1000000, clouds: 50000, far_skyline: 12000, distant_street: 6500,
  billboard_left: depthAtFoot(573), billboard_right: depthAtFoot(570),
  street_furniture: 1000, tree_left: depthAtFoot(581), tree_right: depthAtFoot(589),
  outer_street_props: depthAtFoot(598), outer_trees: depthAtFoot(598),
  player_left_reference: 0, player_right_faces_left: 0
};
runtime.runtime_implementation = {
  scene: 'res://scenes/city_map.tscn',
  slanted_wall_scene: 'res://scenes/slanted_wall_demo.tscn',
  shader: 'res://shaders/projective_mesh.gdshader',
  implementation: '16 local arbitrary-plane meshes with vertex homographies and projective UV; 13 cropped Parallax2D cards',
  plane_definition: 'normal.dot(world - point) = 0; explicit reference-image polygon',
  sampling_modes: ['shared_camera_grid_nearest', 'continuous_nearest', 'continuous_filtered_mipmap'],
  sorting: 'Authored composition order, not a general 3D depth buffer',
  characters: 'Two optional static preview cards and one separate ground shadow layer',
  limitations: ['Fixed-Z, fixed-facing camera UI', 'No automatic roof/opposite-wall reconstruction',
    'Grouped paper props share depth', 'Finite source ground constrains camera',
    'Vertex projection alone does not eliminate temporal aliasing']
};
runtime.camera_limits = {
  requested_x: [-700, 700], requested_height: [80, 420], zoom: [0.75, 3],
  note: 'Finite ground may clamp X and minimum height further; overview fits the master and limits lateral pan'
};
runtime.export_policy = {
  full_canvas: true, trim: false, scale: 1,
  environment_exclude: ['REF_players', 'REF_perspective'],
  optional_preview_layers: ['player_left_reference', 'player_right_faces_left', 'player_contact_shadows'],
  note: '29 untrimmed 1600x960 PNGs: 26 environment + 3 optional character/shadow reference layers; no merged REF_players PNG'
};
for (const asset of runtime.assets) {
  if (asset.name !== 'REF_perspective') asset.texture_path = 'res://sprites/city_map/' + asset.name + '.png';
}
const output = path.join(sprites, 'city_map');
fs.mkdirSync(output, {recursive: true});
fs.writeFileSync(path.join(output, 'manifest.json'), JSON.stringify(runtime, null, 2) + '\n');
console.log('CITY_MANIFEST: explicit calibration and master SHA256 verified.');
