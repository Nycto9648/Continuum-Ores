#version 460 core
#include <sodium:globals.glsl>
#define CG_SODIUM
#define CG_POST
#define CG_FRAGMENT
#include <connected_ores:viewport.glsl>
#include <connected_ores:capture.glsl>
#include <sodium:fog.glsl>
#include <sodium:chunk_material.glsl>
#include <minecraft:oit.glsl>
layout(location = 0) in vec4 v_Color;
layout(location = 1) in vec2 v_TexCoord;
layout(location = 2) in vec2 v_FragDistance;
layout(location = 3) in float v_fadeFactor;
uniform sampler2D u_BlockTex;
#ifndef OIT_ALPHA_ONLY
layout(location = 0) out vec4 fragColor;
#endif
vec4 calculateFinalColor(vec4 color) {
#ifdef OIT_ACCUMULATE
color = sampleColorForAccumulation(color);
vec4 fogColor = vec4(u_FogColor.rgb * color.a, u_FogColor.a);
#else
vec4 fogColor = u_FogColor;
#endif
#ifdef OIT_ALPHA_ONLY
float factor = 1.0;
#else
float factor = v_fadeFactor;
#endif
return _linearFog(color, v_FragDistance, fogColor, u_EnvironmentFog, u_RenderFog, factor);
}
vec4 sampleNearest(sampler2D source, vec2 uv, vec2 pixelSize, vec2 du, vec2 dv, vec2 texelScreenSize) {
vec2 uvTexelCoords = uv / pixelSize;
vec2 texelCenter = round(uvTexelCoords) - 0.5f;
vec2 texelOffset = uvTexelCoords - texelCenter;
texelOffset = (texelOffset - 0.5f) * pixelSize / texelScreenSize + 0.5f;
texelOffset = clamp(texelOffset, 0.0f, 1.0f);
uv = (texelCenter + texelOffset) * pixelSize;
return textureGrad(source, uv, du, dv);
}
vec4 sampleNearest(sampler2D source, vec2 uv, vec2 pixelSize) {
vec2 du = dFdx(uv);
vec2 dv = dFdy(uv);
vec2 texelScreenSize = sqrt(du * du + dv * dv);
return sampleNearest(source, uv, pixelSize, du, dv, texelScreenSize);
}
vec4 sampleRGSS(sampler2D source, vec2 uv, vec2 pixelSize) {
vec2 du = dFdx(uv);
vec2 dv = dFdy(uv);
vec2 texelScreenSize = sqrt(du * du + dv * dv);
float maxTexelSize = max(texelScreenSize.x, texelScreenSize.y);
float minPixelSize = min(pixelSize.x, pixelSize.y);
float transitionStart = minPixelSize * 1.0;
float transitionEnd = minPixelSize * 2.0;
float blendFactor = smoothstep(transitionStart, transitionEnd, maxTexelSize);
float duLength = length(du);
float dvLength = length(dv);
float minDerivative = min(duLength, dvLength);
float maxDerivative = max(duLength, dvLength);
float effectiveDerivative = sqrt(minDerivative * maxDerivative);
float mipLevelExact = max(0.0, log2(effectiveDerivative / minPixelSize));
const vec2 offsets[4] = vec2[](
vec2(0.125, 0.375),
vec2(-0.125, -0.375),
vec2(0.375, -0.125),
vec2(-0.375, 0.125)
);
vec4 rgssColor = vec4(0.0);
for (int i = 0; i < 4; ++i) {
vec2 sampleUV = uv + offsets[i] * pixelSize;
rgssColor += textureLod(source, sampleUV, mipLevelExact);
}
rgssColor *= 0.25;
vec4 nearestColor = sampleNearest(source, uv, pixelSize, du, dv, texelScreenSize);
return mix(nearestColor, rgssColor, blendFactor);
}
layout(location = 10) flat in int cgKind;
layout(location = 11) flat in int cgId;
layout(location = 12) in vec3 cgPosition;
layout(location = 13) flat in ivec3 cgCell;
layout(location = 15) flat in vec3 cgFallback;
vec4 cgEncode(float value) {
uint b = floatBitsToUint(value);
return vec4(uvec4(b, b >> 8u, b >> 16u, b >> 24u) & uvec4(255u)) / 255.0;
}
layout(location=14) flat in vec3 cgOffset;
layout(location=28) flat in vec2 cgDimensions;
void main() {
cgCaptureSize=cgDimensions;
if (cgKind == 1 || cgKind == 2) {
#ifdef OIT_ALPHA_ONLY
discard;
#else
if (cgKind == 1) {
fragColor = vec4(cgEncodeId(cgId), clamp(dot(v_Color.rgb,vec3(0.2126,0.7152,0.0722)),0.0,1.0));
} else {
int p = int(gl_FragCoord.x);
if (p < 16) fragColor = cgEncode(u_ModelViewMatrix[p / 4][p % 4]);
else if (p < 32) fragColor = cgEncode(u_ProjectionMatrix[(p-16) / 4][(p-16) % 4]);
else if (p < 35) fragColor = cgEncode(cgOffset[p-32]);
else if(p == CG_SIGNATURE_PIXEL) fragColor = vec4(vec3(CG_SIGNATURE),255.0)/255.0;
else if(p < 40) fragColor = cgEncode(u_FogColor[p-36]);
else if(p == 40) fragColor = cgEncode(u_EnvironmentFog.x);
else if(p == 41) fragColor = cgEncode(u_EnvironmentFog.y);
else if(p == 42) fragColor = cgEncode(u_RenderFog.x);
else fragColor = cgEncode(u_RenderFog.y);
}
return;
#endif
}
if(cgPerspective(u_ProjectionMatrix) && cgEnabled(ivec2(CG_CAPTURE_SIZE)) && gl_FragCoord.y < float(cgRows(ivec2(CG_CAPTURE_SIZE)))) discard;
if(cgKind == 3 && cgPerspective(u_ProjectionMatrix) && cgEnabled(ivec2(CG_CAPTURE_SIZE)) && cgCellInBounds(cgCell)) discard;
vec4 color;
if(cgKind == 3) {
vec3 normal=abs(cross(dFdx(cgPosition),dFdy(cgPosition)));
int axis=normal.x>normal.y ? (normal.x>normal.z?0:2) : (normal.y>normal.z?1:2);
vec3 local=fract(cgPosition);
bool edge=false;
for(int d=0;d<3;d++) if(d!=axis && (local[d]<0.0625 || local[d]>=0.9375)) edge=true;
color=vec4(cgFallback,edge?1.0:(cgId==1?0.10:(cgId==18?0.50:0.24)))*v_Color;
} else {
color = (u_UseRGSS ? sampleRGSS(u_BlockTex,v_TexCoord,u_TexelSize) : sampleNearest(u_BlockTex,v_TexCoord,u_TexelSize))*v_Color;
}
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
