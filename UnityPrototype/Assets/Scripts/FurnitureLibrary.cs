using System;
using System.Collections.Generic;
using UnityEngine;
namespace Cinzas.Prototype
{
    // Runtime meshes exported from the actual beveled Blender models.
    public static class FurnitureLibrary
    {
        [Serializable] public sealed class Paint { public float r,g,b,a; }
        [Serializable] public sealed class Part { public Vector3 position,scale,rotation; public Paint color; public string kind; public bool solid; }
        [Serializable] public sealed class Model { public string name;public Part[] parts; }
        [Serializable] public sealed class Instance { public string model;public Vector3 position;public float yaw; }
        [Serializable] public sealed class Catalog { public Model[] models; public Instance[] instances; }
        [Serializable] sealed class Geometry { public Vector3[] vertices,normals; public int[] triangles;public Color[] colors; }
        static readonly Dictionary<string,Mesh> meshes=new Dictionary<string,Mesh>();
        static Material paint;
        public static Catalog LoadCatalog()=>JsonUtility.FromJson<Catalog>(Resources.Load<TextAsset>("Furniture/Catalog").text);
        public static GameObject Create(Model model, bool usePrefab=true)
        {
            if(usePrefab){var prefab=Resources.Load<GameObject>("FurniturePrefabs/"+model.name);if(prefab!=null)return UnityEngine.Object.Instantiate(prefab);}
            if(paint==null){paint=new Material(Shader.Find("Cinzas/Body")){name="Furniture VertexPaint"};paint.SetFloat("_VertexColors",1);}
            if(!meshes.TryGetValue(model.name,out Mesh mesh))
            {
                var resource=Resources.Load<TextAsset>("Furniture/"+model.name);
                if(resource==null)throw new InvalidOperationException("Móvel ausente: "+model.name);
                var geo=JsonUtility.FromJson<Geometry>(resource.text);
                mesh=new Mesh{name=model.name+" / Blender",indexFormat=UnityEngine.Rendering.IndexFormat.UInt32};
                mesh.vertices=geo.vertices;mesh.normals=geo.normals;mesh.triangles=geo.triangles;mesh.colors=geo.colors;mesh.RecalculateBounds();
                meshes[model.name]=mesh;
            }
            var root=new GameObject(model.name);root.AddComponent<MeshFilter>().sharedMesh=mesh;
            root.AddComponent<MeshRenderer>().sharedMaterial=paint;
            foreach(var part in model.parts)
            {
                if(!part.solid)continue;
                var collider=new GameObject("Colisão");collider.transform.SetParent(root.transform,false);
                collider.transform.localPosition=part.position;collider.transform.localRotation=Quaternion.Euler(part.rotation);
                collider.AddComponent<BoxCollider>().size=part.scale;
            }
            return root;
        }
        public static void Furnish()
        {
            var cat=LoadCatalog();var models=new Dictionary<string,Model>();foreach(var m in cat.models)models[m.name]=m;
            var house=new GameObject("Mobiliário reutilizável / Blender");
            var wood=new Material(Shader.Find("Cinzas/Surface"));
            wood.SetFloat("_Kind",3);
            foreach(var i in cat.instances)
            {
                var item=Create(models[i.model]);item.transform.SetParent(house.transform,false);
                if(i.model=="MesaJantar" || i.model=="CadeiraJantar" || i.model=="Estante")
                    item.GetComponent<MeshRenderer>().sharedMaterial=wood;
                item.transform.position=i.position;item.transform.rotation=Quaternion.Euler(0,i.yaw,0);
            }
        }
    }
}
