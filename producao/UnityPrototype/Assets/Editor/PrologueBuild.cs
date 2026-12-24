using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEditor.Build.Reporting;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using Object=UnityEngine.Object;

namespace Cinzas.Prototype.Editor
{
    [Unity.Scripting.LifecycleManagement.NoAutoStaticsCleanup]
    public static class PrologueBuild
    {
        public const string ScenePath="Assets/Scenes/Prologo.unity";
        const string Dir="Assets/Prologo/";
        const string MainScene="Assets/Scenes/Prototype.unity";
        static T Asset<T>(T data,string name) where T:Object
        {
            string path=Dir+name;
            T old=AssetDatabase.LoadAssetAtPath<T>(path);
            if(old==null){AssetDatabase.CreateAsset(data,path);return data;}
            EditorUtility.CopySerialized(data,old);
            EditorUtility.SetDirty(old);
            Object.DestroyImmediate(data);
            return old;
        }
        static BinaryReader r;
        static int Int()=>r.ReadInt32();
        static float F()=>r.ReadSingle();
        static Vector3 V()=>new Vector3(F(),F(),F());
        static string Str()=>Encoding.UTF8.GetString(r.ReadBytes(Int()));
        static Transform[] nodes;
        static Material[] materials;
        static int[] meshId,skinId;
        static Transform[][] bones;
        static Matrix4x4[][] poses;
        static string[][] morphs;
        static void Surfaces()
        {
            materials=new Material[Int()];
            var shader=Shader.Find("Cinzas/Copa");
            if(!shader)throw new InvalidDataException("Shader da copa ausente");
            for(int i=0;i<materials.Length;i++)
            {
                Material m=new Material(shader){name=Str()};
                m.color=new Color(F(),F(),F(),F()).gamma;
                m.SetColor("_Light",new Color(F(),F(),F(),0));
                string path=Str();
                if(path!="") {
                    var tex=AssetDatabase.LoadAssetAtPath<Texture2D>(Dir+"Mapas/"+path);
                    if(!tex)throw new InvalidDataException(path);
                    m.mainTexture=tex;
                }
                materials[i]=Asset(m,"Materiais/M"+i.ToString("D2")+".mat");
            }
        }
        static void Hierarchy(Transform root)
        {
            int count=Int();
            nodes=new Transform[count];meshId=new int[count];skinId=new int[count];
            var parents=new int[count];
            for(int i=0;i<count;i++)
            {
                Transform t=nodes[i]=new GameObject(Str()).transform;
                parents[i]=Int();meshId[i]=Int();skinId[i]=Int();
                t.localPosition=V();t.localRotation=new Quaternion(F(),F(),F(),F());t.localScale=V();
            }
            for(int i=0;i<count;i++) {
                var parent=parents[i]<0?root:nodes[parents[i]];
                if(parent.Find(nodes[i].name))nodes[i].name+="_"+i;
                nodes[i].SetParent(parent,false);
            }
            bones=new Transform[Int()][];poses=new Matrix4x4[bones.Length][];
            for(int s=0;s<bones.Length;s++){
                int n=Int();
                bones[s]=new Transform[n]; poses[s]=new Matrix4x4[n];
                for(int j=0;j<n;j++)bones[s][j]=nodes[Int()];
                for(int j=0;j<n;j++)for(int k=0;k<16;k++)poses[s][j][k]=F();
            }
        }
        static void Geometry()
        {
            int n=Int();morphs=new string[n][];
            for(int id=0;id<n;id++)
            {
                int node=Array.IndexOf(meshId,id), sk=skinId[node];
                var go=nodes[node].gameObject;
                var mesh=new Mesh{name=go.name};
                var p=new List<Vector3>();var norm=new List<Vector3>();var uv=new List<Vector2>();
                var weights=new List<BoneWeight>();
                var shapes=morphs[id]=new string[Int()];
                var deltas=new List<Vector3>[shapes.Length];
                for(int b=0;b<shapes.Length;b++){shapes[b]=Str();deltas[b]=new List<Vector3>();}
                int parts=Int();
                var mats=new Material[parts];var faces=new int[parts][];
                for(int j=0;j<parts;j++){
                    mats[j]=materials[Int()];
                    int v=Int(),start=p.Count;
                    for(int k=0;k<v;k++)p.Add(V());
                    for(int k=0;k<v;k++)norm.Add(V());
                    for(int k=0;k<v;k++)uv.Add(new Vector2(F(),F()));
                    if(Int()!=0){
                        byte[] jt=r.ReadBytes(v*4);
                        for(int k=0;k<v;k++)weights.Add(new BoneWeight{
                          boneIndex0=jt[4*k],boneIndex1=jt[4*k+1],boneIndex2=jt[4*k+2],boneIndex3=jt[4*k+3],
                          weight0=F(),weight1=F(),weight2=F(),weight3=F()});
                    }
                    for(int b=0;b<shapes.Length;b++)for(int k=0;k<v;k++)deltas[b].Add(V());
                    var idx=faces[j]=new int[Int()];
                    for(int k=0;k<idx.Length;k++)idx[k]=start+Int();
                }
                if(p.Count>=65535)mesh.indexFormat=IndexFormat.UInt32;
                // O GLB separa as faces nas costuras UV. Mistura só as normais do rosto.
                if(go.name.Contains("head2")){
                    var sum=new Dictionary<Vector3Int,Vector3>();
                    var keys=p.Select(q=>Vector3Int.RoundToInt(q*1000)).ToArray();
                    for(int j=0;j<p.Count;j++){
                        sum.TryGetValue(keys[j],out var cur);sum[keys[j]]=cur+norm[j];
                    }
                    for(int j=0;j<p.Count;j++){
                        var softened=sum[keys[j]].normalized;
                        if(Vector3.Dot(softened,norm[j])>.45f)
                            norm[j]=Vector3.Lerp(norm[j],softened,.91f).normalized;
                    }
                }
                mesh.SetVertices(p);mesh.SetNormals(norm);mesh.SetUVs(0,uv);
                mesh.subMeshCount=parts;
                for(int k=0;k<parts;k++)mesh.SetTriangles(faces[k],k);
                if(sk>=0){mesh.bindposes=poses[sk];mesh.boneWeights=weights.ToArray();}
                for(int b=0;b<shapes.Length;b++)mesh.AddBlendShapeFrame(shapes[b],100,deltas[b].ToArray(),null,null);
                mesh.RecalculateBounds();
                mesh=Asset(mesh,"Malhas/Parte"+id.ToString("D2")+".asset");
                if(sk>=0){
                    var rend=go.AddComponent<SkinnedMeshRenderer>();
                    rend.sharedMesh=mesh;rend.bones=bones[sk];rend.rootBone=bones[sk][0];rend.updateWhenOffscreen=true;
                    rend.sharedMaterials=mats;rend.quality=SkinQuality.Bone4;
                }else{
                    go.AddComponent<MeshFilter>().sharedMesh=mesh;
                    go.AddComponent<MeshRenderer>().sharedMaterials=mats;
                }
            }
        }
        static AnimationClip Animate(Transform root)
        {
            int channels=Int();
            var clip=new AnimationClip{name="Jantar",frameRate=12};
            var curves=new List<AnimationCurve>();
            var bindings=new List<EditorCurveBinding>();
            for(int j=0;j<channels;j++)
            {
                int idx=Int();string prop=Str();
                string path=AnimationUtility.CalculateTransformPath(nodes[idx],root);
                int size=Int(),count=Int();
                float[] times=new float[count];for(int k=0;k<count;k++)times[k]=F();
                for(int ax=0;ax<size;ax++){
                    var keys=new List<Keyframe>(count);
                    float tolerance=prop=="weights"?.002f:prop=="rotation"?.000003f:.00001f;
                    for(int k=0;k<count;k++){
                        float value=F();
                        if(k>0 && k<count-1 && Mathf.Abs(keys[keys.Count-1].value-value)<tolerance)continue;
                        keys.Add(new Keyframe(times[k],value,float.PositiveInfinity,float.PositiveInfinity));
                    }
                    bool shape=prop=="weights";
                    string key=shape?"blendShape."+morphs[meshId[idx]][ax]:
                        (prop=="translation"?"m_LocalPosition.":prop=="rotation"?"m_LocalRotation.":"m_LocalScale.")+"xyzw"[ax];
                    bindings.Add(EditorCurveBinding.FloatCurve(path,shape?typeof(SkinnedMeshRenderer):typeof(Transform),key));
                    curves.Add(new AnimationCurve(keys.ToArray()));
                }
            }
            AnimationUtility.SetEditorCurves(clip,bindings.ToArray(),curves.ToArray());
            clip.EnsureQuaternionContinuity();
            if(clip.length<71||clip.length>71.2f)throw new InvalidDataException("Duração "+clip.length);
            Debug.Log("CINZAS_CLIP: "+clip.length+" s, "+curves.Count+" curvas, "+bones.Length+" esqueletos");
            return Asset(clip,"Jantar.anim");
        }
        [MenuItem("Cinzas/Importar prólogo 3D")]
        public static void Import()
        {
            if(!File.Exists("Library/Prologo.bin"))throw new FileNotFoundException("Execute Prologo/Fonte/unity.py com o Blender.");
            Directory.CreateDirectory(Dir+"Malhas");
            Directory.CreateDirectory(Dir+"Materiais");
            AssetDatabase.Refresh();
            var s=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
            var root=new GameObject("Jantar");
            AnimationClip clip;
            using(r=new BinaryReader(File.OpenRead("Library/Prologo.bin"))){
                if(Int()!=19024)throw new InvalidDataException("Versão incorreta");
                Surfaces();Hierarchy(root.transform);Geometry();clip=Animate(root.transform);
                if(r.BaseStream.Position!=r.BaseStream.Length)throw new InvalidDataException("Dados adicionais inesperados");
            }
            root.AddComponent<Animator>().applyRootMotion=false;
            AssetDatabase.SaveAssets();
            PrefabUtility.SaveAsPrefabAssetAndConnect(root,Dir+"Jantar.prefab",InteractionMode.AutomatedAction);
            var dir=new GameObject("Uma noite qualquer").AddComponent<Prologue>();
            dir.stage=root;dir.meal=clip;
            dir.script=AssetDatabase.LoadAssetAtPath<TextAsset>(Dir+"Direcao.json");
            dir.track=dir.gameObject.AddComponent<AudioSource>();
            dir.track.playOnAwake=false;dir.track.clip=AssetDatabase.LoadAssetAtPath<AudioClip>(Dir+"Ambiente.ogg");
            dir.screen=dir.gameObject.AddComponent<UnityEngine.Video.VideoPlayer>();
            dir.screen.playOnAwake=false;
            dir.lens=new GameObject("Câmera do prólogo").AddComponent<Camera>();
            dir.lens.gameObject.AddComponent<AudioListener>();
            dir.lens.tag="MainCamera";
            dir.focus=dir.lens.gameObject.AddComponent<DinnerFocus>();
            dir.focus.filter=Shader.Find("Hidden/Cinzas/FocoCopa");
            dir.lens.nearClipPlane=.022f;dir.lens.farClipPlane=36;
            dir.lens.clearFlags=CameraClearFlags.SolidColor;dir.lens.backgroundColor=Color.black;
            if(!dir.track.clip||!dir.script)throw new InvalidDataException("Áudio ou direção não encontrados");
            dir.Preview();
            EditorSceneManager.SaveScene(s,ScenePath);
            EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(ScenePath,true),new EditorBuildSettingsScene(MainScene,true)};
            AssetDatabase.SaveAssets();
            Debug.Log("CINZAS_PROLOGO_IMPORTADO");
        }
        [MenuItem("Cinzas/Compilar com prólogo")]
        public static void Build()
        {
            if(!File.Exists(ScenePath))Import();
            var report=BuildPipeline.BuildPlayer(new BuildPlayerOptions{
                scenes=new[]{ScenePath,MainScene},locationPathName="Builds/Linux/Cinzas.x86_64",
                target=BuildTarget.StandaloneLinux64,options=BuildOptions.None});
            if(report.summary.result!=BuildResult.Succeeded)throw new Exception("Build falhou: "+report.summary.result);
            Debug.Log("CINZAS_PROLOGO_BUILD_OK: "+report.summary.totalSize);
        }
        public static void ImportAndBuild(){Import();Build();}
    }
}
