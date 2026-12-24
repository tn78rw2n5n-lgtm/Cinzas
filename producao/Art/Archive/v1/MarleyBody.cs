using System;
using System.IO;
using System.Collections.Generic;
using UnityEngine;

namespace Cinzas.Prototype
{
    // Original Mint mesh and generated 35-bone rig from Cinzas (CC0).
    public sealed class MarleyBody : MonoBehaviour
    {
        [Serializable] sealed class MeshData
        {
            public string pos, nor, uv, idx, zonas, ossos, pesos, colors;
            public int verts, tris;
            public string[] names;
            public int[] parents;
            public Vector3[] joints;
        }
        public Transform[] Bones { get; private set; }
        public bool Seated, Talking;
        public float Speed;
        public string Gesture = "";
        float phase;
        Color shirt;
        MeshData data;
        Mesh mesh;
        string identity;
        static readonly Dictionary<string, MeshData> dataCache = new Dictionary<string, MeshData>();
        static readonly Dictionary<string, Mesh> meshCache = new Dictionary<string, Mesh>();
        Material material;

        public void Build(Color shirtColor, string characterName)
        {
            shirt = shirtColor;
            identity=characterName;
            if(!dataCache.TryGetValue(identity,out data))
            {
                var resource=Resources.Load<TextAsset>("Characters/"+identity);
                if(resource==null) throw new InvalidOperationException("Modelo ausente: "+identity);
                data=JsonUtility.FromJson<MeshData>(resource.text);dataCache[identity]=data;
            }
            Bones = new Transform[data.names.Length];
            for (int i = 0; i < Bones.Length; i++)
            {
                Bones[i] = new GameObject(data.names[i]).transform;
                Bones[i].SetParent(data.parents[i] < 0 ? transform : Bones[data.parents[i]], false);
                Vector3 p = Reflect(data.joints[i]);
                Bones[i].localPosition = data.parents[i] < 0 ? p : p - Reflect(data.joints[data.parents[i]]);
            }
            if(!meshCache.TryGetValue(identity,out mesh)){mesh=Decode();meshCache[identity]=mesh;}
            var skin = gameObject.AddComponent<SkinnedMeshRenderer>();
            skin.sharedMesh = mesh;
            skin.bones = Bones;
            skin.rootBone = Bones[0];
            skin.localBounds = new Bounds(new Vector3(0, 1, 0), new Vector3(3, 3, 3));
            material = new Material(Shader.Find("Cinzas/Body"));
            material.SetColor("_Shirt", shirt);
            material.SetFloat("_VertexColors",string.IsNullOrEmpty(data.colors)?0:1);
            skin.sharedMaterial = material;
            SetLayer(transform, 2);
        }
        static Vector3 Reflect(Vector3 p) => new Vector3(p.x, p.y, -p.z);
        static void SetLayer(Transform t, int layer)
        {
            t.gameObject.layer = layer;
            foreach (Transform child in t) SetLayer(child, layer);
        }
        Mesh Decode()
        {
            var result = new Mesh { name = identity + " / Blender / 35 bones", indexFormat = UnityEngine.Rendering.IndexFormat.UInt32 };
            int n = data.verts;
            var positions = new Vector3[n]; var normals = new Vector3[n];
            var uvs = new Vector2[n]; var colors = new Color[n]; var weights = new BoneWeight[n];
            byte[] zones = Convert.FromBase64String(data.zonas);
            byte[] paint=string.IsNullOrEmpty(data.colors)?null:Convert.FromBase64String(data.colors);
            byte[] bones = Convert.FromBase64String(data.ossos), w = Convert.FromBase64String(data.pesos);
            using (var p = new BinaryReader(new MemoryStream(Convert.FromBase64String(data.pos))))
            using (var normal = new BinaryReader(new MemoryStream(Convert.FromBase64String(data.nor))))
            using (var uv = new BinaryReader(new MemoryStream(Convert.FromBase64String(data.uv))))
            for (int i = 0; i < n; i++)
            {
                positions[i] = new Vector3(p.ReadInt16(), p.ReadInt16(), -p.ReadInt16()) / 1000f;
                normals[i] = new Vector3(normal.ReadSByte(), normal.ReadSByte(), -normal.ReadSByte()).normalized;
                uvs[i] = new Vector2(uv.ReadUInt16()/65535f, 1f-uv.ReadUInt16()/65535f);
                colors[i] = paint==null?new Color(zones[i*3]/5f, zones[i*3+1]/5f, zones[i*3+2]/255f):new Color(paint[i*4]/255f,paint[i*4+1]/255f,paint[i*4+2]/255f,1);
                int j = i*4;
                float total = Mathf.Max(1, w[j]+w[j+1]+w[j+2]+w[j+3]);
                weights[i] = new BoneWeight { boneIndex0=bones[j], boneIndex1=bones[j+1], boneIndex2=bones[j+2], boneIndex3=bones[j+3],
                    weight0=w[j]/total, weight1=w[j+1]/total, weight2=w[j+2]/total, weight3=w[j+3]/total };
            }
            var indices = new int[data.tris*3];
            using (var r = new BinaryReader(new MemoryStream(Convert.FromBase64String(data.idx))))
            for (int i=0; i<indices.Length; i+=3)
            {
                indices[i]=(int)r.ReadUInt32(); indices[i+2]=(int)r.ReadUInt32(); indices[i+1]=(int)r.ReadUInt32();
            }
            var binds = new Matrix4x4[data.joints.Length];
            for (int i=0;i<binds.Length;i++) binds[i]=Matrix4x4.Translate(-Reflect(data.joints[i]));
            result.vertices=positions; result.normals=normals; result.uv=uvs; result.colors=colors;
            result.triangles=indices; result.boneWeights=weights; result.bindposes=binds; result.RecalculateBounds();
            return result;
        }
        void LateUpdate()
        {
            if (Bones == null) return;
            phase += Time.deltaTime * Mathf.Lerp(1.8f, 8f, Mathf.Clamp01(Speed/3f));
            for (int i=0;i<Bones.Length;i++) Bones[i].localRotation=Quaternion.identity;
            Bones[0].localPosition = Reflect(data.joints[0]) + Vector3.up * (Seated ? .5f-data.joints[0].y : Mathf.Sin(phase*2)*.012f*Mathf.Clamp01(Speed));
            float stride = Mathf.Sin(phase)*Mathf.Min(Speed*12, 35);
            Rotate(9, Seated ? -82 : stride); Rotate(12, Seated ? -82 : -stride);
            Rotate(10, Seated ? 88 : Mathf.Max(0,-stride)); Rotate(13, Seated ? 88 : Mathf.Max(0,stride));
            if(identity=="Josias") Rotate(1,9);
            Rotate(3, Seated ? -28 : -stride*.65f); Rotate(6, Seated ? -28 : stride*.65f);
            Rotate(4, Seated ? -65 : -12); Rotate(7, Seated ? -65 : -12);
            float gesture = Mathf.Sin(Time.time*2.8f);
            if (Talking) { Rotate(6,-35+gesture*9); Rotate(7,-55); Rotate(2,gesture*2); }
            if (Gesture.Contains("comer") || Gesture.Contains("beber"))
            { Rotate(6,-38); Rotate(7,-90-gesture*18); Rotate(2,5+gesture*3); }
            if (Gesture.Contains("servir")) { Rotate(3,-65); Rotate(4,-22); }
            if (Gesture.Contains("risada")) Rotate(1,Mathf.Sin(Time.time*8)*2);
        }
        void Rotate(int i, float x) => Bones[i].localRotation=Quaternion.Euler(-x,0,0);
        void OnDestroy() { if (material != null) Destroy(material); }
    }
}
