using System.Collections.Generic;
using UnityEngine;
namespace Cinzas.Prototype
{
    public sealed class PrototypeWorld : MonoBehaviour
    {
        public readonly Dictionary<string, MarleyBody> Actors = new Dictionary<string, MarleyBody>();
        public Transform Player;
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
            o.GetComponent<Renderer>().sharedMaterial=Material(color);
            if(!solid) Destroy(o.GetComponent<Collider>());
            return o;
        }
        public void Build()
        {
            RenderSettings.ambientMode=UnityEngine.Rendering.AmbientMode.Flat;
            RenderSettings.ambientLight=new Color(.39f,.37f,.36f);
            QualitySettings.antiAliasing=4;
            RenderSettings.fog=true; RenderSettings.fogColor=new Color(.11f,.15f,.22f);
            RenderSettings.fogDensity=.012f;
            var sun=new GameObject("Luar").AddComponent<Light>(); sun.type=LightType.Directional;
            sun.color=new Color(.5f,.65f,1); sun.intensity=.29f; sun.transform.rotation=Quaternion.Euler(35,-30,0);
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
            foreach(var p in new[]{new Vector3(0,2.75f,4.2f),new Vector3(-3,2.75f,-3)})
            {
                var l=new GameObject("Luz quente").AddComponent<Light>(); l.type=LightType.Point;
                l.transform.position=p; l.color=new Color(1,.76f,.49f);l.intensity=1.12f;l.range=12;l.shadows=LightShadows.Soft;
                Dish(p,new Vector3(.45f,.13f,.45f),new Color(.8f,.7f,.5f));
            }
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
        }
        MarleyBody Actor(string name,Vector3 p,float angle)
        {
            var root=new GameObject(name);root.transform.position=p;root.transform.rotation=Quaternion.Euler(0,angle,0);root.layer=2;
            var visual=new GameObject("Visual "+name);visual.transform.SetParent(root.transform,false);visual.transform.localRotation=Quaternion.Euler(0,180,0);
            var b=visual.AddComponent<MarleyBody>();b.Build(name.Substring(0,1)+name.Substring(1).ToLowerInvariant());Actors[name]=b; return b;
        }
        static void Dish(Vector3 p,Vector3 scale,Color color)
        {
            var o=GameObject.CreatePrimitive(PrimitiveType.Cylinder);o.transform.position=p;o.transform.localScale=scale;
            o.GetComponent<Renderer>().sharedMaterial=Material(color);Destroy(o.GetComponent<Collider>());
        }
        static void Seat(Vector3 p,float yaw)
        {
            var seat=Box("Cadeira",p+Vector3.up*.46f,new Vector3(.62f,.1f,.62f),new Color(.23f,.12f,.065f));
            var back=Box("Encosto cadeira",p+Quaternion.Euler(0,yaw,0)*new Vector3(0,.95f,-.32f),new Vector3(.62f,.9f,.08f),new Color(.23f,.12f,.065f));
            back.transform.rotation=Quaternion.Euler(0,yaw,0);
            foreach(float x in new[]{-.25f,.25f})foreach(float z in new[]{-.25f,.25f})
                Box("Pé cadeira",p+new Vector3(x,.22f,z),new Vector3(.06f,.44f,.06f),new Color(.23f,.12f,.065f));
        }
    }
}
