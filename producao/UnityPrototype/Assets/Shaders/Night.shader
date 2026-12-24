Shader "Hidden/Cinzas/Night"
{
    Properties { _MainTex("Frame", 2D) = "black" {} }
    SubShader {
        Cull Off ZWrite Off ZTest Always
        Pass {
            CGPROGRAM
            #pragma vertex vert_img
            #pragma fragment frag
            #include "UnityCG.cginc"
            sampler2D _MainTex;
            float4 _MainTex_TexelSize;
            float _Ruin;
            half4 frag(v2f_img i):SV_Target
            {
                float2 uv=i.uv;
                float2 d=uv*2-1;
                float radius=dot(d,d);
                float2 dx=float2(_MainTex_TexelSize.x,0);
                half3 col=tex2D(_MainTex,uv).rgb;
                half3 lr=(tex2D(_MainTex,uv+dx).rgb+tex2D(_MainTex,uv-dx).rgb)*.5;
                col=lerp(col,lr,.21);
                float y=dot(col,half3(.28,.60,.12));
                float grain=frac(52.982*frac(dot(floor(uv*_ScreenParams.xy),float2(.06711,.00584))+floor(_Time.y*20)*.011));
                // Shadows lean cool while warm practical lights retain their colour.
                col=lerp(col,y.xxx,.09+_Ruin*.23);
                col=col*(1.12+.09*_Ruin)-.028;
                col*=lerp(half3(1.065,1,.93),half3(.85,1.02,1.01),_Ruin);
                col+=lerp(half3(.014,.013,.022),half3(.013,.035,.044),_Ruin)*(1-y);
                col*=1-smoothstep(.2,2.3,radius)*(.42+.30*_Ruin);
                col+=(grain-.5)*(.039+.024*_Ruin)+sin(uv.y*_ScreenParams.y*2.8)*.0045;
                return half4(col,1);
            }
            ENDCG
        }
    }
}
