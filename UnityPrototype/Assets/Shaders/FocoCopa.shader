Shader "Hidden/Cinzas/FocoCopa" {
    Properties { _MainTex ("Imagem",2D)="white"{} }
    SubShader {
        Cull Off ZTest Always ZWrite Off
        Pass {
            CGPROGRAM
            #pragma vertex vert_img
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"
            sampler2D _MainTex;
            float4 _MainTex_TexelSize;
            UNITY_DECLARE_DEPTH_TEXTURE(_CameraDepthTexture);
            float _Focus;
            float _Aperture;
            float depth(float2 p) {
                #if UNITY_UV_STARTS_AT_TOP
                if(_MainTex_TexelSize.y<0)p.y=1-p.y;
                #endif
                return LinearEyeDepth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,p));
            }
            fixed4 frag(v2f_img i) : SV_Target {
                float2 uv=i.uv;
                float z=depth(uv);
                float diff=abs(1./max(.1,z)-1./max(.1,_Focus));
                float r=clamp(_Aperture*diff,0.,.0062);
                float2 radius=float2(r,r*_ScreenParams.x/_ScreenParams.y);
                float3 c=tex2D(_MainTex,uv).rgb;
                if(r>.00044){
                    float count=1.;
                    float2 o=float2(.31,0.);
                    UNITY_UNROLL
                    for(int j=0;j<16;j++){
                        o=mul(float2x2(-.737369,-.67549,.67549,-.737369),o);
                        float2 k=uv+radius*o*(1.+.156*j);
                        float weight=step(z-.56,depth(k));
                        c+=tex2D(_MainTex,k).rgb*weight;count+=weight;
                    }
                    c/=count;
                }
                float l=dot(c,float3(.26,.65,.09));
                c=lerp(l.xxx,c,.92);
                c=c*.958+float3(.006,.005,.012);
                return fixed4(c,1);
            }
            ENDCG
        }
    }
}
