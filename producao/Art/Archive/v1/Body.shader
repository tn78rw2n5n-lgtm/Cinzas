Shader "Cinzas/Body"
{
    Properties { _VertexColors("Pintura Blender", Float) = 0
    _Shirt("Camisa", Color) = (.22,.3,.22,1) }
    SubShader
    {
        Tags { "RenderType"="Opaque" }
        Cull Off
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows
        #pragma target 3.0
        struct Input { float4 color : COLOR; };
        fixed4 _Shirt;
        float _VertexColors;
        fixed3 zone(float z)
        {
            if(z<.5) return fixed3(.64,.43,.32);
            if(z<1.5) return _Shirt.rgb;
            if(z<2.5) return fixed3(.10,.14,.20);
            if(z<3.5) return fixed3(.065,.045,.03);
            return fixed3(.08,.07,.06);
        }
        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            o.Albedo=lerp(lerp(zone(round(IN.color.r*5)),zone(round(IN.color.g*5)),IN.color.b),IN.color.rgb,_VertexColors);
            o.Metallic=0; o.Smoothness=.18; o.Alpha=1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
