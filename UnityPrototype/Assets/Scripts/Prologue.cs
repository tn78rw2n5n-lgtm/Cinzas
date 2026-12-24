using System;
using System.IO;
using System.Collections;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.Video;

namespace Cinzas.Prototype
{
    [Unity.Scripting.LifecycleManagement.NoAutoStaticsCleanup]
    public sealed class Prologue : MonoBehaviour
    {
        [Serializable] public class Frame { public Vector3 pos,dir;public float lens,focus; }
        [Serializable] public class Line { public float inicio,fim; public string quem,texto; }
        [Serializable] public class Direction { public Frame[] cameras;public Line[] falas; }
        const float Cut=334f/12, End=99f;
        public GameObject stage;
        public AnimationClip meal;
        public TextAsset script;
        public AudioSource track;
        public VideoPlayer screen;
        public Camera lens;
        public DinnerFocus focus;
        public static bool dinnerOnly,returnToTable;
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.SubsystemRegistration)]
        static void ResetPlayMode(){dinnerOnly=false;returnToTable=false;}
        Direction plan;
        bool active,paused,atTable,leaving,verify;
        float now,started,waitStarted;
        int sample=-1;
        GUIStyle speaker,words;
        Texture2D ramp;
        static bool Flag(string key)=>Array.IndexOf(Environment.GetCommandLineArgs(),key)>=0;
        public void Preview(){
            plan=JsonUtility.FromJson<Direction>(script.text);
            ShowFrame(1.5f);
        }
        void Start(){
            Application.targetFrameRate=60;
            QualitySettings.vSyncCount=0;
            Time.timeScale=1;AudioListener.pause=false;
            if(Flag("--smoke-test")||Flag("--direto-casa")){GoHome();return;}
            plan=JsonUtility.FromJson<Direction>(script.text);
            verify=Flag("--testar-prologo");
            var animator=stage.GetComponent<Animator>();
            if(animator)animator.enabled=false;
            screen.source=VideoSource.Url;
            screen.url=Path.Combine(Application.streamingAssetsPath,"Plantao.webm");
            screen.audioOutputMode=VideoAudioOutputMode.None;
            screen.renderMode=VideoRenderMode.APIOnly;
            screen.playOnAwake=false;screen.isLooping=false;
            screen.prepareCompleted+=Prepared;
            screen.errorReceived+=Failed;
            screen.timeReference=VideoTimeReference.ExternalTime;
            screen.skipOnDrop=true;
            ramp=new Texture2D(1,64,TextureFormat.RGBA32,false);
            for(int i=0;i<64;i++)ramp.SetPixel(0,i,new Color(0,0,0,.79f*Mathf.Pow(1-i/63f,1.25f)));
            ramp.wrapMode=TextureWrapMode.Clamp;ramp.Apply();
            bool only=dinnerOnly||Flag("--jantar");
            dinnerOnly=false;
            Restart(only);
        }
        public static void Replay(bool mealOnly){
            dinnerOnly=mealOnly;returnToTable=true;
            SceneManager.LoadScene("Prologo");
        }
        void Restart(bool only){
            track.Stop();screen.Stop();paused=false;active=false;atTable=false;
            sample=-1;now=0;if(focus)focus.aperture=0;waitStarted=Time.realtimeSinceStartup;
            lens.cullingMask=0;stage.SetActive(false);
            if(only){Play(Cut);return;}
            screen.externalReferenceTime=0;screen.Prepare();
        }
        void Prepared(VideoPlayer player){
            if(active||leaving)return;
            player.Play();Play(0);
            Debug.Log("CINZAS_PLANTAO: "+player.width+"x"+player.height);
        }
        void Failed(VideoPlayer player,string reason){
            Debug.LogWarning("Plantão indisponível. A cena continua no jantar. "+reason);
            if(!atTable&&!leaving)Play(Cut);
        }
        void Play(float time){
            if(time>=Cut)ShowTable();
            now=time;started=Time.realtimeSinceStartup-now;
            track.time=time;track.Play();active=true;
        }
        void ShowTable(){
            atTable=true;stage.SetActive(true);lens.cullingMask=-1;
            screen.Stop();sample=-1;ShowFrame(0);
            Debug.Log("CINZAS_JANTAR_3D: "+meal.length+" s");
        }
        void ShowFrame(float t){
            int idx=Mathf.Clamp(Mathf.FloorToInt(t*12+.001f),0,plan.cameras.Length-1);
            if(idx==sample)return;
            sample=idx;
            meal.SampleAnimation(stage,idx/12f);
            Frame f=plan.cameras[idx];
            lens.transform.SetPositionAndRotation(f.pos,Quaternion.LookRotation(f.dir,Vector3.up));
            if(focus){focus.distance=f.focus;focus.aperture=.0098f*f.lens*f.lens/1296f;}
            lens.fieldOfView=Camera.HorizontalToVerticalFieldOfView(2*Mathf.Atan(18/f.lens)*Mathf.Rad2Deg,16f/9);
            float aspect=(float)Screen.width/Mathf.Max(Screen.height,1);
            float width=Mathf.Min(1,(16f/9)/aspect),height=Mathf.Min(1,aspect/(16f/9));
            lens.rect=new Rect((1-width)*.5f,(1-height)*.5f,width,height);
        }
        void Toggle(){
            paused=!paused;
            if(paused){track.Pause();if(!atTable)screen.Pause();}
            else {started=Time.realtimeSinceStartup-now;track.UnPause();if(!atTable)screen.Play();}
        }
        void Update(){
            if(leaving)return;
            if(Input.GetKeyDown(KeyCode.Tab)){GoHome();return;}
            if(Input.GetKeyDown(KeyCode.R)){Restart(false);return;}
            if(!active){
                if(Time.realtimeSinceStartup-waitStarted>12)Failed(screen,"Tempo de espera esgotado");
                return;
            }
            if(Input.GetKeyDown(KeyCode.Space)||Input.GetKeyDown(KeyCode.Escape))Toggle();
            if(paused)return;
            now=Time.realtimeSinceStartup-started;
            if(now>=End){GoHome();return;}
            if(!atTable&&now>=Cut)ShowTable();
            if(atTable)ShowFrame(now-Cut);
            else screen.externalReferenceTime=now;
            if(verify)Check();
        }
        void GoHome(){
            leaving=true;track.Stop();screen.Stop();
            if(!Flag("--smoke-test")&&!Flag("--direto-casa"))returnToTable=true;
            Debug.Log("CINZAS_FIM_PROLOGO "+now);
            SceneManager.LoadScene("Prototype");
        }
        void OnDestroy(){
            if(screen){screen.prepareCompleted-=Prepared;screen.errorReceived-=Failed;}
            if(ramp)Destroy(ramp);
        }
        static void RectColor(Rect rect,Color col){
            GUI.color=col;GUI.DrawTexture(rect,Texture2D.whiteTexture);GUI.color=Color.white;
        }
        static void Text(Rect rect,string s,GUIStyle style,Color c){
            style.normal.textColor=Color.black;
            for(int k=0;k<4;k++){
                var pos=rect;pos.x+=k%2==0?-1.6f:1.6f;pos.y+=k<2?-1.6f:1.6f;
                GUI.Label(pos,s,style);
            }
            style.normal.textColor=c;GUI.Label(rect,s,style);
        }
        void OnGUI(){
            if(leaving||Event.current.type!=EventType.Repaint)return;
            if(words==null){
                speaker=new GUIStyle(GUI.skin.label){alignment=TextAnchor.MiddleCenter,fontSize=21,fontStyle=FontStyle.Bold};
                words=new GUIStyle(speaker){fontSize=34,fontStyle=FontStyle.Normal};
            }
            float scale=Mathf.Min(Screen.width/1280f,Screen.height/720f);
            float w=Screen.width/scale,h=Screen.height/scale;
            var old=GUI.matrix;
            GUI.matrix=Matrix4x4.TRS(new Vector3((Screen.width-1280*scale)/2,(Screen.height-720*scale)/2,0),Quaternion.identity,Vector3.one*scale);
            var full=new Rect(0,0,1280,720);
            if(!atTable){
                RectColor(full,Color.black);
                if(active&&screen.texture)GUI.DrawTexture(full,screen.texture,ScaleMode.ScaleToFit,false);
            }else{
                GUI.DrawTexture(new Rect(0,519,1280,201),ramp);
                RectColor(new Rect(0,0,1280,20),Color.black);
                RectColor(new Rect(0,700,1280,20),Color.black);
                foreach(var line in plan.falas)if(now>=line.inicio&&now<line.fim){
                    bool two=line.texto.Contains("\n");float y=two?556:597;
                    Text(new Rect(35,y,1210,30),line.quem,speaker,new Color(1,.78f,.51f));
                    Text(new Rect(35,y+28,1210,two?87:45),line.texto,words,new Color(1,.96f,.88f));
                    break;
                }
                if(now>96.9f)RectColor(full,new Color(0,0,0,Mathf.SmoothStep(0,1,(now-96.9f)/1.9f)));
            }
            if(w>1280){RectColor(new Rect((1280-w)/2,0,(w-1280)/2,720),Color.black);RectColor(new Rect(1280,0,(w-1280)/2,720),Color.black);}
            if(h>720){RectColor(new Rect(0,(720-h)/2,1280,(h-720)/2),Color.black);RectColor(new Rect(0,720,1280,(h-720)/2),Color.black);}
            if(paused){
                RectColor(full,new Color(.04f,.038f,.03f,.73f));
                Text(new Rect(0,294,1280,67),"Uma noite qualquer",words,new Color(1,.89f,.7f));
                Text(new Rect(0,364,1280,43),"Espaço   Continuar            R   Rever            Tab   Pular",speaker,Color.white);
            }
            GUI.matrix=old;
        }
        readonly float[] testTimes={3,19,24,29,32,35,41,51,62,71,76,79,83,94};
        int next;
        bool saving;
        void Check(){
            if(saving||next>=testTimes.Length||now<testTimes[next])return;
            saving=true;StartCoroutine(Capture(testTimes[next++]));
        }
        IEnumerator Capture(float time){
            yield return new WaitForEndOfFrame();
            var tex=new Texture2D(Screen.width,Screen.height,TextureFormat.RGB24,false);
            tex.ReadPixels(new Rect(0,0,Screen.width,Screen.height),0,0);
            string dir=Path.Combine(Application.temporaryCachePath,"CinzasPlanos");
            Directory.CreateDirectory(dir);
            string path=Path.Combine(dir,"cena-"+time.ToString("00")+".jpg");
            File.WriteAllBytes(path,tex.EncodeToJPG(92));Destroy(tex);
            Debug.Log("CINZAS_FOTO "+path+" "+sample);
            if(time==32){
                int checkpoint=sample;
                Toggle();yield return new WaitForSecondsRealtime(.27f);
                if(!paused||sample!=checkpoint){Debug.LogError("Pausa não manteve a pose");Application.Quit(4);yield break;}
                Toggle();Debug.Log("CINZAS_PAUSA_OK");
            }
            if(atTable){
                float seek=next<testTimes.Length?testTimes[next]-.28f:98.66f;
                started=Time.realtimeSinceStartup-seek;track.time=seek;
            }
            saving=false;
        }
    }
}
