using UnityEngine;
namespace Cinzas.Prototype
{
    [RequireComponent(typeof(Camera))]
    public sealed class NightVision : MonoBehaviour
    {
        public bool Ruined;
        public bool Grade = true;
        Material material;
        void Awake() { material = new Material(Shader.Find("Hidden/Cinzas/Night")); }
        void OnRenderImage(RenderTexture source, RenderTexture target)
        {
            if(!Grade) { Graphics.Blit(source,target); return; }
            material.SetFloat("_Ruin",Ruined ? 1f : 0f);
            Graphics.Blit(source,target,material);
        }
        void OnDestroy(){if(material) Destroy(material);}
    }
}
