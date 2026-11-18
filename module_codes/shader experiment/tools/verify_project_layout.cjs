// Validate the retained project without relying on the editor's UID cache.
const fs = require('node:fs');
const path = require('node:path');
const project = path.resolve(__dirname, '..');
const errors = [];
let resourceLinks = 0;
let documentLinks = 0;
const check = (ok, message) => { if (!ok) errors.push(message); };
for (const directory of ['scenes', 'scripts', 'shaders', 'tests', 'sprites/city_map', 'tools', 'docs']) {
  check(fs.existsSync(path.join(project, directory)), 'Missing ' + directory);
}
function inspect(directory) {
  for (const entry of fs.readdirSync(directory, {withFileTypes: true})) {
    if (['.godot', 'release'].includes(entry.name)) continue;
    const file = path.join(directory, entry.name);
    if (entry.isDirectory()) { inspect(file); continue; }
    if (!/\.(gd|gdshader|tscn|godot|cjs|ps1|cfg|json|md)$/.test(file)) continue;
    const text = fs.readFileSync(file, 'utf8');
    if (/\.(gd|gdshader|tscn|godot|json)$/.test(file)) {
      check(!text.includes('res://experiments/'), 'Unexpected archived implementation path in ' + path.relative(project, file));
    }
    for (const match of text.matchAll(/["'`](res:\/\/[^"'`\r\n]+)["'`]/g)) {
      const relative = match[1].slice(6);
      if (!/\.(tscn|gd|gdshader|png|json|tres)$/.test(relative)) continue;
      resourceLinks++;
      check(fs.existsSync(path.join(project, relative)), path.relative(project, file) + ' -> ' + match[1]);
    }
    if (file.endsWith('.md')) for (const match of text.matchAll(/\]\(([^)]+)\)/g)) {
      const target = match[1].split('#')[0];
      if (!target || /^(https?:|mailto:)/.test(target)) continue;
      documentLinks++;
      check(fs.existsSync(path.resolve(path.dirname(file), target)), path.relative(project, file) + ' -> ' + target);
    }
  }
}
inspect(project);
const config = fs.readFileSync(path.join(project, 'project.godot'), 'utf8');
check(config.includes('run/main_scene="res://scenes/city_map.tscn"'), 'Incorrect main scene');
check(!config.includes('[shader_globals]'), 'Unused global shader parameters');
check(fs.readFileSync(path.join(project, 'export_presets.cfg'), 'utf8').includes('sprites/city_map/manifest.json'), 'Manifest missing from export filter');
const shader = fs.readFileSync(path.join(project, 'shaders/projective_mesh.gdshader'), 'utf8');
check(!shader.includes('FRAGCOORD'), 'Mesh fragment unexpectedly reconstructs screen rays');
const map = fs.readFileSync(path.join(project, 'scripts/city_map.gd'), 'utf8');
check(!map.includes('change_scene_to_file'), 'Unexpected implementation-switch entry');
if (errors.length) { for (const error of errors) console.error('FAIL: ' + error); process.exitCode = 1; }
else console.log(`CITY_PROJECT_LAYOUT: ${resourceLinks} resource links and ${documentLinks} document links resolved; one mesh/parallax implementation.`);
