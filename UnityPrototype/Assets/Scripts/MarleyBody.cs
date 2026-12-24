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
        [field: SerializeField] public Transform[] Bones { get; private set; }
        [SerializeField] Vector3[] joints;
        public bool Seated, Talking;
        public float Speed;
        public string Gesture = "";
        MeshData data;
        Mesh mesh;
        [SerializeField] string identity;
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
            joints=data.joints;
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
            var atlas = Resources.Load<Texture2D>("Characters/Family");
            if (!atlas) throw new InvalidOperationException("Atlas de rostos ausente");
            material.SetTexture("_FaceTex", atlas);
            var fibers=Resources.Load<Texture2D>("Characters/Fibers");
            if (!fibers) throw new InvalidOperationException("Textura de tecido e cabelo ausente");
            material.SetTexture("_Fibers",fibers);
            material.SetTexture("_Shirts",Resources.Load<Texture2D>("Characters/Shirts"));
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
        // Coordinates are local to the skin. The visual looks down -Z, the prefab down +Z.
        const float Tau=2*Mathf.PI;
        float stridePhase, seat, talk, amount, pace, eating, serving, laughing, elapsed;
        bool initialized, samplingSit;
        public void ResetPose(){seat=0;talk=0;amount=0;pace=0;eating=0;serving=0;laughing=0;Speed=0;look=0;}
        public bool Tense;
        public float LookYaw;
        float look;
        float Size => joints[0].y/.912f;
        float CycleLength(float sprint) => Mathf.Lerp(1.35f,2.23f,sprint)*Size;
        void LateUpdate()
        {
            if(Bones==null || Bones.Length!=35 || joints==null || joints.Length!=35)return;
            float dt=Time.deltaTime;
            if(!initialized){seat=Seated?1:0;initialized=true;}
            elapsed+=dt;
            seat=Mathf.MoveTowards(seat,Seated?1:0,dt*1.36f);
            pace=Mathf.InverseLerp(2.25f,4.1f,Speed);
            amount=Mathf.MoveTowards(amount,Mathf.Clamp01(Speed/.85f),dt*6);
            stridePhase=Mathf.Repeat(stridePhase+dt*Speed/CycleLength(pace),1);
            talk=Mathf.MoveTowards(talk,Talking?1:0,dt*4.8f);
            eating=Mathf.MoveTowards(eating,Gesture.Contains("comer")||Gesture.Contains("beber")?1:0,dt*2.1f);
            serving=Mathf.MoveTowards(serving,Gesture.Contains("servir")?1:0,dt*2.6f);
            laughing=Mathf.MoveTowards(laughing,Gesture.Contains("risada")?1:0,dt*4);
            look=Mathf.Lerp(look,LookYaw,1-Mathf.Exp(-5*dt));
            Pose(stridePhase,amount,pace,seat,talk,elapsed);
        }
        // The editor also samples this function to make reusable in-place animation clips.
        public void Sample(string clip,float unit)
        {
            bool walk=clip=="Caminhar" || clip=="Correr";
            samplingSit=clip=="Sentar";
            bool sit=clip=="Conversa" || clip=="Sentado";
            Pose(unit,walk?1:0,clip=="Correr"?1:0,sit?1:clip=="Sentar"?unit:0,clip=="Conversa"?1:0,unit*3);
        }
        void Pose(float cycle,float moving,float sprint,float sitting,float speak,float time)
        {
            float s=Mathf.SmoothStep(0,1,sitting);
            float walk=moving*(1-s),wave=Mathf.Cos(Tau*cycle);
            float breath=Mathf.Sin(Tau*time/3),beat=Mathf.Sin(Tau*time);
            float shift=Mathf.Sin(s*Mathf.PI);
            float hip=.51f+joints[0].y*.105f;
            float reach=identity=="Marquise"?.128f:identity=="Josias"?.076f:.125f;
            float down=walk*Size*(.029f+.048f*wave*wave+.042f*sprint);
            // Sit back while keeping the feet ahead of the chair and planted on the floor.
            float forward=Mathf.Sqrt(Mathf.Max(0,(joints[9]-joints[10]).sqrMagnitude-Mathf.Pow(hip-joints[10].y,2)))-.014f;
            float offset=Seated || samplingSit ? reach+forward*(1-s) : s*reach;
            Bones[0].localPosition=Reflect(joints[0])+new Vector3(-.022f*walk*Mathf.Sin(Tau*cycle),
                (hip-joints[0].y)*s-down,-offset);
            Bones[0].localRotation=Quaternion.identity;
            Leg(9,Mathf.Repeat(cycle,1),walk,sprint,down,s,hip,forward);
            Leg(12,Mathf.Repeat(cycle+.5f,1),walk,sprint,down,s,hip,forward);
            float lean=(identity=="Josias"?6:0)+(Tense?6:0)+walk*(3+9*sprint)+shift*15;
            Bones[1].localRotation=Quaternion.Euler(-lean+breath*.76f+laughing*beat*2,walk*wave*6+look*.15f,walk*wave*1.7f);
            Bones[2].localRotation=Quaternion.Euler(lean*.68f-breath*.6f+speak*beat*2.7f-eating*8,
                -walk*wave*4+look*.85f+breath*1.8f,speak*breath*2);
            float arm=identity=="Josias"?38:identity=="Marquise"?35:32;
            float elbow=identity=="Josias"?61.5f:identity=="Marquise"?60.5f:identity=="Amaric"?56:55;
            for(int side=0;side<2;side++)
            {
                int shoulder=3+side*3;float sign=side==0?-1:1;
                float swing=sign*wave*walk*(19+15*sprint);
                float lift=side==1?speak*(4+3*beat):serving*21;
                float bend=side==1?speak*(9+5*breath):serving*(-17);
                if(side==1){lift+=eating*6;bend+=eating*(39+5*beat);}
                float u=Mathf.Lerp(1+swing+sprint*walk*10+shift*25,arm+lift,s);
                float fore=Mathf.Lerp(7+walk*(9+sprint*39)+swing*.26f,elbow+bend,s);
                Bones[shoulder].localRotation=Quaternion.Euler(u,sign*s*9,sign*(1.2f+walk*2+shift*4));
                Bones[shoulder+1].localRotation=Quaternion.Euler(fore,0,0);
                Bones[shoulder+2].localRotation=Quaternion.Euler(1.5f*walk*wave,sign*s*(62-eating*32),-sign*s*7);
                for(int k=0;k<10;k++)
                {
                    float curl=(3+walk*(7+sprint*12)+s*(2+eating*12))*(k<2?.3f:1);
                    Bones[15+side*10+k].localRotation=Quaternion.Euler(0,0,-sign*curl);
                }
            }
        }
        void Leg(int root,float phase,float move,float run,float down,float s,float seatHeight,float forward)
        {
            Vector3 A=joints[root],B=joints[root+1],C=joints[root+2];
            float upper=new Vector2(A.y-B.y,B.z-A.z).magnitude;
            float lower=new Vector2(B.y-C.y,C.z-B.z).magnitude;
            float contact=Mathf.Lerp(.53f,.355f,run);
            float half=CycleLength(run)*contact*.5f;
            float swing=Mathf.Clamp01((phase-contact)/(1-contact));
            float step=phase<contact ? half-phase*CycleLength(run) : Mathf.Lerp(-half,half,Mathf.SmoothStep(0,1,swing));
            float lift=Size*(.115f+.16f*run)*Mathf.Pow(Mathf.Sin(Mathf.PI*swing),2);
            float fwd=C.z-A.z+move*step+s*forward;
            float vertical=Mathf.Lerp(A.y,seatHeight,s)-C.y-down-move*lift;
            float d=Mathf.Min(Mathf.Sqrt(vertical*vertical+fwd*fwd),upper+lower-.00005f);
            float theta=Mathf.Atan2(fwd,vertical)+Mathf.Acos(Mathf.Clamp((upper*upper+d*d-lower*lower)/(2*upper*d),-1,1));
            float knee=Mathf.Acos(Mathf.Clamp((d*d-upper*upper-lower*lower)/(2*upper*lower),-1,1));
            float a0=Mathf.Atan2(B.z-A.z,A.y-B.y),b0=Mathf.Atan2(C.z-B.z,B.y-C.y);
            float hipAngle=Mathf.Rad2Deg*(theta-a0);
            float shinAngle=Mathf.Rad2Deg*(a0-b0-knee);
            Bones[root].localRotation=Quaternion.Euler(hipAngle,0,0);
            Bones[root+1].localRotation=Quaternion.Euler(shinAngle,0,0);
            float toe=-move*14*Mathf.Sin(swing*Tau)*Mathf.Pow(Mathf.Sin(swing*Mathf.PI),2);
            Bones[root+2].localRotation=Quaternion.Euler(toe-hipAngle-shinAngle,0,0);
        }
        void OnDestroy(){if(Application.isPlaying && material) Destroy(material);}
    }
}
