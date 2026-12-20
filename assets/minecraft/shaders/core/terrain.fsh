#version 330
#extension GL_ARB_separate_shader_objects : require
#include <connected_ores:viewport.glsl>
#include <connected_ores:capture.glsl>
#include <minecraft:fog.glsl>
#include <minecraft:globals.glsl>
#include <minecraft:projection.glsl>
#include <minecraft:texture_sampling.glsl>
#include <minecraft:oit.glsl>
#include <minecraft:terrainglobals.glsl>
#ifndef MULTIDRAW_TERRAIN
#include <minecraft:chunksection.glsl>
#endif
uniform sampler2D Sampler0;
layout(location = 0) in float sphericalVertexDistance;
layout(location = 1) in float cylindricalVertexDistance;
layout(location = 2) in vec4 vertexColor;
layout(location = 3) in vec2 texCoord0;
layout(location = 4) in float chunkVisibility;
#ifndef OIT_ALPHA_ONLY
layout(location = 0) out vec4 fragColor;
#endif
vec4 calculateFinalColor(vec4 color) {
#ifdef OIT_ACCUMULATE
color = sampleColorForAccumulation(color);
vec4 fogColor = vec4(FogColor.rgb * color.a, FogColor.a);
#else
vec4 fogColor = FogColor;
#endif
return apply_fog(color, sphericalVertexDistance, cylindricalVertexDistance, FogEnvironmentalStart, FogEnvironmentalEnd, FogRenderDistanceStart, FogRenderDistanceEnd, fogColor);
}
layout(location = 5) flat in int cgKind;
layout(location = 6) flat in int cgId;
layout(location = 7) in vec3 cgPosition;
layout(location = 8) flat in ivec3 cgCell;
layout(location = 9) flat in vec3 cgFallback;
vec4 cgEncode(float value) {
uint b = floatBitsToUint(value);
return vec4(uvec4(b, b >> 8u, b >> 16u, b >> 24u) & uvec4(255u)) / 255.0;
}
void main() {
if (cgKind == 1 || cgKind == 2) {
#ifdef OIT_ALPHA_ONLY
discard;
#else
if (cgKind == 1) {
fragColor = vec4(cgEncodeId(cgId), clamp(dot(vertexColor.rgb,vec3(0.2126,0.7152,0.0722)),0.0,1.0));
} else {
int p = int(gl_FragCoord.x);
if (p < 16) fragColor = cgEncode(ModelViewMat[p / 4][p % 4]);
else if (p < 32) fragColor = cgEncode(ProjMat[(p-16) / 4][(p-16) % 4]);
else if (p < 35) fragColor = cgEncode(CameraOffset[p-32]);
else if(p == CG_SIGNATURE_PIXEL) fragColor = vec4(vec3(CG_SIGNATURE),255.0)/255.0;
else if(p < 40) fragColor = cgEncode(FogColor[p-36]);
else if(p == 40) fragColor = cgEncode(FogEnvironmentalStart);
else if(p == 41) fragColor = cgEncode(FogEnvironmentalEnd);
else if(p == 42) fragColor = cgEncode(FogRenderDistanceStart);
else fragColor = cgEncode(FogRenderDistanceEnd);
}
return;
#endif
}
if(cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize)) && gl_FragCoord.y < float(cgRows(ivec2(ScreenSize)))) discard;
if(cgKind == 3 && cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize)) && cgCellInBounds(cgCell)) discard;
vec4 color;
if(cgKind == 3) {
vec3 normal=abs(cross(dFdx(cgPosition),dFdy(cgPosition)));
int axis=normal.x>normal.y ? (normal.x>normal.z?0:2) : (normal.y>normal.z?1:2);
vec3 local=fract(cgPosition);
bool edge=false;
for(int d=0;d<3;d++) if(d!=axis && (local[d]<0.0625 || local[d]>=0.9375)) edge=true;
color=vec4(cgFallback,edge?1.0:(cgId==1?0.10:(cgId==18?0.50:0.24)))*vertexColor;
} else {
color = (UseRgss == 1 ? sampleRGSS(Sampler0, texCoord0, 1.0f / TextureSize) : sampleNearest(Sampler0, texCoord0, 1.0f / TextureSize)) * vertexColor;
}
#ifndef OIT_ALPHA_ONLY
color = mix(FogColor * vec4(1, 1, 1, color.a), color, chunkVisibility);
#endif
#ifdef ALPHA_CUTOUT
if (color.a < ALPHA_CUTOUT) {
discard;
}
#endif
#ifdef OIT_ALPHA_ONLY
executeAlphaOnlyPhase(gl_FragCoord.z, color.a);
#else
fragColor = calculateFinalColor(color);
#endif
}
