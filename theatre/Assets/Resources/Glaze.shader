Shader "LittleLab/Glaze"
{
    // 每件玩具带有自己的顶点色。用柔和的顶光和侧光，避免依赖额外灯光或外部贴图。
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" }
        Pass
        {
            Cull Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 2.5
            #include "UnityCG.cginc"
            struct Input { float4 vertex : POSITION; float3 normal : NORMAL; fixed4 color : COLOR; };
            struct Vary { float4 pos : SV_POSITION; half3 normal : TEXCOORD0; fixed4 tint : COLOR; };
            Vary vert(Input v)
            {
                Vary o;
                o.pos=UnityObjectToClipPos(v.vertex);
                o.normal=UnityObjectToWorldNormal(v.normal);
                o.tint=v.color;
                return o;
            }
            fixed4 frag(Vary v) : SV_Target
            {
                half3 n=normalize(v.normal);
                half3 a=normalize(half3(-.5,.67,-.74));
                half facing=abs(n.z);
                half edge=(1-facing)*(1-facing);
                half glow=saturate(dot(n,a)*.54+.46);
                half rim=saturate(dot(n,normalize(half3(.72,.57,.48))));
                half spec=pow(saturate(dot(n,normalize(a+half3(0,0,-1)))),22);
                half3 baseColor=v.tint.rgb * lerp(half3(.64,.57,.66), half3(1.07,1.05,.99), glow);
                baseColor += half3(1,.86,.61)*(.15*rim*rim+.045*edge) + .12*spec;
                #if !defined(UNITY_COLORSPACE_GAMMA)
                baseColor=GammaToLinearSpace(baseColor);
                #endif
                return fixed4(baseColor,1);
            }
            ENDCG
        }
    }
}
