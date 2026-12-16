#version 450
layout(set=2,binding=1) uniform sampler2D _MainTex;
layout(set=2,binding=2) uniform sampler2D _GrabSSRCombatGeometry;
#include "SSRCombatModel.glsl"
#include "SSRCombatMask.glsl"
layout(location=0) in vec3 viewPosition;
layout(location=1) in vec3 viewNormal;
layout(location=2) in vec2 surfaceUv;
layout(location=3) flat in vec4 gGroup;
layout(location=4) flat in vec4 gRotor;
layout(location=5) flat in vec4 gPivot;
layout(location=6) flat in vec4 gFlags;
layout(location=0) out vec4 result;

//把地图上的固定光源转换到与炮塔表面相同的观察空间。
vec3 toView(vec3 world) { return vec3(world.x, dot(world.yz,vec2(.5,.8660254)),dot(world.yz,vec2(.8660254,-.5))); }

//高速时按转轴到像素的径向稳定枪管明暗，端面保留沿轴的法线。
vec3 rotorNormal(vec3 normal)
{
    vec3 axis=gRotor.xyz;
    vec3 offset=viewPosition-gPivot.xyz;
    vec3 radial=offset-axis*dot(offset,axis);
    float radius2=dot(radial,radial);
    if (radius2<1e-10) return normal;
    float axial=clamp(dot(normal,axis),-1.,1.);
    return axial*axis+radial*inversesqrt(radius2)*sqrt(max(0.,1.-axial*axial));
}

//从本帧整张地图的表面快照重建邻近点，只采纳当前轮廓组内的遮蔽。
float visibility(vec3 normal)
{
    float radius=gGroup.w;
    vec2 dx=dFdx(viewPosition.xy), dy=dFdy(viewPosition.xy);
    vec2 pixelSize=max(vec2(length(dx),length(dy)),vec2(1e-6));
    float occ=0.;
    ivec2 pixel=ivec2(gl_FragCoord.xy);
    //各档保持相同的遮蔽半径与归一化强度，小于一个像素时直接跳过。
    if (radius <= min(pixelSize.x,pixelSize.y)*.5) return 1.;
    const int taps[5] = int[5](32,24,16,8,4);
    int count = taps[int(gFlags.z)];
    for(int i=0;i<count;i++)
    {
        float radius01=sqrt((float(i)+.5)/float(count));
        float a=float(i)*2.39996323;
        ivec2 stepPx=ivec2(round(vec2(cos(a),sin(a))*radius01*radius/pixelSize));
        uvec4 s=maskAt(_GrabSSRCombatGeometry,pixel+stepPx);
        if (groupOf(s)!=uint(gGroup.x)) continue;
        uint code=s.b+(s.a<<8);
        float depth=gGroup.y+float(code)*gGroup.z/65535.;
        vec3 delta=vec3(dx*float(stepPx.x)+dy*float(stepPx.y),depth-viewPosition.z);
        float d=length(delta);
        if (d<radius*.01 || d>=radius) continue;
        float horizon=(dot(normal,delta)-radius*.015)/d;
        occ+=smoothstep(.06,.5,horizon)*(1.-smoothstep(radius*.2,radius,d));
    }
    return 1.-clamp(occ*(2.6/float(count)),0.,1.)*.5;
}

//用同一组环境光、主光与辅光计算静止切面和转管表面的亮度。
float diffuseLight(vec3 n, vec3 up, vec3 key, vec3 fill)
{
    return mix(.34,.60,clamp(dot(n,up)*.5+.5,0.,1.))+max(dot(n,key),0.)*.42+max(dot(n,fill),0.)*.12;
}

void main()
{
    if (gFlags.y>.5 && dot(viewPosition.yz,vec2(.5,.8660254))<0.) discard;
    //双面装甲的可见背面沿用原模型的双面照明，光照与接触阴影共用朝外的法线。
    vec3 n=normalize(viewNormal)*(gl_FrontFacing ? 1. : -1.);
    vec3 up=toView(vec3(0,1,0));
    vec3 key=toView(normalize(vec3(-.6,1,-.45))), fill=toView(normalize(vec3(.8,.5,.2)));
    float diffuse=diffuseLight(n,up,key,fill);
    float k=max(dot(n,key),0.);
    float blend=gRotor.w*gFlags.x;
    if (blend>0.)
    {
        vec3 stable=rotorNormal(n);
        diffuse=mix(diffuse,diffuseLight(stable,up,key,fill),blend);
    }
    float highlight=gFlags.z >= 3. ? 0. : pow(max(0.,dot(n,normalize(key+vec3(0,0,1)))),24.)*k*.028*(1.-blend);
    //仅对色块间距不足的图集限制缩略层级，近景保留原始细节。
    vec3 baseColor=m._AtlasMaxMip>0.
        ? textureLod(_MainTex,surfaceUv,min(m._AtlasMaxMip,textureQueryLod(_MainTex,surfaceUv).x)).rgb
        : texture(_MainTex,surfaceUv).rgb;
    result=vec4((baseColor*m._Color.rgb*diffuse+highlight)*visibility(n),1);
}
