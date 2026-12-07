#!/usr/bin/python3
"""Lunix fullscreen launcher: installed desktop entries, no shell evaluation."""
import sys, os, json
from pathlib import Path
from PyQt5.QtCore import Qt, QSize
from PyQt5.QtGui import QIcon, QPixmap, QPainter, QColor
from PyQt5.QtWidgets import QStyle
from PyQt5.QtWidgets import (QApplication, QWidget, QVBoxLayout, QHBoxLayout,
    QLabel, QLineEdit, QListWidget, QListWidgetItem, QPushButton, QAbstractItemView, QInputDialog, QMenu)
from gi.repository import Gio

class Launcher(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Launchpad Lunix")
        QIcon.setThemeName("breeze-dark")
        self.wallpaper=QPixmap("/usr/share/lunix/wallpaper.jpg")
        self.bg=QPixmap()
        self.setWindowFlags(Qt.Window | Qt.FramelessWindowHint)
        self.setStyleSheet("""QWidget {color:#fff;font-size:15px}
        QLabel {background:transparent}
        QMenu {background:#252b34}
        QListWidget::item {padding:4px}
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
        self.apps={a.get_id():a for a in Gio.AppInfo.get_all() if a.get_id() and a.should_show() and a.get_id() not in ("lunix-launchpad.desktop","lunix-catalogo.desktop","lunix-browser.desktop") and "firefox" not in a.get_id().casefold()}
        installers=[i for i,a in self.apps.items() if "lunix os 1.0" in a.get_display_name().casefold() and ("instalar" in a.get_display_name().casefold() or "install" in a.get_display_name().casefold())]
        if len(installers)>1:
            keep=next((i for i in installers if self.apps[i].get_display_name().startswith("Instalar")),installers[0])
            for i in installers:
                if i!=keep:self.apps.pop(i,None)
        self.ids=[i for i in self.order if i in self.apps]
        self.ids=list(dict.fromkeys(self.ids))
        self.ids+=sorted(set(self.apps)-set(self.ids),key=lambda i:self.apps[i].get_display_name().casefold())
        self.folders={k:[i for i in v if i in self.apps] for k,v in self.folders.items() if isinstance(k,str) and isinstance(v,list)}
        if not self.state.exists():
            preferred=("brave","remotedesktop","chrome","fdm","openoffice","artcraft","okular","kate","gwenview","exifcleaner","vlc","elisa","dolphin","filee","localsend","ark","kcalc","spectacle","timeshift","discover","konsole","plasma-systemmonitor","lunix-apps","lunix-about")
            self.ids.sort(key=lambda i:next((n for n,p in enumerate(preferred) if p in i.casefold()),len(preferred)))
            extras=[i for i in self.ids if not any(p in i.casefold() for p in preferred)]
            if extras:self.folders["Sistema"]=extras
        self.page=0
        self.perpage=24
        v=QVBoxLayout(self);v.setContentsMargins(48,30,48,30)
        v.addStretch(1)
        self.search=QLineEdit();self.search.setPlaceholderText("Pesquisar aplicativos");self.search.setFixedWidth(400)
        v.addWidget(self.search,0,Qt.AlignHCenter)
        self.grid=QListWidget();self.grid.setViewMode(QListWidget.IconMode);self.grid.setFlow(QListWidget.LeftToRight)
        self.grid.setWrapping(True);self.grid.setResizeMode(QListWidget.Adjust);self.grid.setMovement(QListWidget.Static)
        self.grid.setIconSize(QSize(64,64));self.grid.setGridSize(QSize(132,116))
        self.grid.setHorizontalScrollBarPolicy(Qt.ScrollBarAlwaysOff)
        self.grid.setVerticalScrollBarPolicy(Qt.ScrollBarAlwaysOff)
        self.grid.setFixedWidth(1060);self.grid.setWordWrap(True)
        self.grid.setSelectionMode(QAbstractItemView.SingleSelection)
        self.grid.setFixedHeight(360)
        v.addWidget(self.grid,0,Qt.AlignHCenter)
        v.addStretch(1)
        h=QHBoxLayout();h.addStretch()
        self.dots=QHBoxLayout();h.addLayout(self.dots)
        self.counter=QLabel();h.addWidget(self.counter);self.counter.hide()
        h.addStretch();v.addLayout(h)
        self.search.textChanged.connect(self.changed)
        
        self.grid.itemClicked.connect(self.launch)
        self.grid.setContextMenuPolicy(Qt.CustomContextMenu)
        self.grid.customContextMenuRequested.connect(self.context)
        self.back=QPushButton("Voltar aos aplicativos");self.back.clicked.connect(self.go_back);h.insertWidget(1,self.back)
        self.search.setFocus()
        self.render()
    def resizeEvent(self,e):
        cols=max(2,min(8,(self.width()-100)//132))
        rows=max(1,min(3,(self.height()-200)//116))
        self.grid.setFixedWidth(cols*132+4)
        self.grid.setFixedHeight(rows*116+4)
        self.search.setFixedWidth(min(400,max(160,self.width()-100)))
        self.perpage=cols*rows
        if not self.wallpaper.isNull():
            small=self.wallpaper.scaled(max(1,self.width()//16),max(1,self.height()//16),Qt.KeepAspectRatioByExpanding,Qt.SmoothTransformation)
            self.bg=small.scaled(self.size(),Qt.KeepAspectRatioByExpanding,Qt.SmoothTransformation)
        self.page=min(self.page,max(0,(len(self.filtered())-1)//self.perpage))
        self.render()
        super().resizeEvent(e)
    def paintEvent(self,e):
        p=QPainter(self)
        p.fillRect(self.rect(),QColor("#191d24"))
        if not self.bg.isNull():
            p.drawPixmap((self.width()-self.bg.width())//2,(self.height()-self.bg.height())//2,self.bg)
            p.fillRect(self.rect(),QColor(10,14,20,180))
    def display_name(self,i):
        names={"org.kde.dolphin.desktop":"Arquivos","org.kde.gwenview.desktop":"Visualizador de imagens","org.kde.elisa.desktop":"Música","org.kde.ark.desktop":"Arquivos compactados","org.kde.kate.desktop":"Editor de textos","org.kde.kcalc.desktop":"Calculadora","org.kde.konsole.desktop":"Terminal","org.kde.okular.desktop":"Leitor de PDF","org.kde.spectacle.desktop":"Captura de tela","org.kde.discover.desktop":"Loja de aplicativos","org.kde.plasma-systemmonitor.desktop":"Monitor do sistema","brave-browser.desktop":"Brave","vlc.desktop":"VLC","timeshift-gtk.desktop":"Restauração do sistema"}
        return names.get(i,self.apps[i].get_display_name())
    def filtered(self):
        q=self.search.text().casefold().strip()
        if q:return [i for i in self.ids if q in (self.display_name(i)+" "+self.apps[i].get_display_name()+" "+i).casefold()]
        if self.folder is not None:return self.folders.get(self.folder,[])
        grouped={i for v in self.folders.values() for i in v}
        return [i for i in self.ids if i not in grouped]+["folder:"+k for k in sorted(self.folders,key=str.casefold)]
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
            if q.isNull():q=self.style().standardIcon(QStyle.SP_FileIcon)
            item=QListWidgetItem(q,self.display_name(i));item.setData(Qt.UserRole,i);self.grid.addItem(item)
        self.back.setVisible(self.folder is not None)
        pages=max(1,(len(ids)+self.perpage-1)//self.perpage)
        while self.dots.count():
            w=self.dots.takeAt(0).widget()
            if w:w.hide();w.deleteLater()
        for n in range(pages if pages>1 else 0):
            dot=QPushButton("●" if n==self.page else "○")
            dot.setAccessibleName(f"Página {n+1}")
            dot.setFixedSize(26,26)
            dot.setStyleSheet("background:transparent;padding:0;font-size:20px;color:white")
            dot.clicked.connect(lambda checked=False,n=n:self.select_page(n))
            self.dots.addWidget(dot)
    def select_page(self,n):
        self.page=n;self.render()
    def wheelEvent(self,e):
        self.move(-1 if e.angleDelta().y()>0 else 1)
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
            self.counter.setText("Não foi possível abrir o aplicativo");self.counter.show()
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
if "--self-test" in sys.argv:
    app.processEvents()
    assert w.apps, "Nenhum aplicativo encontrado"
    assert w.grid.count(), "Grade vazia"
    w.search.setText("konsole")
    app.processEvents()
    assert w.grid.count(), "Pesquisa não encontrou Konsole"
    assert w.dots.count()==0, "Pagina única não deve mostrar indicadores"
    print("Launchpad: inicialização, grade e pesquisa OK")
    w.close()
    sys.exit(0)
sys.exit(app.exec_())
