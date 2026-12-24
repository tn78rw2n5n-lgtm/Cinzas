Shader "Cinzas/Copa"
{
    Properties {
        _MainTex("Cor", 2D)="white" {}
        _Color("Tonalidade",Color)=(1,1,1,1)
        _Light("Emissão",Color)=(0,0,0,0)
    }
    SubShader {
        Tags { "RenderType"="Opaque" }
        Pass {
            Cull Off
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"
            sampler2D _MainTex;
            float4 _Color, _Light;
            struct varying {float4 clip:SV_POSITION; float2 uv:TEXCOORD0;float3 world:TEXCOORD1;float3 n:TEXCOORD2;};
            varying vert(appdata_base v) {
                varying o;
                o.clip=UnityObjectToClipPos(v.vertex);
                o.uv=v.texcoord;
                o.world=mul(unity_ObjectToWorld,v.vertex).xyz;
                o.n=UnityObjectToWorldNormal(v.normal);
                return o;
            }
            float3 diffuse(float3 n,float3 r,float3 color,float power) {
                return color*(power*saturate((dot(n,normalize(r))+.2)*.83333)/(.84+dot(r,r)));
            }
            fixed4 frag(varying i):SV_Target {
                float3 pt=i.world, n=normalize(i.n);
                float3 eye=normalize(_WorldSpaceCameraPos-pt);
                if(dot(n,eye)<-.01)n=-n;
                float3 lamp=float3(-.09,2.21,-.14)-pt;
                float face=saturate(1.55-abs(pt.y-1.24)*2.8);
                float3 light=float3(.13,.115,.13)+.24*face*face*saturate(2.46-length(pt.xz)*1.58)*saturate(dot(n,eye)+.24);
                light+=diffuse(n,lamp,float3(1,.736,.48),2.56);
                light+=diffuse(n,float3(-2.32,1.83,.28)-pt,float3(.36,.62,1),2.07);
                light+=diffuse(n,float3(1.53,1.92,1.61)-pt,float3(1,.69,.43),2.64);
                light+=diffuse(n,float3(-.43,1.49,-1.99)-pt,float3(1,.8,.55),1.17);
                float3 albedo=tex2D(_MainTex,i.uv).rgb*_Color.rgb;
                float spec=1./(1.+65.*(1.-saturate(dot(n,normalize(eye+normalize(lamp))))));
                float rim=1.-saturate(dot(n,eye));
                float shadow=1.;
                if(pt.y<.05)shadow-=.34*saturate(2.12-length(pt.xz*float2(1.13,1.38)));
                if(pt.y>.76 && pt.y<.796) {
                    shadow-=.31*saturate(2.5-length(pt.xz+float2(.08,0))*11.);
                    shadow-=.29*saturate(2.-length(pt.xz-float2(.267,-.105))*14.);
                    shadow-=.25*saturate(3.-min(length(abs(pt.xz)-float2(.65,0)),length(abs(pt.xz)-float2(0,.335)))*17.);
                }
                float3 c=albedo*sqrt(light)*shadow+float3(.09,.07,.04)*spec+.075*rim*rim*saturate(.58+n.y);
                c+=_Light.rgb*.74;
                c*=1.-.13*saturate(length(pt.xz)-1.19);
                float3 high=max(0,c-.79);
                c=min(c,.79)+high/(1.+high*5.2);
                float2 screen=i.clip.xy/_ScreenParams.xy-.5;
                c*=1.-.47*dot(screen,screen);
                return float4(saturate((c-.32)*1.08+.32+float3(.005,.012,.02)),1);
            }
            ENDCG
        }
        UsePass "Legacy Shaders/VertexLit/SHADOWCASTER"
    }
}
