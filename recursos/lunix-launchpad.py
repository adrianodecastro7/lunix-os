#!/usr/bin/python3
"""Lunix fullscreen launcher: installed desktop entries, no shell evaluation."""
import sys, os, json
from pathlib import Path
from PyQt5.QtCore import Qt, QSize
from PyQt5.QtGui import QIcon, QPixmap
from PyQt5.QtWidgets import (QApplication, QWidget, QVBoxLayout, QHBoxLayout,
    QLabel, QLineEdit, QListWidget, QListWidgetItem, QPushButton, QAbstractItemView, QInputDialog, QMenu)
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
            data=json.loads(self.state.read_text())
            if isinstance(data,list): data={"order":data}
            self.order=data.get("order",[])
            self.folders=data.get("folders",{})
            if not isinstance(self.order,list): self.order=[]
            if not isinstance(self.folders,dict): self.folders={}
        except (OSError,ValueError,AttributeError): self.order=[];self.folders={}
        self.folder=None
        self.apps={a.get_id():a for a in Gio.AppInfo.get_all() if a.get_id() and a.should_show()}
        self.ids=[i for i in self.order if i in self.apps]
        self.ids=list(dict.fromkeys(self.ids))
        self.ids+=sorted(set(self.apps)-set(self.ids),key=lambda i:self.apps[i].get_display_name().casefold())
        self.folders={k:[i for i in v if i in self.apps] for k,v in self.folders.items() if isinstance(k,str) and isinstance(v,list)}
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
        
        self.grid.itemClicked.connect(self.launch)
        self.grid.setContextMenuPolicy(Qt.CustomContextMenu)
        self.grid.customContextMenuRequested.connect(self.context)
        self.back=QPushButton("Voltar aos aplicativos");self.back.clicked.connect(self.go_back);h.insertWidget(1,self.back)
        self.search.setFocus()
        self.render()
    def filtered(self):
        q=self.search.text().casefold().strip()
        if q:return [i for i in self.ids if q in (self.apps[i].get_display_name()+" "+i).casefold()]
        if self.folder is not None:return self.folders.get(self.folder,[])
        grouped={i for v in self.folders.values() for i in v}
        return ["folder:"+k for k in sorted(self.folders,key=str.casefold)]+[i for i in self.ids if i not in grouped]
    def changed(self): self.page=0;self.render()
    def move(self,d):
        self.page=max(0,min(self.page+d,max(0,(len(self.filtered())-1)//self.perpage)));self.render()
    def render(self):
        ids=self.filtered();self.grid.clear()
        for i in ids[self.page*self.perpage:(self.page+1)*self.perpage]:
            if i.startswith("folder:"):
                item=QListWidgetItem(QIcon.fromTheme("folder"),i[7:]);item.setData(Qt.UserRole,i);self.grid.addItem(item);continue
            a=self.apps[i];icon=a.get_icon();q=QIcon()
            if icon:
                if hasattr(icon,"get_names"):
                    for name in icon.get_names():
                        q=QIcon.fromTheme(name)
                        if not q.isNull():break
                elif hasattr(icon,"get_file"):q=QIcon(icon.get_file().get_path() or "")
            if q.isNull():q=QIcon.fromTheme("application-x-executable")
            item=QListWidgetItem(q,a.get_display_name());item.setData(Qt.UserRole,i);self.grid.addItem(item)
        self.back.setVisible(self.folder is not None)
        self.counter.setText(f"{self.page+1} / {max(1,(len(ids)+self.perpage-1)//self.perpage)}")
    def keyboard_launch(self,item):
        if self.grid.hasFocus():self.launch(item)
    def save(self):
        self.state.parent.mkdir(parents=True,exist_ok=True)
        tmp=self.state.with_suffix(".tmp")
        tmp.write_text(json.dumps({"order":self.ids,"folders":self.folders},ensure_ascii=False))
        tmp.replace(self.state)
    def go_back(self):
        self.folder=None;self.page=0;self.render()
    def context(self,pos):
        item=self.grid.itemAt(pos)
        if not item:return
        i=item.data(Qt.UserRole)
        menu=QMenu(self)
        if i.startswith("folder:"):
            delete=menu.addAction("Desfazer pasta")
            if menu.exec_(self.grid.viewport().mapToGlobal(pos))==delete:
                self.folders.pop(i[7:],None);self.save();self.page=0;self.render()
            return
        new=menu.addAction("Criar pasta")
        remove=menu.addAction("Retirar da pasta")
        earlier=menu.addAction("Mover para o início")
        choices={menu.addAction("Mover para "+k):k for k in sorted(self.folders)}
        action=menu.exec_(self.grid.viewport().mapToGlobal(pos))
        if action is None:return
        if action==earlier:
            self.ids.remove(i);self.ids.insert(0,i)
            for v in self.folders.values():
                if i in v:v.remove(i);v.insert(0,i)
        else:
            if action==new:
                name,ok=QInputDialog.getText(self,"Nova pasta","Nome da pasta:")
                name=name.strip()
                if not ok or not name:return
            elif action in choices:name=choices[action]
            elif action==remove:name=None
            else:return
            for v in self.folders.values():
                if i in v:v.remove(i)
            if name is not None:self.folders.setdefault(name,[]).append(i)
        self.save();self.page=0;self.render()
    def launch(self,item):
        i=item.data(Qt.UserRole)
        if i.startswith("folder:"):
            self.folder=i[7:];self.page=0;self.render();return
        if self.property("launching"):return
        self.setProperty("launching",True)
        try:
            if self.apps[item.data(Qt.UserRole)].launch([],None):self.close()
        except Exception as e:
            self.counter.setText("Não foi possível abrir o aplicativo")
            print(e,file=sys.stderr)
        finally:self.setProperty("launching",False)
    def keyPressEvent(self,e):
        if e.key()==Qt.Key_Escape:
            if self.folder is not None:self.go_back()
            else:self.close()
        elif e.key() in (Qt.Key_Return,Qt.Key_Enter) and self.grid.currentItem():self.launch(self.grid.currentItem())
        else:super().keyPressEvent(e)

app=QApplication(sys.argv)
w=Launcher();w.showFullScreen()
sys.exit(app.exec_())
