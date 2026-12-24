"""Baixa apenas os modelos/tecidos CC0 selecionados, na resolução de trabalho."""
import json,sys,hashlib,subprocess,os,time
from pathlib import Path
from urllib.parse import urlsplit
from concurrent.futures import ThreadPoolExecutor
def baixar(url,alvo,checksum=None):
    assert urlsplit(url).hostname in {'api.polyhaven.com','dl.polyhaven.org','dl.polyhaven.com'}
    arq=alvo.resolve()
    if arq.is_file() and (not checksum or hashlib.md5(arq.read_bytes()).hexdigest()==checksum):return
    arq.parent.mkdir(exist_ok=True,parents=True)
    temp=arq.with_suffix(arq.suffix+'.part')
    subprocess.run(['curl','--fail','--location','--proto','=https','--max-time','42','--connect-timeout','10','--retry','1','--silent','--show-error','--user-agent','CinzasEstudoCasa/1.0 (personal Blender project)',url,'-o',str(temp)],check=True)
    if checksum and hashlib.md5(temp.read_bytes()).hexdigest()!=checksum:raise ValueError(url)
    temp.replace(arq)
def obter(valor):
    tipo,nome=valor.split('/')
    assert nome.isidentifier()
    pasta=Path(sys.argv[1])/nome
    meta=pasta/'origem.json'
    try:
        baixar('https://api.polyhaven.com/files/'+nome,meta)
        dados=json.loads(meta.read_text())
        if tipo=='modelo':
            item=dados['gltf']['1k']['gltf']
            alvo=pasta/(nome+'.gltf')
            for caminho,f in item['include'].items():
                assert (pasta/caminho).resolve().is_relative_to(pasta.resolve())
                if f['size']>32000000:raise ValueError('Arquivo acima do tamanho previsto')
                baixar(f['url'],pasta/caminho,f['md5'])
        else:
            item=dados['Diffuse']['1k']['jpg']
            alvo=pasta/(nome+'.jpg')
        baixar(item['url'],alvo,item['md5'])
        print('OK',nome,flush=True)
    except Exception as e:
        print('ERRO',valor,e,flush=True)
with ThreadPoolExecutor(3) as pool:list(pool.map(obter,sys.argv[2:]))

