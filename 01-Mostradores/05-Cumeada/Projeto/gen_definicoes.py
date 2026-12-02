# Gera properties.xml, settings.xml (app Connect IQ no telemóvel) e strings.xml da Cumeada.
# As listas têm de coincidir com source/CumeadaOptions.mc.
# Autor: Ivo Barbosa
import os
HERE=os.path.dirname(os.path.abspath(__file__)); R=os.path.join(HERE,"resources")
COLORS=["Branco","Laranja","Verde-água","Azul","Vermelho","Amarelo","Verde","Rosa","Cinzento"]
DATA=["Passos","Frequência cardíaca","Body Battery","Calorias","Stress","Altitude","Bateria","Andares","Minutos de intensidade","Distância","Notificações","Intensidade solar","Nenhum"]
FONTS=["Segmentos (LCD)","Garmin","Condensada","Itálico"]
ARCS=["Bateria","Objetivo de passos","Body Battery","Stress","Andares","Minutos de intensidade","Intensidade solar","Nenhum"]
PROPS=[("LetraHora","Letra da hora",FONTS,"F",0),("CorHoras","Cor das horas",COLORS,"C",0),("CorMinutos","Cor dos minutos",COLORS,"C",1),("CorDestaque","Cor de destaque",COLORS,"C",2),
       ("Dado1","Posição 1 (cima, esquerda)",DATA,"D",0),("Dado2","Posição 2 (cima, direita)",DATA,"D",1),
       ("Dado3","Posição 3 (baixo, esquerda)",DATA,"D",2),("Dado4","Posição 4 (baixo, direita)",DATA,"D",3),
       ("ArcoEsq","Arco esquerdo",ARCS,"A",0),("ArcoDir","Arco direito",ARCS,"A",1)]
for p in ("properties","settings","strings"): os.makedirs(f"{R}/{p}",exist_ok=True)
open(f"{R}/properties/properties.xml","w",encoding="utf-8").write("<properties>\n"+"".join(f'    <property id="{k}" type="number">{d}</property>\n' for k,_,_,_,d in PROPS)+"</properties>\n")
strings={"AppName":"Cumeada"}; sx=["<settings>"]
for k,title,opts,pre,_ in PROPS:
    strings["T_"+k]=title
    sx+= [f'    <setting propertyKey="@Properties.{k}" title="@Strings.T_{k}">','        <settingConfig type="list">']
    for i,o in enumerate(opts):
        strings[f"{pre}{i}"]=o; sx.append(f'            <listEntry value="{i}">@Strings.{pre}{i}</listEntry>')
    sx+=['        </settingConfig>','    </setting>']
sx.append("</settings>")
open(f"{R}/settings/settings.xml","w",encoding="utf-8").write("\n".join(sx)+"\n")
open(f"{R}/strings/strings.xml","w",encoding="utf-8").write("<strings>\n"+"".join(f'    <string id="{k}">{v}</string>\n' for k,v in strings.items())+"</strings>\n")
print("ok")
