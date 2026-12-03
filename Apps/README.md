# Apps

Connect IQ apps for Garmin watches (device apps, widgets, data fields) – none yet.

Suggested layout, the same as the watch faces in [../Watches](../Watches):
```
Apps\
  01-Apps\<NN-Name>\
      Build release.bat
      Project\             source code (Monkey C)
      Release\<device>\    <Name>.prg
      Design\
      Store\
```
The build, store and upload scripts are in Watches\02-Tools (made for watch faces); copy or generalise them when
the first app is added. Never commit a developer key: .gitignore excludes **/developer_key in every folder.

---

# Apps (PT)

Apps Connect IQ para relógios Garmin (apps, widgets, campos de dados) – ainda nenhuma.
Organização sugerida: igual à dos mostradores em [../Watches](../Watches). Os scripts de compilação, loja e envio
estão em Watches\02-Tools (feitos para mostradores); copiar ou generalizar quando entrar a primeira app.
Nunca enviar a chave de programador: o .gitignore exclui **/developer_key em todas as pastas.