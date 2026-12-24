using System.Collections.Generic;
using UnityEngine;
namespace Cinzas.Prototype
{
    public sealed class PrototypeWorld : MonoBehaviour
    {
        public readonly Dictionary<string, MarleyBody> Actors = new Dictionary<string, MarleyBody>();
        public Transform Player;
        public GameObject Home {get;private set;}
        public CharacterController Controller;
        public static Material Material(Color color)
        {
            var m = new Material(Shader.Find("Standard")); m.color=color;
            m.SetFloat("_Glossiness", .25f); return m;
        }
        public static GameObject Box(string name, Vector3 pos, Vector3 scale, Color color, bool solid=true)
        {
            var o=GameObject.CreatePrimitive(PrimitiveType.Cube); o.name=name;
            o.transform.position=pos; o.transform.localScale=scale;
            var finish=new Material(Shader.Find("Cinzas/Surface")){color=color};
            finish.SetFloat("_Kind",name=="Piso" ? 1 : 0);
            o.GetComponent<Renderer>().sharedMaterial=finish;
            if(!solid) Destroy(o.GetComponent<Collider>());
            return o;
        }
        public void Build()
        {
            var existing = new HashSet<GameObject>(gameObject.scene.GetRootGameObjects());
            Home = new GameObject("Casa antes da explosão");
            RenderSettings.ambientMode=UnityEngine.Rendering.AmbientMode.Flat;
            RenderSettings.ambientLight=new Color(.296f,.281f,.273f);
            QualitySettings.antiAliasing=4;QualitySettings.pixelLightCount=6;
            RenderSettings.fog=true; RenderSettings.fogColor=new Color(.11f,.15f,.22f);
            RenderSettings.fogDensity=.012f;
            var sun=new GameObject("Luar").AddComponent<Light>(); sun.type=LightType.Directional;
            sun.color=new Color(.5f,.65f,1); sun.intensity=.19f; sun.transform.rotation=Quaternion.Euler(35,-30,0);
            var wood=new Color(.28f,.15f,.08f); var wall=new Color(.66f,.55f,.4f);
            Box("Piso",new Vector3(0,-.15f,0),new Vector3(14,.3f,18),new Color(.36f,.25f,.16f));
            Box("Teto",new Vector3(0,3.29f,0),new Vector3(14,.2f,18),new Color(.58f,.54f,.45f));
            Box("Parede oeste",new Vector3(-7,1.6f,0),new Vector3(.2f,3.2f,18),wall);
            Box("Parede leste",new Vector3(7,1.6f,0),new Vector3(.2f,3.2f,18),wall);
            Box("Parede norte",new Vector3(0,1.6f,9),new Vector3(14,3.2f,.2f),wall);
            Box("Parede sul",new Vector3(0,1.6f,-9),new Vector3(14,3.2f,.2f),wall);
            for(int x=-6;x<7;x++) Box("Junta do piso",new Vector3(x,.003f,0),new Vector3(.014f,.006f,18),wood,false);
            Box("Tapete sala",new Vector3(-2,.015f,-3),new Vector3(5,.02f,3.5f),new Color(.25f,.28f,.23f),false);
            FurnitureLibrary.Furnish();
            foreach(var p in new[]{new Vector3(0,2.36f,4.2f),new Vector3(-3,2.5f,-3)})
            {
                var l=new GameObject("Luz quente").AddComponent<Light>(); l.type=LightType.Point;
                l.transform.position=p; l.color=new Color(1,.73f,.45f);l.intensity=1.52f;l.range=7.6f;l.shadows=LightShadows.Soft;
                l.shadowStrength=.62f;
                Dish(p+Vector3.up*.185f,new Vector3(.195f,.045f,.195f),new Color(.8f,.7f,.5f));
            }
            for(int side=-1;side<=1;side+=2)
            {
                Box("Rodapé",new Vector3(side*6.88f,.11f,0),new Vector3(.1f,.22f,18),wood,false);
                Box("Rodapé",new Vector3(0,.11f,side*8.88f),new Vector3(14,.22f,.1f),wood,false);
                Box("Sanca",new Vector3(0,3.14f,side*8.86f),new Vector3(14,.13f,.12f),wood,false);
            }
            var glow=new GameObject("Luz do abajur").AddComponent<Light>();
            glow.transform.position=new Vector3(-5.9f,1.53f,-5.3f);
            glow.type=LightType.Point;glow.range=4.2f;glow.color=new Color(1,.52f,.21f);glow.intensity=1.36f;
            Bounce(new Vector3(-3.6f,2.42f,7.29f),new Color(1,.74f,.49f),1.42f,5.8f);
            Bounce(new Vector3(3.56f,2.1f,7.28f),new Color(1,.83f,.59f),.97f,5.6f);
            Bounce(new Vector3(4.65f,2.3f,2.03f),new Color(.49f,.68f,1),.7f,7.4f);
            Bounce(new Vector3(-1.7f,1.68f,2.6f),new Color(1,.86f,.7f),.49f,5f);
            Player=Actor("MARLEY",new Vector3(0,0,-4),0).transform.parent;
            Controller=Player.gameObject.AddComponent<CharacterController>(); Controller.height=1.9f;
            Controller.center=new Vector3(0,.95f,0); Controller.radius=.25f; Controller.stepOffset=.28f; Controller.skinWidth=.035f;
            Actor("AMARIC",new Vector3(0,0,5.75f),180).Seated=true;
            Actor("JOSIAS",new Vector3(-1.8f,0,4.2f),90).Seated=true;
            // Each actor loads a distinct Blender-authored mesh and identity.
            Actor("MARQUISE",new Vector3(1.8f,0,4.2f),-90).Seated=true;
            var cam=new GameObject("Câmera").AddComponent<Camera>();cam.tag="MainCamera";
            cam.nearClipPlane=.08f;cam.farClipPlane=120;cam.fieldOfView=55;cam.backgroundColor=new Color(.08f,.1f,.15f);
            cam.gameObject.AddComponent<AudioListener>();
            foreach(var item in gameObject.scene.GetRootGameObjects())
                if(item!=Home && item!=cam.gameObject && item!=Player.gameObject && !existing.Contains(item))
                    item.transform.SetParent(Home.transform,true);
        }
        static void Bounce(Vector3 position,Color tint,float power,float range)
        {
            var light=new GameObject("Luz refletida").AddComponent<Light>();
            light.type=LightType.Point;light.transform.position=position;light.color=tint;light.range=range;light.intensity=power;
        }
        MarleyBody Actor(string name,Vector3 p,float angle)
        {
            var id=name.Substring(0,1)+name.Substring(1).ToLowerInvariant();
            var prefab=Resources.Load<GameObject>("CharacterPrefabs/"+id);
            var root=prefab?Instantiate(prefab):new GameObject(name);
            root.transform.position=p;root.transform.rotation=Quaternion.Euler(0,angle,0);root.layer=2;
            if(prefab){
                var body=root.GetComponentInChildren<MarleyBody>();Actors[name]=body;return body;
            }
            var visual=new GameObject("Visual "+name);visual.transform.SetParent(root.transform,false);visual.transform.localRotation=Quaternion.Euler(0,180,0);
            var b=visual.AddComponent<MarleyBody>();b.Build(name.Substring(0,1)+name.Substring(1).ToLowerInvariant());Actors[name]=b; return b;
        }
        static void Dish(Vector3 p,Vector3 scale,Color color)
        {
            var o=GameObject.CreatePrimitive(PrimitiveType.Cylinder);o.transform.position=p;o.transform.localScale=scale;
            var mat=Material(color);mat.EnableKeyword("_EMISSION");mat.SetColor("_EmissionColor",new Color(1,.79f,.52f));
            var rd=o.GetComponent<Renderer>();rd.sharedMaterial=mat;rd.shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;Destroy(o.GetComponent<Collider>());
        }
    }
}
