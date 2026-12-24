using System;
using UnityEngine;
using UnityEditor;
using System.IO;
using Object=UnityEngine.Object;
namespace Cinzas.Prototype.Editor
{
    public static class CharacterLibrary
    {
        const string Dir="Assets/Resources/CharacterPrefabs";
        const string Anim="Assets/Animations";
        public static T Keep<T>(T source,string path) where T:Object
        {
            T saved=AssetDatabase.LoadAssetAtPath<T>(path);
            if(!saved){saved=Object.Instantiate(source);AssetDatabase.CreateAsset(saved,path);}
            else {EditorUtility.CopySerialized(source,saved);EditorUtility.SetDirty(saved);}
            return saved;
        }
        [MenuItem("Cinzas/Guardar personagens e animações")]
        public static void Export()
        {
            Directory.CreateDirectory(Dir);Directory.CreateDirectory(Anim);
            AssetDatabase.Refresh();
            foreach(var name in new[]{"Marley","Amaric","Marquise","Josias"})
            {
                var root=new GameObject(name);var visual=new GameObject("Corpo");
                visual.transform.SetParent(root.transform,false);visual.transform.localRotation=Quaternion.Euler(0,180,0);
                var body=visual.AddComponent<MarleyBody>();body.Build(name);
                var skin=body.GetComponent<SkinnedMeshRenderer>();
                skin.sharedMesh=Keep(skin.sharedMesh,Dir+"/"+name+".asset");
                var initial=skin.sharedMaterial;
                skin.sharedMaterial=Keep(initial,Dir+"/"+name+".mat");Object.DestroyImmediate(initial);
                var prefab=PrefabUtility.SaveAsPrefabAsset(root,Dir+"/"+name+".prefab");
                if(!prefab || prefab.GetComponentInChildren<MarleyBody>().Bones.Length!=35)throw new Exception(name);
                foreach(string clipName in new[]{"Repouso","Caminhar","Correr","Sentar","Sentado","Conversa"})
                    Bake(root.transform,body,name,clipName);
                Object.DestroyImmediate(root);
                Debug.Log("PERSONAGEM_OK "+name);
            }
            AssetDatabase.SaveAssets();
        }
        static void Bake(Transform root,MarleyBody body,string name,string motion)
        {
            float duration=motion=="Caminhar"?.78f:motion=="Correr"?.56f:motion=="Sentar"?.74f:3f;
            int n=Mathf.RoundToInt(30*duration);
            var bones=body.Bones;
            var clip=new AnimationClip{name=name+"_"+motion,frameRate=30f};
            var rot=new Quaternion[bones.Length,n+1];var pos=new Vector3[n+1];
            for(int i=0;i<=n;i++){
                body.Sample(motion,(float)i/n);
                pos[i]=bones[0].localPosition;
                for(int j=0;j<bones.Length;j++)rot[j,i]=bones[j].localRotation;
            }
            for(int j=0;j<bones.Length;j++){
                var path=AnimationUtility.CalculateTransformPath(bones[j],root);
                for(int axis=0;axis<(j==0?7:4);axis++){
                    var keys=new Keyframe[n+1];
                    for(int i=0;i<=n;i++)keys[i]=new Keyframe(i/30f,axis<4?rot[j,i][axis]:pos[i][axis-4]);
                    var curve=new AnimationCurve(keys);
                    for(int i=0;i<=n;i++)curve.SmoothTangents(i,0);
                    clip.SetCurve(path,typeof(Transform),(axis<4?"localRotation.":"localPosition.")+"xyzwxyz"[axis],curve);
                }
            }
            clip.EnsureQuaternionContinuity();
            var options=AnimationUtility.GetAnimationClipSettings(clip);
            options.loopTime=motion!="Sentar";AnimationUtility.SetAnimationClipSettings(clip,options);
            Keep(clip,Anim+"/"+clip.name+".anim");
            Object.DestroyImmediate(clip);
        }
    }
}
