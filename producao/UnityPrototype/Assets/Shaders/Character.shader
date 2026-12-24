Shader "Cinzas/Character"
{
    Properties { _FaceTex("Rostos", 2D) = "white" {}
    _Shirts("Camisas",2D) = "white" {}
    _Fibers("Tecido e cabelo",2D) = "white" {}
    _MainTex("Fios", 2D) = "white" {} }
    SubShader
    {
        Tags { "Queue"="AlphaTest" "RenderType"="TransparentCutout" }
        Cull Off
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows addshadow
        #pragma target 3.0
        struct Input { float4 color : COLOR; float2 uv_MainTex; };
        sampler2D _MainTex, _FaceTex, _Fibers, _Shirts;
        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            fixed4 mask = tex2D(_MainTex, IN.uv_MainTex);
            half strands = 1-step(.12, IN.color.a);
            half isFabric = step(.12, IN.color.a)*(1-step(.31,IN.color.a));
            half fiber = tex2D(_Fibers, IN.uv_MainTex).r;
            half variation = lerp(.23+1.76*fiber,.52+3.9*fiber,step(.5, IN.uv_MainTex.y));
            half shirt=step(.31,IN.color.a)*(1-step(.43,IN.color.a));
            half face = saturate((1-IN.color.a)*2.008)*step(.43,IN.color.a);
            fixed3 albedo = lerp(IN.color.rgb,tex2D(_FaceTex, IN.uv_MainTex).rgb,face);
            albedo=lerp(albedo,tex2D(_Shirts,IN.uv_MainTex).rgb,shirt);
            clip(lerp(1,mask.a,strands)-.42);
            o.Albedo = albedo * lerp(1,mask.r,strands) * lerp(1,variation,isFabric);
            o.Smoothness = lerp(.14,.25,strands);
            o.Metallic = 0;
            o.Alpha = 1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
