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
} m;
