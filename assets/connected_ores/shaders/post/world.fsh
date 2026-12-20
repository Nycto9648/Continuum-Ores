#version 330
#extension GL_ARB_separate_shader_objects : require
#define CG_POST
#define CG_WORLD
uniform sampler2D InSampler;
#define CG_FRAME_SIZE textureSize(InSampler,0)
#include <connected_ores:viewport.glsl>
#include <connected_ores:capture.glsl>
uniform sampler2D DepthSampler;
uniform sampler2D ArtSampler;
uniform sampler2D BorderSampler;
uniform sampler2D EmissiveSampler;
uniform sampler2D OccupancySampler;
layout(location=0) in vec2 texCoord;
layout(location=1) flat in int cgValid;
layout(location=2) flat in mat4 inverseMV;
layout(location=6) flat in mat4 inverseProj;
layout(location=10) flat in vec3 origin;
layout(location=11) flat in vec4 fogColor;
layout(location=12) flat in vec4 fogDistances;
layout(location=13) flat in vec4 cgProjectionEye;
layout(location=14) flat in vec3 cgBoundsMin;
layout(location=15) flat in vec3 cgBoundsMax;
layout(location=16) noperspective in vec4 cgRay;
layout(location=17) noperspective in vec4 cgViewBase;
layout(location=18) flat in vec4 cgScreenBounds;
layout(location=0) out vec4 fragColor;
ivec2 address(ivec3 cell) {
return cgCellAddress(cell,textureSize(InSampler,0).x);
}
int cgBlockType(ivec3 cell) {
if(!cgCellInBounds(cell)) return 0;
ivec2 p=address(cell);
if(texelFetch(DepthSampler,p,0).r<CG_CAPTURE_DEPTH_MIN) return 0;
return cgDecodeCell(texelFetch(InSampler,p,0).rgb);
}
bool border(ivec3 cell,int id,vec3 hit,int axis) {
ivec3 cornerOffset=ivec3(0);int cornerAxes=0;
for(int d=0;d<3;d++) {
if(d==axis) continue;
float u=clamp(hit[d]-float(cell[d]),0.0,1.0);
int side=u<0.0625 ? -1 : (u>=0.9375 ? 1 : 0);
if(side!=0) {
ivec3 offset=ivec3(0);offset[d]=side;
if(cgBlockType(cell+offset)!=id) return true;
cornerOffset[d]=side;cornerAxes++;
}
}
return cornerAxes==2 && cgBlockType(cell+cornerOffset)!=id;
}
int cgBrickMaterial(ivec3 cell) {
if(!cgCellInBounds(cell)) return CG_MIXED_ID;
ivec3 brick=cell/CG_BRICK_SIZE;
vec4 summary=texelFetch(OccupancySampler,ivec2(brick.x,brick.y+CG_BRICKS*brick.z),0);
return summary.a>0.25 && summary.a<0.75 ? CG_MIXED_ID : cgRawId(summary.rgb);
}
float ramp(float value,float low,float high) {return clamp((value-low)/max(high-low,0.0001),0.0,1.0);}
void main() {
ivec2 size=textureSize(InSampler,0);
if(!cgEnabled(size)) {fragColor=texture(InSampler,texCoord);return;}
float band=float(cgRows(size))/float(size.y);
vec2 sceneUV=vec2(texCoord.x,clamp(band+texCoord.y*(1.0-band),band+0.5/float(size.y),1.0-0.5/float(size.y)));
vec4 background=texture(InSampler,sceneUV);
fragColor=background;
if(cgValid==0) return;
if(any(lessThan(texCoord,cgScreenBounds.xy)) || any(greaterThan(texCoord,cgScreenBounds.zw))) return;
vec3 direction=normalize(cgRay.xyz/cgRay.w);
float boxNear=0.0,boxFar=10000.0;
for(int axis=0;axis<3;axis++) {
if(abs(direction[axis])<1e-8) {
if(origin[axis]<cgBoundsMin[axis] || origin[axis]>cgBoundsMax[axis]) return;
} else {
float a=(cgBoundsMin[axis]-origin[axis])/direction[axis];
float b=(cgBoundsMax[axis]-origin[axis])/direction[axis];
boxNear=max(boxNear,min(a,b));boxFar=min(boxFar,max(a,b));
}
}
if(boxFar<boxNear) return;
float limitDistance=boxFar+0.001;
ivec2 scenePixel=clamp(ivec2(sceneUV*vec2(size)),ivec2(0),size-1);
float handDepth=texelFetch(DepthSampler,scenePixel,0).r;
if(handDepth<=0.0000001 || handDepth>=1.0) return;
float depth=texture(DepthSampler,sceneUV).r;
if(!(depth>0.0000001 && depth<1.0)) return;
{
#ifndef RENDERPEARL_DEPTH_IS_ZERO_TO_ONE
depth=depth*2.0-1.0;
#endif
vec4 opaqueView=cgViewBase+inverseProj[2]*depth;
limitDistance=min(limitDistance,length(opaqueView.xyz/opaqueView.w-cgProjectionEye.xyz));
}
ivec3 cell=ivec3(floor(origin));
ivec3 stepDir=ivec3(sign(direction));
vec3 delta=1.0/max(abs(direction),vec3(0.000001));
vec3 next=mix(fract(origin),1.0-fract(origin),greaterThan(direction,vec3(0.0)))*delta;
int previous=cgBlockType(cell);
if(cgOpaqueMaterial(previous)) return;
bool startedInside=previous!=0;
int skipModes=int(cgProjectionEye.w);
vec3 rgb=vec3(0.0);float transmission=1.0;
ivec3 cachedBrick=ivec3(-1);
int cachedMaterial=CG_MIXED_ID;
for(int iteration=0;iteration<3*CG_GRID_SIZE;iteration++) {
ivec3 oldCell=cell;
vec3 crossing=next;
bool skipUniform=false;
bool maySkip=previous==0?(skipModes&1)!=0:(skipModes&2)!=0;
if(maySkip) {
ivec3 brick=cell/CG_BRICK_SIZE;
if(any(notEqual(brick,cachedBrick))) {
cachedMaterial=cgBrickMaterial(cell);cachedBrick=brick;
}
skipUniform=cachedMaterial==previous && all(greaterThan(abs(direction),vec3(0.000001)));
}
if(skipUniform) {
ivec3 remaining=ivec3(0);
for(int d=0;d<3;d++) remaining[d]=stepDir[d]>0 ? 3-cell[d]%4 : cell[d]%4;
for(int i=0;i<3;i++) for(int d=0;d<3;d++)
if(i<remaining[d]) crossing[d]+=delta[d];
}
int axis=crossing.x<crossing.y ? (crossing.x<crossing.z?0:2):(crossing.y<crossing.z?1:2);
float distance=crossing[axis];
#ifdef CG_HAS_OPAQUE_MATERIALS
if(distance>limitDistance+0.002) break;
#else
if(distance>=limitDistance-0.0005) break;
#endif
if(skipUniform) {
for(int d=0;d<3;d++) {
if(d==axis) continue;
for(int i=0;i<4;i++) {
if(next[d]>distance || (next[d]==distance && d<axis)) break;
next[d]+=delta[d];cell[d]+=stepDir[d];
}
}
int base=(oldCell[axis]/4)*4;
cell[axis]=stepDir[axis]>0 ? base+4 : base-1;
next[axis]=crossing[axis]+delta[axis];
oldCell=cell;oldCell[axis]-=stepDir[axis];
} else {
next[axis]+=delta[axis];cell[axis]+=stepDir[axis];
}
if(!cgCellInBounds(cell)) break;
int id=cgBlockType(cell);
#ifdef CG_HAS_OPAQUE_MATERIALS
if(distance>=limitDistance-0.0005 && !cgOpaqueMaterial(id)) break;
#endif
bool exitSurface=startedInside && id==0 && previous!=0;
if((id!=0 && id!=previous) || exitSurface) {
ivec3 surfaceCell=exitSurface?oldCell:cell;
int surfaceId=exitSurface?previous:id;
vec3 hit=origin+direction*distance;
vec3 local=clamp(hit-vec3(surfaceCell),0.0,1.0);
vec2 uv=axis==0?local.zy:(axis==1?local.xz:local.xy);
if(axis!=1) uv.y=1.0-uv.y;
if((axis==0 && stepDir.x<0) || (axis==2 && stepDir.z>0)) uv.x=1.0-uv.x;
ivec2 artPixel=ivec2(clamp(floor(uv*16.0),vec2(0.0),vec2(15.0)));
bool edge=border(surfaceCell,surfaceId,hit,axis);
ivec2 pixel=cgArtAddress(surfaceId,artPixel);
int surfaceFlags=cgMaterialFlags(surfaceId);
if((surfaceFlags&1)!=0 && abs(distance-limitDistance)>max(0.002,limitDistance*0.00002)) break;
vec4 surface= edge ? texelFetch(BorderSampler,pixel,0) : texelFetch(ArtSampler,pixel,0);
float centerEmission=((surfaceFlags&8)!=0) ? texelFetch(EmissiveSampler,pixel,0).g : 0.0;
float alpha=surface.a;
float shade=axis==1 ? (stepDir[axis]<0?1.0:0.55):(axis==0?0.78:0.9);
float light=texelFetch(InSampler,address(surfaceCell),0).a;
vec3 color=surface.rgb*shade*light;
vec3 displacement=hit-origin;
float cylindrical=max(abs(displacement.y),length(displacement.xz));
float fog=max(ramp(distance,fogDistances.x,fogDistances.y),ramp(cylindrical,fogDistances.z,fogDistances.w));
color=mix(color,fogColor.rgb,fog*fogColor.a);
float emission=0.0;
if(edge) {
if(((surfaceFlags&2)!=0)) emission=1.0;
else if(((surfaceFlags&4)!=0)) emission=texelFetch(EmissiveSampler,pixel,0).r;
}
if(!edge) emission=centerEmission;
color=mix(color,mix(surface.rgb,fogColor.rgb,fog*fogColor.a),emission);
#ifdef CG_HAS_OPAQUE_MATERIALS
if(((surfaceFlags&1)!=0)) {
vec3 centerArt=texelFetch(ArtSampler,pixel,0).rgb;
vec3 litCenter=mix(background.rgb,mix(centerArt,fogColor.rgb,fog*fogColor.a),centerEmission);
if(!edge) {
rgb+=transmission*litCenter;transmission=0.0;break;
}
float fogAmount=clamp(fog*fogColor.a,0.0,1.0);
vec3 baseArt=texelFetch(ArtSampler,pixel,0).rgb;
vec3 unfogged=max(background.rgb-fogColor.rgb*fogAmount,vec3(0.0));
float remaining=1.0-fogAmount;
vec3 modulation=vec3(0.0);
if(remaining>0.0001) {
unfogged/=remaining;
float baseLuma=dot(baseArt,vec3(0.2126,0.7152,0.0722));
float fallback=baseLuma>0.00392157
? dot(unfogged,vec3(0.2126,0.7152,0.0722))/baseLuma
: shade*light;
for(int channel=0;channel<3;channel++)
modulation[channel]=baseArt[channel]>0.00392157
? unfogged[channel]/baseArt[channel] : fallback;
modulation=clamp(modulation,vec3(0.0),vec3(1.0));
}
color=mix(surface.rgb*modulation,fogColor.rgb,fogAmount);
color=mix(color,mix(surface.rgb,fogColor.rgb,fogAmount),emission);
rgb+=transmission*(color*alpha+litCenter*(1.0-alpha));
transmission=0.0;break;
}
#endif
rgb+=transmission*color*alpha;transmission*=1.0-alpha;
if(transmission<0.001) break;
}
previous=id;
}
fragColor=vec4(rgb+background.rgb*transmission,background.a);
}
