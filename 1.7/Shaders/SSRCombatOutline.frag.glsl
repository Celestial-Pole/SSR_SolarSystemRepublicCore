#version 450
#include "SSRCombatMask.glsl"
layout(location=0) in vec2 mapPoint;
layout(location=1) flat in vec2 identityLod;
layout(location=0) out vec4 result;
layout(set=2,binding=0,std140) uniform MaterialUniforms { float _Width; } m;
layout(std430, set=2, binding=2) readonly buffer _OutlineData { vec4 rows[]; };
layout(set=2,binding=1) uniform sampler2D _GrabSSRCombatGeometry;
//只插值编号匹配后的覆盖率，避免两个相邻编号在缩放时混成第三座塔。
float coverage(ivec2 p) { return groupOf(maskAt(_GrabSSRCombatGeometry,p))==uint(identityLod.x) ? 1.:0.; }
float coverageAt(vec2 p)
{
    ivec2 i=ivec2(floor(p)); vec2 f=fract(p);
    return mix(mix(coverage(i),coverage(i+ivec2(1,0)),f.x),
               mix(coverage(i+ivec2(0,1)),coverage(i+ivec2(1)),f.x),f.y);
}
void main()
{
    vec2 width=m._Width/max(vec2(length(dFdx(mapPoint)),length(dFdy(mapPoint))),vec2(1e-6));
    vec2 p=gl_FragCoord.xy-.5;
    if (coverage(ivec2(gl_FragCoord.xy))>.5) discard;
    float edge=0.;
    int directions=identityLod.y<2. ? 8 : (identityLod.y<3. ? 6 : 4);
    for(int i=0;i<directions;i++)
    {
        float a=float(i)*6.28318531/float(directions);
        edge=max(edge,coverageAt(p+vec2(cos(a),sin(a))*width));
    }
    if (edge<.001) discard;
    result=vec4(0,0,0,edge);
}
