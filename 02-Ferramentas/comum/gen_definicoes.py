# Gera properties.xml, settings.xml (app Connect IQ do telemóvel) e strings.xml a partir de definicoes.txt
# definicoes.txt: linhas "Chave|Título|tipo(cor/dado/arco/letra)|valor por omissão"; primeira linha: nome da app
# Tem de coincidir com source/FaceConfig.mc (gerado também por este script).
# Autor: Ivo Barbosa
import os
HERE=os.path.dirname(os.path.abspath(__file__)); R=os.path.join(HERE,"resources")
LISTS={"cor":(["Branco","Laranja","Verde-água","Azul","Vermelho","Amarelo","Verde","Rosa","Cinzento"],"C",0),
       "dado":(["Passos","Frequência cardíaca","Body Battery","Calorias","Stress","Altitude","Bateria","Andares","Minutos de intensidade","Distância","Notificações","Intensidade solar","Nenhum"],"D",1),
       "arco":(["Bateria","Objetivo de passos","Body Battery","Stress","Andares","Minutos de intensidade","Intensidade solar","Nenhum"],"A",2),
       "letra":(["Segmentos (LCD)","Garmin","Condensada","Itálico"],"F",3)}
lines=[l.strip() for l in open(os.path.join(HERE,"definicoes.txt"),encoding="utf-8") if l.strip() and not l.startswith("#")]
app=lines[0]; props=[l.split("|") for l in lines[1:]]
for p in ("properties","settings","strings"): os.makedirs(f"{R}/{p}",exist_ok=True)
open(f"{R}/properties/properties.xml","w",encoding="utf-8").write("<properties>\n"+"".join(f'    <property id="{k}" type="number">{d}</property>\n' for k,_,_,d in props)+"</properties>\n")
strings={"AppName":app}; sx=["<settings>"]
for k,title,kind,_ in props:
    opts,pre,_=LISTS[kind]; strings["T_"+k]=title
    sx+=[f'    <setting propertyKey="@Properties.{k}" title="@Strings.T_{k}">','        <settingConfig type="list">']
    for i,o in enumerate(opts):
        strings[f"{pre}{i}"]=o; sx.append(f'            <listEntry value="{i}">@Strings.{pre}{i}</listEntry>')
    sx+=['        </settingConfig>','    </setting>']
sx.append("</settings>")
open(f"{R}/settings/settings.xml","w",encoding="utf-8").write("\n".join(sx)+"\n")
open(f"{R}/strings/strings.xml","w",encoding="utf-8").write("<strings>\n"+"".join(f'    <string id="{k}">{v}</string>\n' for k,v in strings.items())+"</strings>\n")
q=lambda xs:"["+", ".join(xs)+"]"
mc=["// Gerado por gen_definicoes.py a partir de definicoes.txt – não editar à mão","import Toybox.Lang;","","module FaceConfig {",
    f'    const TITLE = "{app}";',
    f"    const KEYS = {q(chr(34)+k+chr(34) for k,_,_,_ in props)};",
    f"    const TITLES = {q(chr(34)+t.split(' (')[0]+chr(34) for _,t,_,_ in props)};",
    f"    const KINDS = {q(str(LISTS[k][2]) for _,_,k,_ in props)};",
    f"    const DEFAULTS = {q(d for _,_,_,d in props)};"]
for i,(k,_,_,_) in enumerate(props): mc.append(f"    const {k.upper()} = {i};")
mc.append("}")
open(os.path.join(HERE,"source","FaceConfig.mc"),"w",encoding="utf-8").write("\n".join(mc)+"\n")
print("definições:",len(props))
