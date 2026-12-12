layout(set=2, binding=0, std140) uniform MaterialUniforms
{
    mat4 _ObjectToView;
    mat4 _NormalToView;
    vec4 _Group;
    vec4 _Rotor;
    vec4 _RotorPivot;
    vec4 _Flags;
    vec4 _Color; // @color @default = vec4(1.0, 1.0, 1.0, 1.0)
    vec4 _MainTex_ST; // @default = vec4(0.0, 0.0, 1.0, 1.0)
    float _AtlasMaxMip; // @default = 0.0
} m;
layout(set=2,binding=3) uniform sampler2D _RigidFrames; // @vertex
//宿主从片元源码提取材质布局，两个阶段都必须声明实例数据。
#ifdef INSTANCED
layout(std430, set=2, binding=4) readonly buffer _RigidParts { vec4 rows[]; };
#endif
