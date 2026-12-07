#!/usr/bin/python3
import sys, subprocess, html
from pathlib import Path
from PyQt5.QtCore import Qt,QProcess,QUrl
from PyQt5.QtWidgets import QApplication,QWidget,QVBoxLayout,QHBoxLayout,QLabel,QPushButton,QPlainTextEdit,QMessageBox,QTextBrowser,QDialog,QLineEdit
from PyQt5.QtGui import QIcon
app=QApplication(sys.argv)
w=QWidget();w.setWindowTitle("Central de aplicativos Lunix");w.resize(760,530)
w.setStyleSheet("QWidget{background:#191d24;color:#eee;font-size:15px} QPushButton{background:#343c48;padding:12px;border-radius:8px} QPushButton:disabled{color:#888} QPlainTextEdit{background:#11151b;border:1px solid #555}")
v=QVBoxLayout(w);v.setContentsMargins(28,24,28,24)
title=QLabel("Central de aplicativos Lunix");title.setStyleSheet("font-size:25px;font-weight:bold");v.addWidget(title)
def is_live():
    try:
        return any(x=="boot=casper" or x.startswith("BOOT_IMAGE=/casper/") for x in Path("/proc/cmdline").read_text().split())
    except OSError:
        return True  # fail closed in an offline image or inaccessible procfs
live=is_live()
status=QLabel("Sessão de demonstração: instale o sistema para adicionar pacotes." if live else "Selecione uma opção. A instalação poderá solicitar sua senha.");status.setWordWrap(True);v.addWidget(status)
log=QPlainTextEdit();log.setReadOnly(True)
proc=QProcess(w);proc.setProcessChannelMode(QProcess.MergedChannels)
buttons=[]
packages={"essenciais":"vlc elisa okular gwenview dolphin ark kate kcalc kde-spectacle timeshift plasma-discover konsole plasma-systemmonitor".split(),"brave":["brave-browser"],"chrome":["google-chrome-stable"],"fdm":["freedownloadmanager"],"remote":["chrome-remote-desktop"]}
def installed(mode):
    p=subprocess.run(["dpkg-query","-W","-f=${db:Status-Status}\\n",*packages[mode]],capture_output=True,text=True)
    return p.returncode==0 and p.stdout.splitlines()==["installed"]*len(packages[mode])
def refresh_buttons():
    for b in buttons:
        present=installed(b.property("mode"))
        b.setText(b.property("label")+(" — Instalado" if present else ""))
        b.setEnabled(not live and not present)
def start(args):
    if proc.state()!=QProcess.NotRunning:return
    if QMessageBox.question(w,"Confirmar instalação","Instalar os aplicativos selecionados? É necessária conexão com a internet.")!=QMessageBox.Yes:return
    for b in buttons:b.setEnabled(False)
    log.clear();status.setText("Instalação em andamento…")
    proc.start("/usr/bin/pkexec",args)
def finished(code,state):
    status.setText("Instalação concluída." if code==0 and state==QProcess.NormalExit else "Instalação interrompida ou com erro. Consulte o registro.")
    refresh_buttons()
def failure(error):
    status.setText("Não foi possível iniciar a instalação.")
    refresh_buttons()
proc.readyReadStandardOutput.connect(lambda:log.appendPlainText(bytes(proc.readAllStandardOutput()).decode(errors="replace").rstrip()))
proc.finished.connect(finished);proc.errorOccurred.connect(failure)
for label,mode in [("Instalar aplicativos essenciais do Ubuntu","essenciais"),("Instalar Brave","brave"),("Instalar Google Chrome","chrome"),("Instalar Free Download Manager","fdm"),("Instalar Chrome Remote Desktop","remote")]:
    b=QPushButton(label);b.setEnabled(not live);b.clicked.connect(lambda checked=False,m=mode:start(["/usr/local/libexec/lunix-instalar",m]));b.setProperty("mode",mode);b.setProperty("label",label);buttons.append(b);v.addWidget(b)
refresh_buttons()
def catalog():
    d=QDialog(w);d.setWindowTitle("Catálogo Lunix");d.resize(850,620)
    layout=QVBoxLayout(d)
    q=QLineEdit();q.setPlaceholderText("Pesquisar aplicativos");layout.addWidget(q)
    view=QTextBrowser();view.setOpenExternalLinks(True);layout.addWidget(view)
    import re
    raw=Path("/usr/share/lunix/catalogo.html").read_text()
    articles=re.findall(r"<article>.*?</article>",raw,re.S)
    def refresh():
        matches=[a for a in articles if q.text().casefold() in re.sub("<[^>]+>"," ",a).casefold()]
        view.setHtml("<style>body{color:#eee}a{color:#ffc078}h2{font-size:18px}</style><h1>Aplicativos complementares</h1><p>Consulte os requisitos e a procedência antes de instalar.</p>"+"<hr>".join(matches))
    q.textChanged.connect(refresh);refresh();d.exec_()
b=QPushButton("Filee — página oficial de instalação");b.clicked.connect(lambda:subprocess.Popen(["xdg-open","https://filee.sh/"]));v.addWidget(b)
b=QPushButton("Catálogo de aplicativos complementares");b.clicked.connect(catalog);v.addWidget(b)
if "--catalogo" in sys.argv:
    catalog();sys.exit(0)
v.addWidget(log,1)
if "--self-test" in sys.argv:
    w.show();app.processEvents();assert len(buttons)==5;w.close();sys.exit(0)
w.show();sys.exit(app.exec_())
