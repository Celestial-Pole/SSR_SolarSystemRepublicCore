#version 450
#include "SSRCombatModel.glsl"
layout(location=0) in vec3 position; // @vertex Position required
layout(location=1) in vec3 normal; // @vertex Normal required
layout(location=3) in vec4 uv; // @vertex TexCoord0 optional @default = vec4(0.0, 0.0, 0.0, 0.0)
layout(set=0,binding=0) uniform VertexUniforms { mat4 ViewProj; } scene;
layout(push_constant) uniform Push { mat4 modelMatrix; } push;
layout(location=0) out vec3 viewPosition;
layout(location=1) out vec3 viewNormal;
layout(location=2) out vec2 surfaceUv;
layout(location=3) flat out vec4 gGroup;
layout(location=4) flat out vec4 gRotor;
layout(location=5) flat out vec4 gPivot;
layout(location=6) flat out vec4 gFlags;

#ifdef INSTANCED

//与 MapModelBatch 的写入顺序一致，偏移单位为 vec4。
const int HEADER_ROWS = 4;
const int PART_ROWS = 7;
const int NORMAL_OFFSET = 3;
const int MOTION_OFFSET = PART_ROWS - 1;

//使用单位四元数同时旋转位置和法线，保持刚体长度和转轴不变。
vec3 rotateRigid(vec4 q, vec3 v)
{
    return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

//每帧两个浮点像素，保存转轴位置及同半球四元数。
void sampleRigid(inout vec3 p, inout vec3 n, vec4 pivotFrame, int row, int last)
{
    float time = pivotFrame.w - 1.0;
    int frame = min(int(time), last - 1);
    float t = time - float(frame);
    //SetPixelData 上传时会垂直翻转像素。图集扩容后仍按当前纹理高度换算逻辑行号。
    int nativeRow = textureSize(_RigidFrames, 0).y - 1 - row;
    ivec2 base = ivec2(frame * 2, nativeRow);
    vec3 pivot = mix(texelFetch(_RigidFrames, base, 0).xyz,
                     texelFetch(_RigidFrames, base + ivec2(2,0), 0).xyz, t);
    vec4 q = normalize(mix(texelFetch(_RigidFrames, base + ivec2(1,0), 0),
                           texelFetch(_RigidFrames, base + ivec2(3,0), 0), t));
    p = pivot + rotateRigid(q, p - pivotFrame.xyz);
    n = rotateRigid(q, n);
}

#endif

//两次绘制共用相同的部件姿态与投影。
void main()
{
    vec3 p = position, n = normal;
    surfaceUv = uv.xy * m._MainTex_ST.zw + m._MainTex_ST.xy;
#ifdef INSTANCED
    //每批的部件数固定，实例头依次保存轮廓、转轴、转心或弹体深度、地图投影。
    int head = gl_InstanceIndex * (HEADER_ROWS + PART_ROWS * int(m._Flags.z));
    //弹体按原始子网格合批，只有一份变换，原始 UV 的第三分量与骨骼无关。
    bool projectile = m._Flags.w > .5;
    int part = head + HEADER_ROWS + (projectile ? 0 : PART_ROWS * int(uv.z + .5));
    //末行 w 为负表示隐藏，零表示静止，正数表示帧号加一。
    vec4 motion = rows[part + MOTION_OFFSET];
    if (motion.w < 0.)
    {
        gl_Position = vec4(2.,2.,2.,1.);
        return;
    }
    int normalRow = part + NORMAL_OFFSET;
    vec4 nx = rows[normalRow], ny = rows[normalRow+1], nz = rows[normalRow+2];
    if (motion.w > 0.) sampleRigid(p, n, motion, int(nx.w), int(ny.w));
    vec4 local = vec4(p,1.);
    viewPosition = vec3(dot(rows[part],local), dot(rows[part+1],local), dot(rows[part+2],local));
    viewNormal = vec3(dot(nx.xyz,n), dot(ny.xyz,n), dot(nz.xyz,n));
    gGroup = rows[head];
    gRotor = rows[head+1];
    gPivot = rows[head+2];
    gFlags = vec4(nz.w, m._Flags.y, m._Flags.x, 0.);
    vec4 map = rows[head+3];
    vec4 world = vec4(viewPosition.x + map.x, viewPosition.z*map.w + map.y, viewPosition.y + map.z, 1.);
    if (projectile && gPivot.z > 0.)
    {
        //离开建筑的弹体使用统一高度映射，尚未离开的弹体保持建筑深度段。
        float height = dot(viewPosition.yz, vec2(.5,.8660254));
        world.y = gPivot.w + gPivot.z * height / (1. + abs(height));
    }
#else
    gGroup = m._Group;
    gRotor = m._Rotor;
    gPivot = m._RotorPivot;
    gFlags = vec4(m._Flags.xy, 0., 0.);
    viewPosition = (m._ObjectToView * vec4(p,1)).xyz;
    viewNormal = mat3(m._NormalToView) * n;
    vec4 world = push.modelMatrix * vec4(p,1);
    if (m._Flags.z > 0.)
    {
        //独立飞行物用同一地面高度尺度，交叉时较高的表面遮住较低的表面。
        float height = dot(viewPosition.yz, vec2(.5,.8660254));
        world.y = m._Flags.w + m._Flags.z * height / (1. + abs(height));
    }
#endif
    gl_Position = scene.ViewProj * world;
}
