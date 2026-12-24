using System;
using System.IO;
using System.Collections.Generic;
using UnityEngine;

namespace Cinzas.Prototype
{
    // Original Cinzas figures generated in Blender by tools/build_characters.py.
    public sealed class MarleyBody : MonoBehaviour
    {
        [Serializable] sealed class MeshData
        {
            public string pos, nor, uv, idx, ossos, pesos, colors;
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
        MeshData data;
        Mesh mesh;
        string identity;
        static readonly Dictionary<string, MeshData> dataCache = new Dictionary<string, MeshData>();
        static readonly Dictionary<string, Mesh> meshCache = new Dictionary<string, Mesh>();
        Material material;

        public void Build(string characterName)
        {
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
            skin.localBounds = new Bounds(Vector3.zero, new Vector3(3, 3, 3));
            material = new Material(Shader.Find("Cinzas/Character"));
            material.mainTexture = Resources.Load<Texture2D>("Characters/Fios");
            if (!material.mainTexture) throw new InvalidOperationException("Textura de cabelo ausente");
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
            byte[] paint=Convert.FromBase64String(data.colors);
            byte[] bones = Convert.FromBase64String(data.ossos), w = Convert.FromBase64String(data.pesos);
            using (var p = new BinaryReader(new MemoryStream(Convert.FromBase64String(data.pos))))
            using (var normal = new BinaryReader(new MemoryStream(Convert.FromBase64String(data.nor))))
            using (var uv = new BinaryReader(new MemoryStream(Convert.FromBase64String(data.uv))))
            for (int i = 0; i < n; i++)
            {
                positions[i] = new Vector3(p.ReadSingle(), p.ReadSingle(), -p.ReadSingle());
                normals[i] = new Vector3(normal.ReadSByte(), normal.ReadSByte(), -normal.ReadSByte()).normalized;
                uvs[i] = new Vector2(uv.ReadUInt16()/65535f, 1f-uv.ReadUInt16()/65535f);
                int j = i*4;
                colors[i] = new Color32(paint[j], paint[j+1], paint[j+2], paint[j+3]);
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
            // Keep the hip above the 51 cm seat. Shorter legs slope down to the floor.
            float hip = .51f + data.joints[0].y*.105f;
            float thigh = data.joints[9].y-data.joints[10].y;
            float drop = Mathf.Clamp((hip-data.joints[10].y)/thigh,0,.48f);
            float flex = Mathf.Acos(drop)*Mathf.Rad2Deg;
            Bones[0].localPosition = Reflect(data.joints[0]) + Vector3.up * (Seated ? hip-data.joints[0].y : Mathf.Sin(phase*2)*.012f*Mathf.Clamp01(Speed));
            if(Seated) Bones[0].localPosition += Vector3.back * (identity=="Marquise" ? .128f : identity=="Josias" ? .076f : .125f);
            float stride = Mathf.Sin(phase)*Mathf.Min(Speed*12, 35);
            Rotate(9, Seated ? -flex : stride); Rotate(12, Seated ? -flex : -stride);
            Rotate(10, Seated ? flex : Mathf.Max(0,-stride)); Rotate(13, Seated ? flex : Mathf.Max(0,stride));
            if(identity=="Josias") { Rotate(1,6); Rotate(2,-4); }
            // Rest fingertips on the 86 cm tabletop. Shorter arms need more elbow flexion.
            float arm = identity=="Josias" ? 38f : identity=="Marquise" ? 35f : 32f;
            float elbow = identity=="Josias" ? 61.5f : identity=="Marquise" ? 60.5f : identity=="Amaric" ? 56f : 55f;
            Rotate(3, Seated ? -arm : -stride*.65f); Rotate(6, Seated ? -arm : stride*.65f);
            Rotate(4, Seated ? -elbow : -6); Rotate(7, Seated ? -elbow : -6);
            if(Seated)
            {
                // Turn the palms towards the table, with a slight inward angle.
                Bones[5].localRotation=Quaternion.Euler(0,-66,9);
                Bones[8].localRotation=Quaternion.Euler(0,66,-9);
            }
            float gesture = Mathf.Sin(Time.time*2.8f);
            if (Talking) { Rotate(6,-arm-3+gesture*2); Rotate(7,-elbow-5); Rotate(2,gesture*2); }
            if (Gesture.Contains("comer") || Gesture.Contains("beber"))
            { Rotate(6,-38); Rotate(7,-90-gesture*18); Rotate(2,5+gesture*3); }
            if (Gesture.Contains("servir")) { Rotate(3,-56); Rotate(4,-elbow+18); }
            if (Gesture.Contains("risada")) Rotate(1,Mathf.Sin(Time.time*8)*2);
        }
        void Rotate(int i, float x) => Bones[i].localRotation=Quaternion.Euler(-x,0,0);
        void OnDestroy() { if (material != null) Destroy(material); }
    }
}
