// No dependencies: validates the exported PNG pixels against the Aseprite cels.
const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');
const crypto = require('node:crypto');
const project = path.resolve(__dirname, '..');
const spriteDir = path.join(project, 'sprites');
const exportDir = path.join(spriteDir, 'city_map');
function assert(test, message) { if (!test) throw new Error(message); }
function png(file) {
  const b=fs.readFileSync(file); const idat=[]; let p=8, width, height, channels, palette, alpha;
  assert(b.subarray(1,4).toString()==='PNG','PNG signature: '+file);
  while(p<b.length) { const n=b.readUInt32BE(p), type=b.toString('ascii',p+4,p+8), d=b.subarray(p+8,p+8+n);
    if(type==='IHDR') { width=d.readUInt32BE(0);height=d.readUInt32BE(4);assert(d[8]===8&&d[12]===0,'Expected non-interlaced 8-bit PNG');channels=({0:1,2:3,3:1,4:2,6:4})[d[9]]; }
    if(type==='PLTE') palette=d;if(type==='tRNS') alpha=d;if(type==='IDAT')idat.push(d);p+=12+n;
  }
  const raw=zlib.inflateSync(Buffer.concat(idat)),stride=width*channels,unfiltered=Buffer.alloc(height*stride),rgba=Buffer.alloc(width*height*4);
  const paeth=(a,b,c)=>{const p=a+b-c,pa=Math.abs(p-a),pb=Math.abs(p-b),pc=Math.abs(p-c);return pa<=pb&&pa<=pc?a:pb<=pc?b:c;};
  for(let y=0;y<height;y++){const f=raw[y*(stride+1)],offset=y*stride;for(let x=0;x<stride;x++){const a=x>=channels?unfiltered[offset+x-channels]:0,b=y?unfiltered[offset+x-stride]:0,c=y&&x>=channels?unfiltered[offset+x-stride-channels]:0;const predictor=[0,a,b,Math.floor((a+b)/2),paeth(a,b,c)][f];unfiltered[offset+x]=(raw[y*(stride+1)+x+1]+predictor)&255;}}
  for(let i=0;i<width*height;i++){const a=i*channels,o=i*4;if(palette){const k=unfiltered[a];rgba[o]=palette[k*3];rgba[o+1]=palette[k*3+1];rgba[o+2]=palette[k*3+2];rgba[o+3]=alpha&&k<alpha.length?alpha[k]:255;}else if(channels===4)unfiltered.copy(rgba,o,a,a+4);else if(channels===3){unfiltered.copy(rgba,o,a,a+3);rgba[o+3]=255;}else{rgba[o]=rgba[o+1]=rgba[o+2]=unfiltered[a];rgba[o+3]=channels===2?unfiltered[a+1]:255;}}
  return {width,height,rgba};
}
const sourceFile=path.join(spriteDir,'地图.aseprite'),source=fs.readFileSync(sourceFile),manifest=JSON.parse(fs.readFileSync(path.join(exportDir,'manifest.json'),'utf8'));
assert(crypto.createHash('sha256').update(source).digest('hex')===manifest.source_sha256,'Master changed: re-export and update calibration first');
const layers=[],stack=[]; let p=144;
for(let i=0;i<(source.readUInt32LE(140)||source.readUInt16LE(134));i++){
  const len=source.readUInt32LE(p),type=source.readUInt16LE(p+4),d=source.subarray(p+6,p+len);
  if(type===0x2004){const depth=d.readUInt16LE(4),name=d.subarray(18,18+d.readUInt16LE(16)).toString('utf8'),group=d.readUInt16LE(2)===1;stack.length=depth;layers.push({name,group,source_layer:[...stack,name].join('/')});if(group)stack[depth]=name;}
  if(type===0x2005){const l=layers[d.readUInt16LE(0)],t=d.readUInt16LE(7);assert(t===0||t===2,'Static RGBA cels only');l.x=d.readInt16LE(2);l.y=d.readInt16LE(4);l.w=d.readUInt16LE(16);l.h=d.readUInt16LE(18);l.pixels=t===2?zlib.inflateSync(d.subarray(20)):d.subarray(20);}
  p+=len;
}
let count=0;
for(const asset of manifest.assets){
  if(asset.name==='REF_perspective')continue;
  const l=layers.find(l=>l.source_layer===asset.source_layer);assert(l&&l.pixels,'Source layer exists: '+asset.name);
  const image=png(path.join(exportDir,asset.name+'.png'));assert(image.width===1600&&image.height===960,'Untrimmed export: '+asset.name);
  for(let y=0;y<960;y++)for(let x=0;x<1600;x++){const o=(y*1600+x)*4,inCel=x>=l.x&&y>=l.y&&x<l.x+l.w&&y<l.y+l.h,k=((y-l.y)*l.w+x-l.x)*4,a=inCel?l.pixels[k+3]:0;assert(a===image.rgba[o+3],'Alpha mismatch: '+asset.name+' '+x+','+y);if(a)for(let c=0;c<3;c++)assert(l.pixels[k+c]===image.rgba[o+c],'Color mismatch: '+asset.name+' '+x+','+y);}
  count++;
}
assert(count===29,'Expected 29 exported layers');
console.log('CITY_EXPORT_TESTS: 29 untrimmed PNGs match every source cel pixel; master SHA256 matches manifest.');
// Optional actual GPU reference comparisons. Small edge differences are expected
// from nearest-neighbour sampling of rounded side-plane coordinates.
const captureDir=process.argv[2];
if(captureDir){
 for(const [name,flat] of [['reference','flat_reference'],['overview','flat_overview']]){
  const a=png(path.join(captureDir,name+'.png')),b=png(path.join(captureDir,flat+'.png'));let mismatch=0,error=0;
  assert(a.width===b.width&&a.height===b.height,'Screenshot dimensions');
  for(let i=0;i<a.width*a.height;i++){let max=0;for(let c=0;c<3;c++){const d=Math.abs(a.rgba[i*4+c]-b.rgba[i*4+c]);max=Math.max(max,d);error+=d;}if(max>3)mismatch++;}
  const ratio=mismatch/(a.width*a.height),mae=error/(a.width*a.height*3);
  assert(ratio<0.035,'Reference composition differs too much: '+name+' '+ratio);
  console.log(`CITY_GPU_REFERENCE: ${name} changed_pixels=${(ratio*100).toFixed(3)}% mean_channel_error=${mae.toFixed(4)}`);
 }
}
