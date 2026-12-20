#version 330
#extension GL_ARB_separate_shader_objects : require
#include <connected_ores:viewport.glsl>
#include <connected_ores:capture.glsl>
#include <minecraft:fog.glsl>
#include <minecraft:globals.glsl>
#include <minecraft:projection.glsl>
#include <minecraft:sample_lightmap.glsl>
#include <minecraft:terrainglobals.glsl>
#ifndef MULTIDRAW_TERRAIN
#include <minecraft:chunksection.glsl>
#endif
layout(location = 0) in vec3 Position;
layout(location = 1) in vec4 Color;
layout(location = 2) in vec2 UV0;
layout(location = 3) in ivec2 UV2;
#ifdef MULTIDRAW_TERRAIN
layout(location = 4) in ivec3 ChunkPosition;
layout(location = 5) in float ChunkVisibility;
#endif
#ifndef OIT_ALPHA_ONLY
uniform sampler2D Sampler2;
#endif
layout(location = 0) out float sphericalVertexDistance;
layout(location = 1) out float cylindricalVertexDistance;
layout(location = 2) out vec4 vertexColor;
layout(location = 3) out vec2 texCoord0;
layout(location = 4) out float chunkVisibility;
uniform sampler2D Sampler0;
layout(location = 5) flat out int cgKind;
layout(location = 6) flat out int cgId;
layout(location = 7) out vec3 cgPosition;
layout(location = 8) flat out ivec3 cgCell;
layout(location = 9) flat out vec3 cgFallback;
void cgOriginalMain() {
vec3 pos = Position + (ChunkPosition - CameraBlockPos) + CameraOffset;
gl_Position = ProjMat * ModelViewMat * vec4(pos, 1.0);
sphericalVertexDistance = fog_spherical_distance(pos);
cylindricalVertexDistance = fog_cylindrical_distance(pos);
#ifndef OIT_ALPHA_ONLY
vertexColor = Color * sample_lightmap(Sampler2, UV2);
#else
vertexColor = Color;
#endif
texCoord0 = UV0;
const float chunkFullyVisibleRange = 16.0;
float dist = length(pos);
chunkVisibility = mix(1.0, ChunkVisibility, clamp((dist - chunkFullyVisibleRange) / chunkFullyVisibleRange, 0.0, 1.0));
int cgFace=0;
cgKind=cgReadMarker(Sampler0,UV0,cgId,cgFace,cgFallback);
cgPosition=vec3(0.0);cgCell=ivec3(0);
if (cgKind == 1 || cgKind == 3)
cgCell = ivec3(floor(Position)) + ChunkPosition - CameraBlockPos + ivec3(CG_GRID_HALF);
if (cgKind == 3) cgPosition = Position;
if (cgKind == 1 || cgKind == 2) {
if (!cgPerspective(ProjMat) || !cgEnabled(ivec2(ScreenSize))) {
gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
return;
}
ivec3 cell = cgCell;
vec2 corner = step(vec2(0.5), fract(Position.xy));
if (cgKind == 1) {
int face=cgFace;
vec2 local=face<2?fract(Position.zy):(face<4?fract(Position.xz):fract(Position.xy));
corner=step(vec2(0.5),local);
if(face==1 || face==4) corner.x=1.0-corner.x;
if(face==3) corner.y=1.0-corner.y;
vec2 pixel = vec2(cgCellAddress(cell, int(ScreenSize.x))) + corner;
float brightness=clamp(dot(vertexColor.rgb,vec3(0.2126,0.7152,0.0722)),0.0,1.0);
gl_Position = vec4(pixel / ScreenSize * 2.0 - 1.0, 0.9990+0.0009*brightness, 1.0);
if (!cgCellInBounds(cell))
gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
} else {
vec2 pixel = vec2(corner.x * float(CG_METADATA_WIDTH), corner.y);
gl_Position = vec4(pixel / ScreenSize * 2.0 - 1.0, 0.99999, 1.0);
}
}
}
void main() {
cgOriginalMain();
if(cgKind==3 && cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize)) && cgCellInBounds(cgCell)) {
gl_Position=vec4(2.0,2.0,2.0,1.0);return;
}
if (cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize)) && cgKind != 1 && cgKind != 2) {
float scale=cgScale(ivec2(ScreenSize));
gl_Position.y=gl_Position.y*scale+gl_Position.w*(1.0-scale);
}
}
