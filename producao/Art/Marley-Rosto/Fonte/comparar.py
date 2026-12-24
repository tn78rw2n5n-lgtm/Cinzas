"""Comparação offline de renders dos GLBs sob a mesma câmera e iluminação."""
from pathlib import Path
from base64 import b64encode
import sys

anterior,atual=[Path(v).resolve() for v in sys.argv[1:3]]
vistas=[('rosto_0','Frente'),('retrato_18','Retrato'),('rosto_-40','Três quartos'),('rosto_90','Perfil')]
def foto(pasta,nome):
    return 'data:image/png;base64,'+b64encode((pasta/'Previa'/(nome+'.png')).read_bytes()).decode()
html="""<!doctype html>
<html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Marley · Estudo do rosto</title>
<style>
*{box-sizing:border-box}body{background:#141619;color:#eeeae0;font-family:system-ui,sans-serif;margin:0}
main{margin:auto;width:min(95vw,1210px,145vh);padding:3vh 0}
header,nav,section,footer{display:flex;align-items:center;gap:10px}
header,footer{justify-content:space-between}h1{font-weight:630;letter-spacing:-.05em;margin:3px 0 14px;font-size:clamp(28px,4vw,44px)}
small,figcaption{font:600 11px monospace;letter-spacing:.16em;text-transform:uppercase}
small{color:#c2dcb6}nav{flex-wrap:wrap;gap:3px;margin-bottom:13px}
button{border:0;background:#282c30;color:#eeeae0;padding:10px 13px;font:500 14px system-ui;cursor:pointer;border-radius:5px}
button:hover{background:#373f43}button[aria-pressed=true]{background:#c2dcb6;color:#101820}
figure{position:relative;flex:1;margin:0;border-radius:6px;overflow:hidden}figcaption{position:absolute;bottom:12px;left:12px;padding:8px;background:#161a1eed;border-radius:4px}
section{justify-content:center}img{display:block;width:100%;height:auto}
section.unico figure{max-width:min(100%,72vh)}[hidden]{display:none!important}footer{margin-top:12px;color:#b4b4b4;font-size:13px}footer nav{margin:0}
@media(max-width:740px){header,footer{display:block}button{font-size:13px;padding:8px}footer nav{margin:10px 0}figcaption{font-size:9px;bottom:4px;left:4px}section{gap:4px}}
</style>
<main><header><div><small>Cinzas &nbsp; / &nbsp; Estudo do rosto</small><h1>Marley</h1></div>
<nav id="angles" aria-label="Ângulo da câmera">"""
for i,(n,label) in enumerate(vistas):
    html+=f'<button aria-pressed="{str(i==0).lower()}">{label}</button>'
html+='</nav></header>'
for i,(n,label) in enumerate(vistas):
    html+='<section'+(' hidden' if i else '')+'>'
    for pasta,titulo in [(anterior,'Antes'),(atual,'Agora')]:
        html+=f'<figure><img src="{foto(pasta,n)}" alt="Marley · {label} · {titulo}"><figcaption>{titulo}</figcaption></figure>'
    html+='</section>'
html+="""<footer><nav id="modes" aria-label="Vista"><button aria-pressed="true">Lado a lado</button>
<button aria-pressed="false">Antes</button><button aria-pressed="false">Agora</button></nav>
<span>18 anos &nbsp; · &nbsp; 1,90 m &nbsp; · &nbsp; 3.947 triângulos</span></footer></main>
<script>
const panels=[...document.querySelectorAll("section")];
function group(selector,action){
 const list=[...document.querySelectorAll(selector+" button")];
 list.forEach((b,i)=>b.onclick=()=>{
    list.forEach(node=>node.setAttribute("aria-pressed",String(node===b)));
    action(i);
 });
}
group("#angles",i=>panels.forEach((s,j)=>s.hidden=i!==j));
group("#modes",i=>panels.forEach(s=>{
 s.classList.toggle("unico",i>0);
 s.firstElementChild.hidden=i===2;
 s.lastElementChild.hidden=i===1;
}));
</script></html>"""
(atual/'Comparar.html').write_text(html,encoding='utf-8')
