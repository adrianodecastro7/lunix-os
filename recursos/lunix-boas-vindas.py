#!/usr/bin/python3
import sys, subprocess
from pathlib import Path
from PyQt5.QtCore import Qt
from PyQt5.QtGui import QPixmap
from PyQt5.QtWidgets import QApplication,QDialog,QVBoxLayout,QLabel,QPushButton,QHBoxLayout
app=QApplication(sys.argv)
w=QDialog();w.setWindowTitle("Bem-vindo ao Lunix OS");w.resize(620,460)
w.setStyleSheet("QDialog{background:#191d24;color:white} QLabel{color:white;font-size:16px} QPushButton{background:#333943;color:white;padding:12px;border-radius:8px;font-size:15px}")
v=QVBoxLayout(w);v.setContentsMargins(40,32,40,32)
logo=QLabel();logo.setAlignment(Qt.AlignCenter);logo.setPixmap(QPixmap("/usr/share/lunix/luna.png").scaled(120,100,Qt.KeepAspectRatio,Qt.SmoothTransformation));v.addWidget(logo)
title=QLabel("Bem-vindo ao Lunix OS 1.0 — Luna");title.setStyleSheet("font-size:25px;font-weight:bold");title.setAlignment(Qt.AlignCenter);v.addWidget(title)
desc=QLabel("Simplicidade por natureza.\nConheça seus aplicativos e personalize seu ambiente.");desc.setAlignment(Qt.AlignCenter);desc.setWordWrap(True);v.addWidget(desc)
v.addStretch()
for label,cmd in [("Explorar aplicativos",["/usr/local/bin/lunix-launchpad"]),("Conhecer o Lunix OS",["xdg-open","/usr/share/lunix/sobre.html"]),("Configurações do sistema",["systemsettings"])]:
    b=QPushButton(label);b.clicked.connect(lambda checked=False,c=cmd:subprocess.Popen(c));v.addWidget(b)
b=QPushButton("Começar a usar");b.clicked.connect(w.accept);v.addWidget(b)
if "--self-test" in sys.argv:
    w.show();app.processEvents();w.close();sys.exit(0)
w.exec_()
