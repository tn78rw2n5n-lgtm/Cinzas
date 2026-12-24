Shader "Cinzas/Character"
{
    Properties { _MainTex("Fios", 2D) = "white" {} }
    SubShader
    {
        Tags { "Queue"="AlphaTest" "RenderType"="TransparentCutout" }
        Cull Off
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows addshadow
        #pragma target 3.0
        struct Input { float4 color : COLOR; float2 uv_MainTex; };
        sampler2D _MainTex;
        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            fixed4 mask = tex2D(_MainTex, IN.uv_MainTex);
            half strands = 1 - IN.color.a;
            clip(lerp(1,mask.a,strands)-.42);
            o.Albedo = IN.color.rgb * lerp(1,mask.r,strands);
            o.Smoothness = lerp(.19,.27,strands);
            o.Metallic = 0;
            o.Alpha = 1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
