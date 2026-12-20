#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:globals.glsl>
layout(std140) uniform LightmapInfo {
float SkyFactor;
float BlockFactor;
float NightVisionFactor;
float DarknessScale;
float BossOverlayWorldDarkeningFactor;
float BrightnessFactor;
vec3 BlockLightTint;
vec3 SkyLightColor;
vec3 AmbientColor;
vec3 NightVisionColor;
} lightmapInfo;
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;
float get_brightness(float level) {
return level / (4.0 - 3.0 * level);
}
vec3 notGamma(vec3 color) {
float maxComponent = max(max(color.x, color.y), color.z);
float maxInverted = 1.0f - maxComponent;
float maxScaled = 1.0f - maxInverted * maxInverted * maxInverted * maxInverted;
return color * (maxScaled / maxComponent);
}
float parabolicMixFactor(float level) {
return (2.0 * level - 1.0) * (2.0 * level - 1.0);
}
void main() {
float block_level = floor(texCoord.x * 16) / 15;
float sky_level = floor(texCoord.y * 16) / 15;
float block_brightness = get_brightness(block_level) * lightmapInfo.BlockFactor;
float sky_brightness = get_brightness(sky_level) * lightmapInfo.SkyFactor;
vec3 nightVisionColor = lightmapInfo.NightVisionColor * lightmapInfo.NightVisionFactor;
vec3 color = max(lightmapInfo.AmbientColor, nightVisionColor);
color += lightmapInfo.SkyLightColor * sky_brightness;
vec3 BlockLightColor = mix(lightmapInfo.BlockLightTint, vec3(1.0), 0.9 * parabolicMixFactor(block_level));
color += BlockLightColor * block_brightness;
color = mix(color, color * vec3(0.7, 0.6, 0.6), lightmapInfo.BossOverlayWorldDarkeningFactor);
color = color - vec3(lightmapInfo.DarknessScale);
color = clamp(color, 0.0, 1.0);
vec3 notGamma = notGamma(color);
color = mix(color, notGamma, lightmapInfo.BrightnessFactor);
fragColor = vec4(color, 1.0);
ivec2 p=ivec2(gl_FragCoord.xy);
if(p.y==0 && p.x<5) {
uvec2 size=uvec2(ScreenSize);
uint b=p.x==0?(size.x&255u):p.x==1?(size.x>>8u):p.x==2?(size.y&255u):p.x==3?(size.y>>8u):197u;
fragColor.a=float(b)/255.0;
}
}
