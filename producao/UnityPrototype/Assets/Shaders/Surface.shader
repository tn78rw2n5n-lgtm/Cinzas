Shader "Cinzas/Surface"
{
    Properties { _Color("Base",Color)=(.5,.5,.5,1) _Kind("Finish",Float)=0 }
    SubShader {
        Tags { "RenderType"="Opaque" }
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows
        #pragma target 3.0
        struct Input { float3 worldPos; float4 color:COLOR; };
        half4 _Color;
        half _Kind;
        float seed(float2 p){
            float3 v=frac(float3(p.xyx)*float3(.1031,.1030,.0973));
            v+=dot(v,v.yzx+33.33);return frac((v.x+v.y)*v.z);
        }
        float noise(float2 p){
            float2 b=floor(p),f=frac(p);f=f*f*(3.-2.*f);
            return lerp(lerp(seed(b),seed(b+float2(1,0)),f.x),
                        lerp(seed(b+float2(0,1)),seed(b+1.),f.x),f.y);
        }
        void surf(Input IN,inout SurfaceOutputStandard o){
            float3 p=IN.worldPos;
            float2 uv=p.xz+float2(.64,1)*p.y;
            float broad=noise(uv*1.9),fine=noise(uv*59.);
            float marks=noise(uv*9+broad);
            float shade=.86+.16*broad+.11*fine;
            half3 albedo=_Color.rgb;
            half gloss=.11;
            if(_Kind==1 || _Kind==3){
                float2 grain=uv*float2(4,63);
                grain.y+=2.8*marks+1.5*broad;
                shade=.72+.24*noise(grain)+.12*broad+.09*fine;
                if(_Kind==1) {
                    float2 q=frac(float2(p.x*4,p.z*.51+floor(p.x*4)*.31));
                    shade*=.68+.32*smoothstep(.0,.014,min(min(q.x,1-q.x),min(q.y,1-q.y)));
                }
                if(_Kind==3) albedo=IN.color.rgb;
                gloss=.22;
            }
            if(_Kind==2){
                float wet=smoothstep(.47,.72,broad*.6+marks*.4);
                shade=.28+.42*broad+.19*marks+.24*fine+.15*noise(uv*160);
                shade*=1-.26*wet;
                gloss=.12+.43*wet;
            }
            shade*=.72+.28*smoothstep(0,.28,p.y+.06);
            o.Albedo=albedo*shade;o.Smoothness=gloss;o.Metallic=0;o.Alpha=1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
