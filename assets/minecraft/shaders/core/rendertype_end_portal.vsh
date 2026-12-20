#version 330
#extension GL_ARB_separate_shader_objects : require
#include <connected_ores:viewport.glsl>
#include <minecraft:fog.glsl>
#include <minecraft:projection.glsl>
#include <minecraft:dynamictransforms.glsl>
layout(location = 0) in vec3 Position;
layout(location = 0) out vec4 texProj0;
layout(location = 1) out float sphericalVertexDistance;
layout(location = 2) out float cylindricalVertexDistance;
void cgOriginalMain() {
gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);
texProj0 = projection_from_position(gl_Position);
sphericalVertexDistance = fog_spherical_distance(Position);
cylindricalVertexDistance = fog_cylindrical_distance(Position);
}
void main() {
cgOriginalMain();
if (cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize))) {
float scale=cgScale(ivec2(ScreenSize));
gl_Position.y=gl_Position.y*scale+gl_Position.w*(1.0-scale);
}
}
