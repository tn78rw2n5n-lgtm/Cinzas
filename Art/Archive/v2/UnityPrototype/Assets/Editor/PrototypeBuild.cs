using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEditor.Build.Reporting;
using UnityEngine;
namespace Cinzas.Prototype.Editor
{
    public static class PrototypeBuild
    {
        const string ScenePath="Assets/Scenes/Prototype.unity";
        [MenuItem("Cinzas/Preparar cena")]
        public static void Prepare()
        {
            Directory.CreateDirectory("Assets/Scenes");
            var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
            EditorSceneManager.SaveScene(scene,ScenePath);
            EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(ScenePath,true)};
            PlayerSettings.companyName="CinzasPrototype";PlayerSettings.productName="Cinzas - Jantar (prototipo)";
            PlayerSettings.defaultScreenWidth=1280;PlayerSettings.defaultScreenHeight=720;
            PlayerSettings.fullScreenMode=FullScreenMode.Windowed;PlayerSettings.runInBackground=true;
            PlayerSettings.SetScriptingBackend(UnityEditor.Build.NamedBuildTarget.Standalone,ScriptingImplementation.Mono2x);
            var settings=new SerializedObject(AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/ProjectSettings.asset")[0]);
            var input=settings.FindProperty("activeInputHandler");if(input!=null){input.intValue=0;settings.ApplyModifiedPropertiesWithoutUndo();}
            // Keep the body shader when building meshes and materials procedurally.
            var graphics=new SerializedObject(AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/GraphicsSettings.asset")[0]);
            var shaders=graphics.FindProperty("m_AlwaysIncludedShaders");
            foreach(string name in new[]{"Cinzas/Body","Cinzas/Character","Standard"})
            {
                bool found=false;var shader=Shader.Find(name);
                for(int i=0;i<shaders.arraySize;i++)if(shaders.GetArrayElementAtIndex(i).objectReferenceValue==shader)found=true;
                if(!found){int n=shaders.arraySize;shaders.InsertArrayElementAtIndex(n);shaders.GetArrayElementAtIndex(n).objectReferenceValue=shader;}
            }
            graphics.ApplyModifiedPropertiesWithoutUndo();AssetDatabase.SaveAssets();
        }
        [MenuItem("Cinzas/Guardar biblioteca de móveis")]
        public static void SaveFurnitureLibrary()
        {
            const string dir="Assets/Resources/FurniturePrefabs";
            Directory.CreateDirectory(dir);AssetDatabase.Refresh();
            foreach(var model in FurnitureLibrary.LoadCatalog().models)
            {
                var item=FurnitureLibrary.Create(model,false);
                var filter=item.GetComponent<MeshFilter>();
                string meshPath=dir+"/"+model.name+".asset";
                var saved=AssetDatabase.LoadAssetAtPath<Mesh>(meshPath);
                if(saved==null){saved=Object.Instantiate(filter.sharedMesh);AssetDatabase.CreateAsset(saved,meshPath);}
                else {EditorUtility.CopySerialized(filter.sharedMesh,saved);EditorUtility.SetDirty(saved);}
                filter.sharedMesh=saved;
                string materialPath=dir+"/VertexPaint.mat";
                var material=AssetDatabase.LoadAssetAtPath<Material>(materialPath);
                if(material==null){material=Object.Instantiate(item.GetComponent<MeshRenderer>().sharedMaterial);AssetDatabase.CreateAsset(material,materialPath);}
                item.GetComponent<MeshRenderer>().sharedMaterial=material;
                PrefabUtility.SaveAsPrefabAsset(item,dir+"/"+model.name+".prefab");Object.DestroyImmediate(item);
            }
            AssetDatabase.SaveAssets();
        }
        [MenuItem("Cinzas/Gerar executável Linux")]
        public static void BuildLinux()
        {
            SaveFurnitureLibrary();Prepare();Directory.CreateDirectory("Builds/Linux");
            var report=BuildPipeline.BuildPlayer(new BuildPlayerOptions{scenes=new[]{ScenePath},locationPathName="Builds/Linux/Cinzas.x86_64",target=BuildTarget.StandaloneLinux64,options=BuildOptions.Development});
            if(report.summary.result!=BuildResult.Succeeded)throw new System.Exception("Build falhou: "+report.summary.result);
            Debug.Log("CINZAS_BUILD_OK: "+report.summary.totalSize+" bytes");
        }
    }
}
