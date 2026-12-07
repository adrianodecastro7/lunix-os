#!/usr/bin/env python3
"""Change only visible GRUB labels and live kernel parameters."""
import pathlib, re, sys, unicodedata
src,dst=map(pathlib.Path,sys.argv[1:])
t=src.read_text()
n=0
lines=[]
for line in t.splitlines(keepends=True):
    if re.match(r'^\s*menuentry\s',line):
        for a,b in [('OEM install (for manufacturers)','Instalacao OEM (para fabricantes)'),('Try or Install','Experimentar ou instalar'),('Try or install','Experimentar ou instalar'),('Install','Instalar'),('Test memory','Testar memória'),('Boot from next volume','Inicializar pelo próximo dispositivo'),('UEFI Firmware Settings','Configurações do firmware UEFI'),('(safe graphics)','(modo gráfico seguro)'),('(OEM install)','(instalação OEM)')]:
            line=line.replace(a,b)
        line=re.sub(r'Kubuntu(?: 24\.04(?:\.\d+)?(?: LTS)?)?', 'Lunix OS 1.0 - Luna',line,flags=re.I)
        # The firmware console may not have glyphs for accented characters.
        line=unicodedata.normalize('NFKD',line).encode('ascii','ignore').decode('ascii')
    if re.match(r'^\s*linux(?:efi)?\s+.*?/casper/vmlinuz(?:\s|$)',line):
        for key in ('username','hostname','userfullname','locale','bootkbd','console-setup/layoutcode'):
            line=re.sub(r'\s+'+re.escape(key)+r'=\S+','',line)
        params='username=lunix hostname=lunix userfullname=Lunix locale=pt_BR.UTF-8 bootkbd=br console-setup/layoutcode=br'
        if ' ---' in line:
            line=line.replace(' ---',' '+params+' ---',1)
        else:
            line=line.rstrip('\n')+' '+params+'\n'
        n+=1
    lines.append(line)
if not n:
    raise SystemExit('Nenhuma entrada Casper encontrada; revisar GRUB')
dst.write_text(''.join(lines))
print('Entradas Casper personalizadas:',n)
