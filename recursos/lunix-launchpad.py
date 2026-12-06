#!/usr/bin/python3
"""Lunix fullscreen launcher: installed desktop entries, no shell evaluation."""
import sys, os, json
from pathlib import Path
from PyQt5.QtCore import Qt, QSize
from PyQt5.QtGui import QIcon, QPixmap
from PyQt5.QtWidgets import (QApplication, QWidget, QVBoxLayout, QHBoxLayout,
    QLabel, QLineEdit, QListWidget, QListWidgetItem, QPushButton, QAbstractItemView)
from gi.repository import Gio

class Launcher(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Launchpad Lunix")
        self.setWindowFlags(Qt.Window | Qt.FramelessWindowHint)
        self.setStyleSheet("""QWidget {background:#191d24;color:#fff;font-size:16px}
        QLineEdit {background:#333943;border:1px solid #777;border-radius:12px;padding:10px}
        QListWidget {background:transparent;border:none;outline:none}
        QListWidget::item:selected {background:#555e6c;border-radius:12px}
        QPushButton {background:#333943;border-radius:10px;padding:10px 22px}""")
        self.state=Path(os.environ.get("XDG_CONFIG_HOME",str(Path.home()/".config")))/"lunix-launchpad.json"
        try:
            self.order=json.loads(self.state.read_text())
            if not isinstance(self.order,list): self.order=[]
        except (OSError,ValueError): self.order=[]
        self.apps={a.get_id():a for a in Gio.AppInfo.get_all() if a.get_id() and a.should_show()}
        self.ids=[i for i in self.order if i in self.apps]
        self.ids=list(dict.fromkeys(self.ids))
        self.ids+=sorted(set(self.apps)-set(self.ids),key=lambda i:self.apps[i].get_display_name().casefold())
        self.page=0
        self.perpage=24
        v=QVBoxLayout(self);v.setContentsMargins(48,30,48,30)
        title=QLabel("Aplicativos");title.setAlignment(Qt.AlignCenter);title.setStyleSheet("font-size:28px;font-weight:600")
        v.addWidget(title)
        self.search=QLineEdit();self.search.setPlaceholderText("Pesquisar aplicativos");self.search.setMaximumWidth(440)
        v.addWidget(self.search,0,Qt.AlignHCenter)
        self.grid=QListWidget();self.grid.setViewMode(QListWidget.IconMode);self.grid.setFlow(QListWidget.LeftToRight)
        self.grid.setWrapping(True);self.grid.setResizeMode(QListWidget.Adjust);self.grid.setMovement(QListWidget.Static)
        self.grid.setIconSize(QSize(64,64));self.grid.setGridSize(QSize(142,116));self.grid.setWordWrap(True)
        self.grid.setSelectionMode(QAbstractItemView.SingleSelection)
        v.addWidget(self.grid,1)
        h=QHBoxLayout();h.addStretch()
        prev=QPushButton("‹ Anterior");prev.clicked.connect(lambda:self.move(-1));h.addWidget(prev)
        self.counter=QLabel();h.addWidget(self.counter)
        nxt=QPushButton("Próxima ›");nxt.clicked.connect(lambda:self.move(1));h.addWidget(nxt)
        close=QPushButton("Fechar");close.clicked.connect(self.close);h.addWidget(close);h.addStretch();v.addLayout(h)
        self.search.textChanged.connect(self.changed)
        self.grid.itemActivated.connect(self.launch)
        self.grid.itemClicked.connect(self.launch)
        self.search.setFocus()
        self.render()
    def filtered(self):
        q=self.search.text().casefold().strip()
        return [i for i in self.ids if q in (self.apps[i].get_display_name()+" "+i).casefold()]
    def changed(self): self.page=0;self.render()
    def move(self,d):
        self.page=max(0,min(self.page+d,max(0,(len(self.filtered())-1)//self.perpage)));self.render()
    def render(self):
        ids=self.filtered();self.grid.clear()
        for i in ids[self.page*self.perpage:(self.page+1)*self.perpage]:
            a=self.apps[i];icon=a.get_icon();q=QIcon()
            if icon:
                if hasattr(icon,"get_names"):
                    for name in icon.get_names():
                        q=QIcon.fromTheme(name)
                        if not q.isNull():break
                elif hasattr(icon,"get_file"):q=QIcon(icon.get_file().get_path() or "")
            if q.isNull():q=QIcon.fromTheme("application-x-executable")
            item=QListWidgetItem(q,a.get_display_name());item.setData(Qt.UserRole,i);self.grid.addItem(item)
        self.counter.setText(f"{self.page+1} / {max(1,(len(ids)+self.perpage-1)//self.perpage)}")
    def launch(self,item):
        if self.property("launching"):return
        self.setProperty("launching",True)
        try:
            if self.apps[item.data(Qt.UserRole)].launch([],None):self.close()
        except Exception as e:
            self.counter.setText("Não foi possível abrir o aplicativo")
            print(e,file=sys.stderr)
        finally:self.setProperty("launching",False)
    def keyPressEvent(self,e):
        if e.key()==Qt.Key_Escape:self.close()
        else:super().keyPressEvent(e)

app=QApplication(sys.argv)
w=Launcher();w.showFullScreen()
sys.exit(app.exec_())
