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
            EditorBuildSettings.scenes=File.Exists(PrologueBuild.ScenePath)
                ?new[]{new EditorBuildSettingsScene(PrologueBuild.ScenePath,true),new EditorBuildSettingsScene(ScenePath,true)}
                :new[]{new EditorBuildSettingsScene(ScenePath,true)};
            PlayerSettings.companyName="CinzasPrototype";PlayerSettings.productName="Cinzas - Jantar (prototipo)";
            PlayerSettings.defaultScreenWidth=1280;PlayerSettings.defaultScreenHeight=720;
            PlayerSettings.fullScreenMode=FullScreenMode.Windowed;PlayerSettings.runInBackground=true;
            PlayerSettings.SetScriptingBackend(UnityEditor.Build.NamedBuildTarget.Standalone,ScriptingImplementation.Mono2x);
            var settings=new SerializedObject(AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/ProjectSettings.asset")[0]);
            var input=settings.FindProperty("activeInputHandler");if(input!=null){input.intValue=0;settings.ApplyModifiedPropertiesWithoutUndo();}
            // Keep the body shader when building meshes and materials procedurally.
            var graphics=new SerializedObject(AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/GraphicsSettings.asset")[0]);
            var shaders=graphics.FindProperty("m_AlwaysIncludedShaders");
            foreach(string name in new[]{"Cinzas/Body","Cinzas/Character","Cinzas/Surface","Hidden/Cinzas/Night","Standard"})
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
                if(model.name=="MolduraFarolandia") {
                    var poster=GameObject.CreatePrimitive(PrimitiveType.Quad);
                    Object.DestroyImmediate(poster.GetComponent<Collider>());
                    poster.name="Farolândia • Aracaju";poster.transform.SetParent(item.transform,false);
                    poster.transform.localPosition=new Vector3(0,0,-.043f);poster.transform.localScale=new Vector3(.912f,1.368f,1);
                    var art=PrototypeWorld.Material(Color.white);
                    art.mainTexture=Resources.Load<Texture2D>("Furniture/Farolandia");
                    poster.GetComponent<Renderer>().sharedMaterial=CharacterLibrary.Keep(art,dir+"/Farolandia.mat");
                    Object.DestroyImmediate(art);
                }
                PrefabUtility.SaveAsPrefabAsset(item,dir+"/"+model.name+".prefab");Object.DestroyImmediate(item);
            }
            AssetDatabase.SaveAssets();
        }
        [MenuItem("Cinzas/Exportar biblioteca reutilizável")]
        public static void PackageLibrary()
        {
            var path=Path.GetFullPath(Path.Combine(Application.dataPath,"../../Entrega/Cinzas-Biblioteca.unitypackage"));
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            AssetDatabase.ExportPackage(new[]{
                "Assets/Resources/CharacterPrefabs","Assets/Resources/Characters",
                "Assets/Resources/FurniturePrefabs","Assets/Resources/Furniture",
                "Assets/Animations","Assets/Scripts/MarleyBody.cs","Assets/Scripts/FurnitureLibrary.cs",
                "Assets/Shaders"},path,ExportPackageOptions.Recurse);
            Debug.Log("BIBLIOTECA_OK "+path);
        }
        [MenuItem("Cinzas/Gerar executável Linux")]
        public static void BuildLinux()
        {
            CharacterLibrary.Export();SaveFurnitureLibrary();PackageLibrary();Prepare();Directory.CreateDirectory("Builds/Linux");
            PrologueBuild.Build();
        }
    }
}
