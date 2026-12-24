using System;
using System.Collections.Generic;
using UnityEngine;

namespace Cinzas.Prototype
{
    // Independent preview of the gap between the house and the street.
    public sealed class Aftermath : MonoBehaviour
    {
        readonly System.Random rng = new System.Random(713);
        readonly Dictionary<Color,Material> paints = new Dictionary<Color,Material>();
        readonly Color plaster=new Color(.62f,.61f,.53f), cement=new Color(.39f,.38f,.36f),
            rust=new Color(.32f,.20f,.13f), charred=new Color(.14f,.125f,.11f);
        Light emergency,torch;
        Mesh dust;
        Vector3[] points;
        AudioSource air;
        float start;
        float Range(float lo,float hi)=>Mathf.Lerp(lo,hi,(float)rng.NextDouble());
        public bool Flashlight => torch.enabled;
        public void ToggleLight() {torch.enabled=!torch.enabled;}
        Material Paint(Color c)
        {
            if (!paints.TryGetValue(c,out var mat)) {
                mat=new Material(Shader.Find("Cinzas/Surface")){color=c};
                mat.SetFloat("_Kind",2);paints.Add(c,mat);
            }
            return mat;
        }
        GameObject Slab(string name, Vector3 center, Vector3 dimensions, Color color, bool solid=true, float tilt=0,float yaw=0,float pitch=0)
        {
            var o=new GameObject(name);o.transform.SetParent(transform,false);
            o.transform.localPosition=center;o.transform.localRotation=Quaternion.Euler(pitch,yaw,tilt);
            o.transform.localScale=dimensions;
            o.AddComponent<MeshFilter>().sharedMesh=cube;
            o.AddComponent<MeshRenderer>().sharedMaterial=Paint(color);
            if(solid)o.AddComponent<BoxCollider>();
            return o;
        }
        Mesh cube;
        // Six irregular shallow stone profiles. Precompute them once for all the rubble.
        readonly Mesh[] stone=new Mesh[6];
        Mesh Fragment()
        {
            var pts=new List<Vector3>();var indices=new List<int>();
            const int count=7;
            for(int i=0;i<count;i++){
                float a=2*Mathf.PI*(i+Range(-.2f,.2f))/count;
                Vector3 rim=new Vector3(Mathf.Cos(a),0,Mathf.Sin(a))*Range(.35f,.66f);
                pts.Add(rim-Vector3.up*.35f);
                pts.Add(rim*Range(.46f,.95f)+Vector3.up*Range(.2f,.78f));
            }
            pts.Add(Vector3.up*.65f);
            for(int i=0;i<count;i++){
                int a=i*2,b=(a+2)%(count*2);
                indices.AddRange(new[]{a,a+1,b,b,a+1,b+1,a+1,count*2,b+1});
            }
            Mesh mesh=new Mesh{name="Fragmento de reboco"};
            var flat=new List<Vector3>();
            for(int i=0;i<indices.Count;i++){flat.Add(pts[indices[i]]);indices[i]=i;}
            mesh.SetVertices(flat);mesh.SetTriangles(indices,0);mesh.RecalculateNormals();return mesh;
        }
        void Bar(Vector3 a,Vector3 b,float r,Color color)
        {
            var beam=Slab("Ferragem",(a+b)*.5f,new Vector3(r,(a-b).magnitude,r),color,false);
            beam.transform.up=(a-b).normalized;
        }
        Light Lamp(string name,Vector3 at,Color tint,float intensity,float range)
        {
            var light=new GameObject(name).AddComponent<Light>();light.transform.SetParent(transform,false);
            light.transform.localPosition=at;light.color=tint;light.intensity=intensity;light.range=range;light.type=LightType.Point;
            return light;
        }
        public void Build()
        {
            var template=GameObject.CreatePrimitive(PrimitiveType.Cube);
            cube=template.GetComponent<MeshFilter>().sharedMesh;Destroy(template);
            Slab("Laje",new Vector3(0,-.18f,3),new Vector3(13,.36f,24),cement);
            Slab("Parede sul",new Vector3(0,2,-8.6f),new Vector3(12,4,.25f),plaster);
            Slab("Teto",new Vector3(0,3.62f,-4.3f),new Vector3(11,.46f,9),cement,true,3);
            Slab("Teto partido",new Vector3(-2.7f,3.18f,4),new Vector3(5,.35f,9),cement,true,-14,7);
            Slab("Teto partido",new Vector3(3.8f,3.7f,5),new Vector3(4,.36f,11),cement,true,-12,-8);
            // Window bays, exposed structure, a doorway and fragments of wainscoting.
            for(int s=-1;s<=1;s+=2)
            {
                Slab("Limite lateral",new Vector3(s*4.95f,1.9f,3),new Vector3(.3f,4,24),plaster);
                for(int i=0;i<6;i++){
                    float z=-6+i*3.35f;float x=s*(i<2?3.85f:2.65f);
                    Slab("Pilar",new Vector3(x,1.75f,z),new Vector3(.5f,3.55f,.48f),cement,true,Range(-4,4));
                    if(i==5)continue;
                    float height=(s==1 && (i==2 || i==3))?.67f:3.45f;
                    Slab("Alvenaria",new Vector3(x,height*.5f,z+1.69f),new Vector3(.22f,height,3.4f),plaster);
                    Slab("Rodapé",new Vector3(x-s*.12f,.11f,z+1.69f),new Vector3(.13f,.22f,3.4f),charred,false);
                    if(height<1)for(int k=1;k<5;k++) Bar(new Vector3(x,.5f,z+k*.7f),new Vector3(x-.17f,3.4f,z+k*.7f),.034f,rust);
                    for(int j=0;j<9;j++){
                        float y=Range(.07f,Mathf.Min(height,2.9f));
                        Slab("Graute",new Vector3(x-s*.112f,y,z+Range(.25f,3)),new Vector3(.014f,Range(.08f,.34f),Range(.22f,.7f)),cement,false);
                    }
                }
                Slab("Batente",new Vector3(s*2.76f,1.61f,.26f),new Vector3(2.4f,3.23f,.35f),plaster);
                Slab("Marco",new Vector3(s*1.56f,1.3f,.07f),new Vector3(.15f,2.66f,.17f),rust);
                Slab("Viga carbonizada",new Vector3(s*2.2f,1.63f,7+s),new Vector3(.35f,3.94f,.4f),rust,true,s*21);
            }
            Slab("Verga quebrada",new Vector3(0,2.99f,.2f),new Vector3(4,.53f,.56f),cement,true,-5);
            Slab("Porta solta",new Vector3(-1.72f,1.18f,-.76f),new Vector3(.14f,2.4f,1.53f),rust,true,-9,19);
            Slab("Cimento solto",new Vector3(-1.94f,.35f,3),new Vector3(1.6f,.27f,2.4f),plaster,true,26,-7);
            Slab("Forro tombado",new Vector3(1.96f,1.3f,5.3f),new Vector3(.31f,3.33f,1.5f),plaster,true,-33,8);
            for(int i=0;i<5;i++) {
                float z=Range(.7f,7);
                Vector3 last=new Vector3(-2.5f,3.58f,z);
                for(int k=1;k<=13;k++){
                    float t=k/13f;
                    Vector3 next=new Vector3(-2.5f+t*5.3f,3.58f-(.62f+i*.15f)*4*t*(1-t),z+t*.65f);
                    Bar(last,next,.021f,charred);last=next;
                }
            }
            for(int i=0;i<23;i++){
                float z=Range(.2f,8.6f);
                Bar(new Vector3(-1,3.1f,z),new Vector3(Range(-.23f,.94f),Range(2.27f,3.26f),z+.26f),.032f,rust);
            }
            // Clear walking strip down the middle. Only the structural pieces block Marley.
            Color[] palette={plaster,cement,rust,charred,new Color(.42f,.275f,.20f)};
            for(int i=0;i<stone.Length;i++)stone[i]=Fragment();
            for(int i=0;i<460;i++){
                float z=Range(-6,11),side=rng.Next(2)==0?-1:1;
                bool chip=i%3==0;
                float x=chip?Range(-1.6f,1.6f):side*Range(1.23f,z<.1f?3.75f:2.64f);
                float s=chip?Range(.016f,.082f):Range(.07f,.52f);
                var rock=Slab("Entulho",new Vector3(x,.03f*s,z),new Vector3(s,Range(.18f,.62f)*s,Range(.6f,1.6f)*s),
                    palette[rng.Next(palette.Length)],false,Range(-26,32),Range(0,180),Range(-20,20));
                if(i%4!=2)rock.GetComponent<MeshFilter>().sharedMesh=stone[i%stone.Length];
            }
            Slab("Fim do corredor",new Vector3(0,.5f,11.1f),new Vector3(9,1.7f,1),cement,true,6);
            for(int i=0;i<8;i++)Slab("Ruína externa",new Vector3(Range(-8,8),1.26f,Range(14,20)),new Vector3(3,Range(3,11),4),charred,false,Range(-12,12));
            // Keep familiar domestic objects recognizable under the rubble.
            foreach(var model in FurnitureLibrary.LoadCatalog().models)
            {
                if(model.name!="CadeiraJantar" && model.name!="Estante" && model.name!="QuadroFamilia")continue;
                var ob=FurnitureLibrary.Create(model);ob.transform.SetParent(transform,false);
                if(model.name=="CadeiraJantar"){ob.transform.localPosition=new Vector3(2,.37f,-1.3f);ob.transform.rotation=Quaternion.Euler(85,15,8);}
                if(model.name=="Estante"){ob.transform.localPosition=new Vector3(-3.32f,0,-3);ob.transform.rotation=Quaternion.Euler(0,82,-18);}
                if(model.name=="QuadroFamilia"){ob.transform.localPosition=new Vector3(2.47f,1.56f,1.45f);ob.transform.rotation=Quaternion.Euler(4,-90,23);}
            }
            var blue=Lamp("Vão no teto",new Vector3(.94f,2.91f,2.7f),new Color(.49f,.78f,.9f),3.8f,7.2f);
            blue.shadows=LightShadows.Soft;
            Lamp("Luar",new Vector3(-1.3f,2.58f,-4.5f),new Color(.45f,.62f,.78f),1.48f,8);
            Lamp("Luz da rua",new Vector3(0,2.46f,10),new Color(.72f,.9f,.72f),3.9f,7);
            emergency=Lamp("Emergência",new Vector3(-1.95f,1.75f,-.62f),new Color(1,.22f,.065f),2.8f,5.7f);
            var housing=Slab("Sinalizador",new Vector3(-1.92f,2.12f,-.034f),new Vector3(.32f,.145f,.1f),rust,false,-8);
            var signal=PrototypeWorld.Material(new Color(.62f,.074f,.025f));
            signal.EnableKeyword("_EMISSION");signal.SetColor("_EmissionColor",new Color(1,.13f,.017f));
            housing.GetComponent<Renderer>().sharedMaterial=signal;
            torch=Lamp("Lanterna",Vector3.zero,new Color(.98f,.89f,.74f),3.7f,11);
            torch.type=LightType.Spot;torch.spotAngle=49;torch.innerSpotAngle=19;
            torch.shadows=LightShadows.Soft;torch.cullingMask=~(1<<2);
            CreateDust();CreateWind();
        }
        void CreateDust()
        {
            const int n=990;
            points=new Vector3[3*n];var faces=new int[6*n];dust=new Mesh();dust.MarkDynamic();
            for(int i=0;i<n;i++){
                int p=i*3;points[p]=new Vector3(Range(-2.6f,2.6f),Range(0,3.44f),Range(-6,11));
                for(int j=0;j<6;j++)faces[6*i+j]=p+(j<3?j:5-j);
            }
            dust.vertices=points;dust.triangles=faces;dust.bounds=new Bounds(Vector3.zero,Vector3.one*45);
            gameObject.AddComponent<MeshFilter>().sharedMesh=dust;
            var mat=PrototypeWorld.Material(new Color(.67f,.62f,.54f));mat.EnableKeyword("_EMISSION");
            mat.SetColor("_EmissionColor",new Color(.21f,.22f,.22f));
            var rd=gameObject.AddComponent<MeshRenderer>();rd.sharedMaterial=mat;rd.shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
        }
        void CreateWind()
        {
            // Original low-passed wind, distant impacts and the fading ring of the blast.
            const int hz=22050;
            var samples=new float[hz*24];float low=0;
            for(int i=0;i<samples.Length;i++){
                float t=(float)i/hz;low=.976f*low+.024f*Range(-1,1);
                float pulse=t%7.75f;
                samples[i]=low*(.33f+.17f*Mathf.Sin(1.31f*t))+.019f*Mathf.Sin(295.31f*t)
                    +.12f*Mathf.Sin(389*t)*Mathf.Exp(-6*pulse)*Mathf.Min(1,pulse*100);
            }
            air=gameObject.AddComponent<AudioSource>();air.playOnAwake=false;
            air.clip=AudioClip.Create("Vento nos escombros",samples.Length,1,hz,false);air.clip.SetData(samples,0);
            air.loop=true;air.volume=.45f;
            var ring=new float[hz*4];
            for(int i=0;i<ring.Length;i++){float t=(float)i/hz;ring[i]=.015f*Mathf.Sin(16240*t)*Mathf.Exp(-1.4f*t)*Mathf.Min(t*6,1);}
            tinnitus=AudioClip.Create("Zumbido",ring.Length,1,hz,false);tinnitus.SetData(ring,0);
        }
        AudioClip tinnitus;
        public void Begin(){start=Time.time;torch.enabled=true;air.Play();air.PlayOneShot(tinnitus);}
        public void Aim(Camera cam,Transform player)
        {
            torch.transform.position=player.position+Vector3.up*1.45f+cam.transform.right*.25f+cam.transform.forward*.22f;
            torch.transform.rotation=Quaternion.LookRotation(Vector3.Slerp(cam.transform.forward,Vector3.ProjectOnPlane(cam.transform.forward,Vector3.up),.65f));
        }
        void Update()
        {
            float t=Time.time-start;
            emergency.intensity=1.9f+.6f*Mathf.Sin(t*1.65f)+.27f*Mathf.Sin(t*4);
            for(int i=0;i<points.Length;i+=3){
                var p=points[i];p.y-=Time.deltaTime*(.045f+.014f*(i%11));if(p.y<.03f)p.y+=3.4f;
                p.x+=Mathf.Sin(i+t*.91f)*Time.deltaTime*.085f;
                float r=.007f+.0025f*(i%5);points[i]=p;
                points[i+1]=p+new Vector3(r,.35f*r,0);points[i+2]=p+new Vector3(0,r,r*.4f);
            }
            dust.vertices=points;
        }
    }
}
