using System;
using UnityEngine;
namespace Cinzas.Prototype
{
    public sealed class PrototypeGame : MonoBehaviour
    {
        [Serializable] public sealed class Step { public float duration; public string text, shot, action; }
        [Serializable] sealed class Dinner { public Step[] steps; }
        PrototypeWorld world; Camera cam; Step[] steps;
        int index=-1; float clock, display, interval, yaw, pitch=16, gravity, fps;
        bool dinner, paused, finished, ready, smoke; float smokeElapsed; int errors; Vector3 velocity, shotPos, shotTarget;
        int capturedStep = -1;
        bool captureDinner, ruined, testingRuins;
        Aftermath aftermath;
        NightVision grade;
        float ruinsClock;
        bool traversing;
        Vector3 homePosition;
        Quaternion homeRotation;
        float homeYaw,homePitch;
        Color homeAmbient,homeFog;
        float homeDensity;
        string subtitle=""; GUIStyle title, label, caption;
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
        static void Register(){
            UnityEngine.SceneManagement.SceneManager.sceneLoaded-=StartGame;
            UnityEngine.SceneManagement.SceneManager.sceneLoaded+=StartGame;
        }
        static void StartGame(UnityEngine.SceneManagement.Scene scene,UnityEngine.SceneManagement.LoadSceneMode mode){
            if(scene.name=="Prototype")new GameObject("Cinzas — protótipo").AddComponent<PrototypeGame>();
        }
        void Start()
        {
            Application.targetFrameRate=60;QualitySettings.vSyncCount=0;QualitySettings.shadows=ShadowQuality.All;
            world=gameObject.AddComponent<PrototypeWorld>();world.Build();cam=Camera.main;
            steps=JsonUtility.FromJson<Dinner>(Resources.Load<TextAsset>("Dinner").text).steps;
            grade=cam.gameObject.AddComponent<NightVision>();
            homeAmbient=RenderSettings.ambientLight;homeFog=RenderSettings.fogColor;homeDensity=RenderSettings.fogDensity;
            ready=true;
            if(Prologue.returnToTable){
                Prologue.returnToTable=false;finished=true;
                Teleport(new Vector3(0,0,1.65f));
            }
            Orbit(true);
            Debug.Log("CINZAS_READY: exploração e jantar disponíveis");
            smoke=Array.IndexOf(Environment.GetCommandLineArgs(),"--smoke-test")>=0;
            captureDinner=smoke && Array.IndexOf(Environment.GetCommandLineArgs(),"--capture-dinner")>=0;
            if(Array.IndexOf(Environment.GetCommandLineArgs(),"--testar-prologo")>=0){
                Debug.Log("CINZAS_CONTROLE: "+world.Controller.enabled);
                Application.Quit(world.Controller.enabled?0:1);
            }
            if(smoke){Application.logMessageReceived+=CountErrors;Time.timeScale=20;BeginDinner();}
        }
        void SwitchWorld()
        {
            if(!ruined)
            {
                homePosition=world.Player.position;homeRotation=world.Player.rotation;
                homeYaw=yaw;homePitch=pitch;
                if(!aftermath)
                {
                    aftermath=new GameObject("Depois da explosão").AddComponent<Aftermath>();
                    aftermath.gameObject.SetActive(false);
                    aftermath.Build();
                }
            }
            ruined=!ruined;
            world.Home.SetActive(!ruined);
            aftermath.gameObject.SetActive(ruined);
            if(ruined) aftermath.Begin();
            RenderSettings.ambientLight=ruined?new Color(.134f,.162f,.181f):homeAmbient;
            RenderSettings.fogColor=ruined?new Color(.19f,.25f,.25f):homeFog;
            RenderSettings.fogDensity=ruined ? .091f : homeDensity;
            cam.clearFlags=ruined?CameraClearFlags.SolidColor:CameraClearFlags.Skybox;
            cam.backgroundColor=RenderSettings.fogColor;
            grade.Ruined=ruined;world.Actors["MARLEY"].Tense=ruined;
            yaw=ruined?0:homeYaw;pitch=ruined?7:homePitch;
            world.Player.rotation=ruined?Quaternion.identity:homeRotation;
            Teleport(ruined?new Vector3(0,0,-4):homePosition);
            Physics.SyncTransforms();Orbit(true);
            if(ruined) aftermath.Aim(cam,world.Player);
        }
        void Update()
        {
            if(!ready)return;
            if(smoke){smokeElapsed+=Time.unscaledDeltaTime;if(smokeElapsed>45){Debug.LogError("SMOKE_TIMEOUT");Application.Quit(2);}}
            fps=Mathf.Lerp(fps,1/Mathf.Max(Time.unscaledDeltaTime,.0001f),.05f);
            if(Input.GetKeyDown(KeyCode.Escape)){paused=!paused;Time.timeScale=paused?0:1;AudioListener.pause=paused;Cursor.lockState=CursorLockMode.None;Cursor.visible=true;}
            if(paused)return;
            if(testingRuins)
            {
                ruinsClock+=Time.deltaTime;
                if(ruinsClock<.45f) return;
                if(!traversing)
                {
                    if(captureDinner) SaveCapture("ruins.png");
                    aftermath.ToggleLight();
                    if(captureDinner) SaveCapture("ruins-dark.png");
                    if(aftermath.Flashlight) errors++;
                    aftermath.ToggleLight();
                    traversing=true;
                }
                if(ruinsClock<5.5f && world.Player.position.z<8)
                {
                    world.Controller.Move(new Vector3(0,-1,3.3f)*Time.deltaTime);
                    world.Actors["MARLEY"].Speed=3.3f;
                    return;
                }
                Debug.Log("RUINS_ROUTE: "+world.Player.position);
                bool ok=world.Player.position.z>=8 && !world.Home.activeSelf && ruined;
                world.Actors["MARLEY"].Speed=0;
                SwitchWorld();
                ok=ok && world.Home.activeSelf && !ruined && world.Controller.enabled && errors==0;
                testingRuins=false;
                Debug.Log("SMOKE_RESULT: "+(ok?"PASS":"FAIL"));Application.Quit(ok?0:1);
                return;
            }
            if(!dinner&&!ruined&&Input.GetKeyDown(KeyCode.F8)){Prologue.Replay(false);return;}
            if(Input.GetKeyDown(KeyCode.G))grade.Grade=!grade.Grade;
            if(!dinner && Input.GetKeyDown(KeyCode.P))SwitchWorld();
            if(ruined && Input.GetKeyDown(KeyCode.F))aftermath.ToggleLight();
            if(dinner)
            {
                if(Input.GetKeyDown(KeyCode.Tab)){EndDinner();return;}
                clock+=Time.deltaTime;
                subtitle=clock<display?steps[index].text:"";
                if(captureDinner && capturedStep!=index && (index==0 || index==4 || index==5) && clock>display*.65f)
                {
                    SaveCapture("dinner-"+index+".png");
                    capturedStep=index;
                }
                if(clock>=display+interval) NextStep();
            }
            else
            {
                Move();
                if(Input.GetKeyDown(KeyCode.E)&&NearTable())BeginDinner();
                if(Input.GetKeyDown(KeyCode.R)){Teleport(new Vector3(0,0,-4));yaw=0;finished=false;Orbit(true);}
            }
            if(Input.GetKeyDown(KeyCode.F10)) SaveCapture();
        }
        void CountErrors(string condition,string trace,LogType type){if(type==LogType.Error||type==LogType.Exception||type==LogType.Assert)errors++;}
        void SaveCapture(string fileName="capture.png")
        {
            // RenderTexture capture avoids a dependency on ScreenCapture's optional module.
            var rt=new RenderTexture(1280,720,24){antiAliasing=4};var old=cam.targetTexture;var active=RenderTexture.active;
            cam.targetTexture=rt;cam.Render();RenderTexture.active=rt;
            var tex=new Texture2D(1280,720,TextureFormat.RGB24,false);tex.ReadPixels(new Rect(0,0,1280,720),0,0);tex.Apply();
            System.IO.File.WriteAllBytes(System.IO.Path.Combine(Application.persistentDataPath,fileName),tex.EncodeToPNG());
            cam.targetTexture=old;RenderTexture.active=active;Destroy(rt);Destroy(tex);
        }
        void Move()
        {
            float x=(Input.GetKey(KeyCode.D)||Input.GetKey(KeyCode.RightArrow)?1:0)-(Input.GetKey(KeyCode.A)||Input.GetKey(KeyCode.LeftArrow)?1:0);
            float z=(Input.GetKey(KeyCode.W)||Input.GetKey(KeyCode.UpArrow)?1:0)-(Input.GetKey(KeyCode.S)||Input.GetKey(KeyCode.DownArrow)?1:0);
            Vector3 direction=Quaternion.Euler(0,yaw,0)*Vector3.ClampMagnitude(new Vector3(x,0,z),1);
            float speed=Input.GetKey(KeyCode.LeftShift)?4.2f:2.1f;
            velocity=Vector3.MoveTowards(velocity,direction*speed,12*Time.deltaTime);
            if(velocity.sqrMagnitude>.01f)world.Player.rotation=Quaternion.Slerp(world.Player.rotation,Quaternion.LookRotation(velocity),1-Mathf.Exp(-12*Time.deltaTime));
            if(world.Controller.isGrounded&&gravity<0)gravity=-2;else gravity-=18*Time.deltaTime;
            world.Controller.Move((velocity+Vector3.up*gravity)*Time.deltaTime);
            world.Actors["MARLEY"].Speed=new Vector2(world.Controller.velocity.x,world.Controller.velocity.z).magnitude;
        }
        void LateUpdate()
        {
            if(!ready||paused)return;
            if(dinner)
            {
                cam.transform.position=Vector3.Lerp(cam.transform.position,shotPos,1-Mathf.Exp(-5*Time.deltaTime));
                cam.transform.rotation=Quaternion.Slerp(cam.transform.rotation,Quaternion.LookRotation(shotTarget-cam.transform.position),1-Mathf.Exp(-7*Time.deltaTime));
                cam.fieldOfView=Mathf.Lerp(cam.fieldOfView,46,Time.deltaTime*5);
            }
            else
            {
                Orbit(false);
                if(ruined)aftermath.Aim(cam,world.Player);
            }
        }
        void Orbit(bool snap)
        {
            if(Input.GetMouseButton(1))
            {
                yaw+=Input.GetAxisRaw("Mouse X")*2.5f;pitch=Mathf.Clamp(pitch-Input.GetAxisRaw("Mouse Y")*2,0,60);
            }
            var target=world.Player.position+Vector3.up*(ruined?1.55f:1.4f);
            if(ruined)target+=Quaternion.Euler(0,yaw,0)*Vector3.right*.41f;
            var rotation=Quaternion.Euler(pitch,yaw,0);
            Vector3 backwards=rotation*Vector3.back;float distance=ruined?2.53f:3.5f;
            if(Physics.SphereCast(target,.16f,backwards,out RaycastHit hit,distance,~(1<<2),QueryTriggerInteraction.Ignore))distance=Mathf.Max(.25f,hit.distance-.12f);
            var desired=target+backwards*distance;
            // Move inward immediately on collision; smooth only when the path is clear.
            cam.transform.position=snap||distance<(ruined?2.5f:3.4f)?desired:Vector3.Lerp(cam.transform.position,desired,1-Mathf.Exp(-12*Time.deltaTime));
            cam.transform.rotation=Quaternion.LookRotation(target-cam.transform.position);
            cam.fieldOfView=Mathf.Lerp(cam.fieldOfView,ruined?62:55,Time.deltaTime*5);
        }
        bool NearTable()=>!ruined && Vector3.Distance(world.Player.position,new Vector3(0,0,2))<1.5f;
        void Teleport(Vector3 p){world.Controller.enabled=false;world.Player.position=p;world.Controller.enabled=true;velocity=Vector3.zero;gravity=0;}
        public void BeginDinner()
        {
            if(dinner||ruined||!ready)return;
            if(!smoke&&!Input.GetKey(KeyCode.LeftShift)){Prologue.Replay(true);return;}
            Teleport(new Vector3(0,0,2.65f));world.Controller.enabled=false;world.Player.rotation=Quaternion.identity;
            world.Actors["MARLEY"].Seated=true;world.Actors["MARLEY"].Speed=0;
            dinner=true;finished=false;index=-1;NextStep();
            cam.transform.position=shotPos;cam.transform.LookAt(shotTarget);
        }
        void NextStep()
        {
            if(++index>=steps.Length){EndDinner();return;}
            Step step=steps[index]; clock=0;
            int colon=step.text.IndexOf(':');string words=colon>=0?step.text.Substring(colon+1):step.text;
            display=step.duration>0?step.duration:Mathf.Clamp(step.text.StartsWith("[")?1.3f+words.Length/34f:.7f+words.Length/20f,step.text.StartsWith("[")?1.5f:1.1f,step.text.StartsWith("[")?2.8f:3.8f);
            interval=step.text.StartsWith("[")?.65f:.55f;
            string speaker=colon>0?step.text.Substring(0,colon):"";
            foreach(var pair in world.Actors)
            {
                pair.Value.Talking=pair.Key==speaker;
                string actor=pair.Key.ToLowerInvariant();pair.Value.Gesture="";
                pair.Value.LookYaw=0;
                if(world.Actors.TryGetValue(speaker,out var target) && pair.Key!=speaker)
                {
                    var from=pair.Value.transform.parent;
                    var dir=from.InverseTransformDirection(target.transform.parent.position-from.position);
                    pair.Value.LookYaw=Mathf.Clamp(Mathf.Atan2(dir.x,dir.z)*Mathf.Rad2Deg,-32,32);
                }
                if(step.action.Contains("risada:todos")||step.action.Contains("risada:"+actor))pair.Value.Gesture="risada";
                foreach(string action in new[]{"comer","beber","servir_mesa"})
                    if(step.action.Contains("anim:"+actor+":"+action))pair.Value.Gesture=action;
            }
            Vector3 center=new Vector3(0,1.1f,4.2f);shotTarget=center;
            if(world.Actors.ContainsKey(speaker)&&!step.shot.Contains("GERAL")&&!step.shot.Contains("DOIS"))
            {
                Transform actor=world.Actors[speaker].transform.parent;
                shotTarget=actor.position+Vector3.up*(speaker=="MARQUISE"?1.13f:1.23f);
                shotPos=shotTarget+actor.forward*1.56f+actor.right*.43f+Vector3.up*.25f;
            }
            else shotPos=new Vector3(3.38f,2.12f,.87f);
            subtitle=step.text;
            Debug.Log("DINNER_STEP "+index+" / "+steps.Length+": "+speaker);
        }
        void EndDinner()
        {
            dinner=false;finished=true;subtitle="";
            foreach(var body in world.Actors.Values){body.Talking=false;body.Gesture="";body.LookYaw=0;}
            world.Actors["MARLEY"].Seated=false;world.Actors["MARLEY"].ResetPose();Teleport(new Vector3(0,0,1.65f));Orbit(true);
            Debug.Log("DINNER_COMPLETE: controle devolvido");
            if(smoke){
                if(!world.Controller.enabled || world.Actors["MARLEY"].Seated || index<steps.Length) errors++;
                Time.timeScale=1;testingRuins=true;SwitchWorld();
            }
        }
        void OnGUI()
        {
            if(!ready)return;
            if(title==null)
            {
                title=new GUIStyle(GUI.skin.label){fontSize=25,fontStyle=FontStyle.Bold};title.normal.textColor=new Color(.96f,.8f,.52f);
                label=new GUIStyle(GUI.skin.label){fontSize=16,wordWrap=true};
                caption=new GUIStyle(label){fontSize=22,alignment=TextAnchor.MiddleCenter,padding=new RectOffset(24,24,10,10)};
            }
            float scale=Mathf.Min(Screen.width/1280f,Screen.height/720f);GUI.matrix=Matrix4x4.Scale(Vector3.one*scale);
            float w=Screen.width/scale,h=Screen.height/scale;
            if(ruined && !paused)
            {
                GUI.Box(new Rect(18,h-66,610,46),"");
                GUI.Label(new Rect(31,h-58,591,36),"F  Lanterna     ·     G  Filtro     ·     P  Voltar para casa     ·     Esc  Pausa",label);
                return;
            }
            GUI.Box(new Rect(18,18,500,100),"");GUI.Label(new Rect(32,25,470,35),"CINZAS / UMA NOITE QUALQUER",title);
            GUI.Label(new Rect(32,63,470,48),dinner?"Jantar em família · "+(index+1)+"/"+steps.Length+" · Tab para pular":finished?"Jantar concluído · volte à mesa para repetir":"Explore a casa e aproxime-se da cadeira vazia.",label);
            GUI.Label(new Rect(w-170,22,150,30),Mathf.RoundToInt(fps)+" FPS · protótipo",label);
            if(dinner)
            {
                GUI.Box(new Rect(0,h-140,w,140),"");GUI.Label(new Rect(70,h-130,w-140,100),subtitle,caption);
                if(GUI.Button(new Rect(w-155,65,135,38),"Pular jantar [Tab]"))EndDinner();
            }
            else
            {
                GUI.Box(new Rect(18,h-85,w-36,65),"");
                GUI.Label(new Rect(32,h-76,w-64,56),"WASD / setas: andar   ·   Shift: correr   ·   Botão direito + mouse: câmera\nE: jantar   ·   F8: rever prólogo   ·   P: pós-desastre   ·   G: filtro   ·   R: início   ·   Esc: pausa",label);
                if(NearTable()&&GUI.Button(new Rect(w/2-150,h-155,300,50),"E — Sentar para jantar"))BeginDinner();
            }
            if(paused)
            {
                GUI.Box(new Rect(w/2-180,h/2-90,360,180),"PAUSA");
                if(GUI.Button(new Rect(w/2-150,h/2-45,300,45),"Continuar")){paused=false;Time.timeScale=1;AudioListener.pause=false;}
                if(GUI.Button(new Rect(w/2-150,h/2+15,300,45),"Sair"))Application.Quit();
            }
        }
    }
}
