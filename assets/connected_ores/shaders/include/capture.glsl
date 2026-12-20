#ifndef CONNECTED_GLASS_CAPTURE
#define CONNECTED_GLASS_CAPTURE
const int CG_ENCODING_VERSION=2;
const int CG_MATERIAL_COUNT=14;
const int CG_ART_COLUMNS=4;
const int CG_MIXED_ID=16777215;
const int CG_TAG_FACE_BASE=220;
const int CG_METADATA_WIDTH=44;
const int CG_SIGNATURE_PIXEL=35;
const ivec3 CG_SIGNATURE=ivec3(73,181,229);
const float CG_CAPTURE_DEPTH_MIN=0.99;
#define CG_HAS_OPAQUE_MATERIALS
vec3 cgEncodeId(int id) {return vec3(id&255,(id>>8)&255,(id>>16)&255)/255.0;}
int cgRawId(vec3 rgb) {ivec3 b=ivec3(round(rgb*255.0));return b.r|(b.g<<8)|(b.b<<16);}
int cgDecodeCell(vec3 rgb) {int id=cgRawId(rgb);return id>=1 && id<=CG_MATERIAL_COUNT ? id : 0;}
ivec2 cgArtAddress(int id,ivec2 pixel) {int i=id-1;return ivec2(i%CG_ART_COLUMNS,i/CG_ART_COLUMNS)*16+pixel;}
int cgReadMarker(sampler2D atlas,vec2 uv,out int id,out int face,out vec3 fallback) {
id=0;face=0;fallback=vec3(1.0);
ivec2 p=ivec2(floor(uv*vec2(textureSize(atlas,0))));
ivec4 payload=ivec4(round(texelFetch(atlas,p,0)*255.0));
int raw=payload.r|(payload.g<<8)|(payload.b<<16);
if(payload.a!=255 || !((raw>=1 && raw<=CG_MATERIAL_COUNT) || raw==16777215)) return 0;
ivec2 size=textureSize(atlas,0);
if(p.y+4>=size.y) return 0;
ivec4 signature=ivec4(round(texelFetch(atlas,p+ivec2(0,1),0)*255.0));
if(any(notEqual(signature,ivec4(73,181,229,255)))) return 0;
ivec4 tag=ivec4(round(texelFetch(atlas,p+ivec2(0,4),0)*255.0));
if(tag.r!=73 || tag.b!=91 || tag.a!=255) return 0;
if(raw==16777215 && tag.g==227) return 2;
if(raw<1 || raw>CG_MATERIAL_COUNT) return 0;
id=raw;
if(tag.g>=220 && tag.g<226) {face=tag.g-220;return 1;}
if(tag.g==226) {fallback=texelFetch(atlas,p+ivec2(0,3),0).rgb;return 3;}
id=0;return 0;
}
bool cgCellInBounds(ivec3 cell) {
int grid=cgActiveGrid(ivec2(CG_FRAME_SIZE));int offset=(CG_GRID_SIZE-grid)/2;
return all(greaterThanEqual(cell,ivec3(offset))) && all(lessThan(cell,ivec3(offset+grid)));
}
int cgCellIndex(ivec3 cell) {
int grid=cgActiveGrid(ivec2(CG_FRAME_SIZE));cell-=ivec3((CG_GRID_SIZE-grid)/2);
return cell.x+grid*(cell.y+grid*cell.z);
}
ivec2 cgCellAddress(ivec3 cell,int width) {int index=cgCellIndex(cell);return ivec2(index%width,1+index/width);}
#ifdef CG_WORLD
uniform sampler2D MaterialSampler;
int cgMaterialFlags(int id) {
int width=textureSize(MaterialSampler,0).x;int i=id-1;
return int(round(texelFetch(MaterialSampler,ivec2(i%width,i/width),0).a*255.0));
}
bool cgOpaqueMaterial(int id) {return id>0 && (cgMaterialFlags(id)&1)!=0;}
#endif
#endif
