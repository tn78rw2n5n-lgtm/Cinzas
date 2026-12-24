using UnityEngine;
namespace Cinzas.Prototype
{
    [RequireComponent(typeof(Camera))]
    public sealed class DinnerFocus : MonoBehaviour
    {
        public Shader filter;
        [System.NonSerialized] public float distance=2;
        [System.NonSerialized] public float aperture;
        Material mat;
        void Awake(){
            var cam=GetComponent<Camera>();
            cam.depthTextureMode|=DepthTextureMode.Depth;
        }
        void OnRenderImage(RenderTexture src, RenderTexture dst){
            if(!filter||!filter.isSupported||aperture<=0){Graphics.Blit(src,dst);return;}
            if(!mat)mat=new Material(filter);
            mat.SetFloat("_Focus",distance);
            mat.SetFloat("_Aperture",aperture);
            Graphics.Blit(src,dst,mat);
        }
        void OnDestroy(){if(mat)Destroy(mat);}
    }
}
