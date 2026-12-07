#!/usr/bin/python3
import sys, subprocess
from pathlib import Path
from PyQt5.QtCore import Qt,QProcess
from PyQt5.QtWidgets import QApplication,QWidget,QVBoxLayout,QHBoxLayout,QLabel,QPushButton,QPlainTextEdit,QMessageBox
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
def start(args):
    if proc.state()!=QProcess.NotRunning:return
    if QMessageBox.question(w,"Confirmar instalação","Instalar os aplicativos selecionados? É necessária conexão com a internet.")!=QMessageBox.Yes:return
    for b in buttons:b.setEnabled(False)
    log.clear();status.setText("Instalação em andamento…")
    proc.start("/usr/bin/pkexec",args)
def finished(code,state):
    status.setText("Instalação concluída." if code==0 and state==QProcess.NormalExit else "Instalação interrompida ou com erro. Consulte o registro.")
    for b in buttons:b.setEnabled(not live)
def failure(error):
    status.setText("Não foi possível iniciar a instalação.")
    for b in buttons:b.setEnabled(not live)
proc.readyReadStandardOutput.connect(lambda:log.appendPlainText(bytes(proc.readAllStandardOutput()).decode(errors="replace").rstrip()))
proc.finished.connect(finished);proc.errorOccurred.connect(failure)
for label,mode in [("Instalar aplicativos essenciais do Ubuntu","essenciais"),("Instalar Brave","brave"),("Instalar Google Chrome","chrome")]:
    b=QPushButton(label);b.setEnabled(not live);b.clicked.connect(lambda checked=False,m=mode:start(["/usr/local/libexec/lunix-instalar",m]));buttons.append(b);v.addWidget(b)
b=QPushButton("Abrir catálogo de aplicativos complementares");b.clicked.connect(lambda:subprocess.Popen(["xdg-open","/usr/share/lunix/catalogo.html"]));v.addWidget(b)
v.addWidget(log,1)
if "--self-test" in sys.argv:
    w.show();app.processEvents();assert len(buttons)==3;w.close();sys.exit(0)
w.show();sys.exit(app.exec_())
