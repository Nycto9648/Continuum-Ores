#version 330
#extension GL_ARB_separate_shader_objects : require
#include <connected_ores:viewport.glsl>
#include <minecraft:globals.glsl>
#include <minecraft:dynamictransforms.glsl>
#include <minecraft:projection.glsl>
layout(location = 0) in vec3 Position;
layout(location = 1) in vec4 Color;
layout(location = 2) in float LineWidth;
layout(location = 0) out vec4 vertexColor;
void cgOriginalMain() {
gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);
vertexColor = Color;
gl_PointSize = LineWidth;
}
void main() {
cgOriginalMain();
if (cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize))) {
float scale=cgScale(ivec2(ScreenSize));
gl_Position.y=gl_Position.y*scale+gl_Position.w*(1.0-scale);
}
}
