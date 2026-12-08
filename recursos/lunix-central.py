#!/usr/bin/python3
import sys, subprocess
from pathlib import Path
from PyQt5.QtCore import QProcess, QUrl, Qt
from PyQt5.QtGui import QIcon, QDesktopServices
from PyQt5.QtWidgets import (QApplication,QWidget,QVBoxLayout,QHBoxLayout,QLabel,
 QPushButton,QPlainTextEdit,QMessageBox,QLineEdit,QTabBar,QScrollArea,QFrame)
from gi.repository import Gio
# name, description, package, desktop entry hint, supported install mode, official URL
APPS=[
("Brave","Navegador principal","brave-browser","brave-browser","brave",""),
("Google Chrome","Navegador complementar","google-chrome-stable","google-chrome","chrome",""),
("Chrome Remote Desktop","Acesso remoto","chrome-remote-desktop","","remote","https://remotedesktop.google.com/"),
("Free Download Manager","Gerenciador de downloads","freedownloadmanager","freedownloadmanager","fdm",""),
("Apache OpenOffice","Suíte de escritório","openoffice","lunix-openoffice","office",""),
("ArtCraft Launcher","Suíte de criação","artcraft-launcher","artcraft","",""),
("Okular","Leitor de PDF","okular","org.kde.okular","",""),
("Gwenview","Visualizador de imagens","gwenview","org.kde.gwenview","",""),
("ExifCleaner","Limpeza de metadados","exifcleaner","exifcleaner","",""),
("VLC","Reprodutor multimídia","vlc","vlc","",""),
("Elisa","Música","elisa","org.kde.elisa","",""),
("Dolphin","Arquivos","dolphin","org.kde.dolphin","",""),
("Filee","Gerenciamento de arquivos","","filee","","https://filee.sh/"),
("LocalSend","Compartilhamento local","localsend","localsend","",""),
("Ark","Arquivos compactados","ark","org.kde.ark","",""),
("Kate","Editor de textos","kate","org.kde.kate","",""),
("KCalc","Calculadora","kcalc","org.kde.kcalc","",""),
("Spectacle","Captura de tela","kde-spectacle","org.kde.spectacle","",""),
("Timeshift","Restauração do sistema","timeshift","timeshift","",""),
("Discover","Loja de aplicativos","plasma-discover","org.kde.discover","",""),
("Konsole","Terminal","konsole","org.kde.konsole","",""),
("KDE System Monitor","Monitor do sistema","plasma-systemmonitor","org.kde.plasma-systemmonitor","","")]
def is_live():
    try:return any(x=="boot=casper" or x.startswith("BOOT_IMAGE=/casper/") for x in Path("/proc/cmdline").read_text().split())
    except OSError:return True
class Central(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Central de Aplicativos Lunix")
        self.setWindowIcon(QIcon.fromTheme("system-software-install"))
        QApplication.instance().setDesktopFileName("lunix-apps")
        self.resize(850,650);self.live=is_live()
        self.setStyleSheet("QWidget{background:#191d24;color:#eee;font-size:14px} QLineEdit{background:#303640;padding:9px;border:1px solid #545b65;border-radius:6px} QPushButton{background:#bd895a;color:#191d24;padding:8px 16px;border-radius:6px} QPushButton:disabled{background:#303640;color:#999} QPlainTextEdit{background:#11151b}")
        v=QVBoxLayout(self);v.setContentsMargins(24,20,24,20)
        title=QLabel("Central de Aplicativos");title.setStyleSheet("font-size:26px;font-weight:bold");title.setAlignment(Qt.AlignCenter);v.addWidget(title)
        self.status=QLabel("Sessão Live — instalações disponíveis após instalar o Lunix." if self.live else "Gerencie os aplicativos do seu Lunix OS.");self.status.setWordWrap(True);v.addWidget(self.status)
        h=QHBoxLayout();self.search=QLineEdit();self.search.setPlaceholderText("Pesquisar aplicativos");h.addWidget(self.search,1)
        v.addLayout(h)
        self.filter=QTabBar();self.filter.setExpanding(False)
        for name in ("Todos","Instalados","Disponíveis"):self.filter.addTab(name)
        self.filter.setStyleSheet("QTabBar::tab{padding:10px 20px;background:#303640;color:#ddd} QTabBar::tab:selected{color:#bd895a;border-bottom:2px solid #bd895a}")
        v.addWidget(self.filter)
        self.scroll=QScrollArea();self.scroll.setWidgetResizable(True);v.addWidget(self.scroll,1)
        self.log=QPlainTextEdit();self.log.setReadOnly(True);self.log.setMaximumHeight(130);self.log.hide();v.addWidget(self.log)
        self.proc=QProcess(self);self.proc.setProcessChannelMode(QProcess.MergedChannels)
        self.proc.readyReadStandardOutput.connect(lambda:self.log.appendPlainText(bytes(self.proc.readAllStandardOutput()).decode(errors="replace").rstrip()))
        self.proc.finished.connect(self.finished);self.proc.errorOccurred.connect(self.failure)
        self.search.textChanged.connect(self.render);self.filter.currentChanged.connect(self.render)
        self.refresh()
    def refresh(self):
        p=subprocess.run(["dpkg-query","-W","-f=${Package}\\t${db:Status-Status}\\n"],capture_output=True,text=True)
        self.packages={s.split("\t")[0] for s in p.stdout.splitlines() if s.endswith("\tinstalled")}
        self.entries={a.get_id():a for a in Gio.AppInfo.get_all() if a.get_id()}
        self.render()
    def entry(self,hint):
        if not hint:return None
        return self.entries.get(hint+".desktop") or next((a for k,a in self.entries.items() if hint.casefold() in k.casefold()),None)
    def render(self,*args):
        panel=QWidget();v=QVBoxLayout(panel);v.setSpacing(8)
        q=self.search.text().casefold()
        for name,desc,pkg,hint,mode,url in APPS:
            a=self.entry(hint);present=pkg in self.packages or a is not None
            if mode=="office":present=Path("/opt/openoffice4/program/soffice").is_file() and a is not None
            if q not in (name+" "+desc).casefold():continue
            if self.filter.currentIndex()==1 and not present:continue
            if self.filter.currentIndex()==2 and present:continue
            row=QHBoxLayout()
            fallback={"chrome":"internet-web-browser","remote":"preferences-desktop-remote-desktop","fdm":"folder-download","office":"x-office-document"}.get(mode,"folder" if name=="Filee" else "application-x-executable")
            icon=QIcon.fromTheme(fallback)
            if a:
                gi=a.get_icon()
                if gi and hasattr(gi,"get_names"):
                    for n in gi.get_names():
                        candidate=QIcon.fromTheme(n)
                        if not candidate.isNull():icon=candidate;break
                elif gi and hasattr(gi,"get_file"):icon=QIcon(gi.get_file().get_path() or "")
            image=QLabel();image.setFixedSize(40,40);image.setAlignment(Qt.AlignCenter);image.setPixmap(icon.pixmap(40,40));row.addWidget(image)
            labels=QVBoxLayout();labels.setSpacing(2)
            label=QLabel(name);label.setWordWrap(True);labels.addWidget(label)
            subtitle=QLabel(desc);subtitle.setStyleSheet("font-size:12px;color:#b7bec8");subtitle.setWordWrap(True);labels.addWidget(subtitle);row.addLayout(labels,1)
            state=QLabel("Instalado" if present else "Disponível");state.setStyleSheet("color:#91c9a0" if present else "color:#bd895a");row.addWidget(state)
            b=QPushButton("Abrir" if present and a else "Configurar" if present and url else "Instalar" if mode and not present else "Página oficial" if url else "Incluído na ISO" if not present else "Instalado")
            if present and a:b.clicked.connect(lambda _,app=a:self.launch(app))
            elif url and (present or not mode):b.clicked.connect(lambda _,u=url:QDesktopServices.openUrl(QUrl(u)))
            elif mode and not present:
                b.clicked.connect(lambda _,m=mode,n=name:self.start(m,n));b.setEnabled(not self.live and self.proc.state()==QProcess.NotRunning)
            else:b.setEnabled(False)
            b.setFixedWidth(115);row.addWidget(b)
            item=QFrame();item.setStyleSheet("QFrame#appRow{border-bottom:1px solid #343c48}");item.setObjectName("appRow");item.setLayout(row);v.addWidget(item)
        v.addStretch();self.scroll.setWidget(panel)
    def launch(self,a):
        try:a.launch([],None)
        except Exception as e:QMessageBox.warning(self,"Não foi possível abrir",str(e))
    def start(self,mode,name):
        if self.live or self.proc.state()!=QProcess.NotRunning:return
        if QMessageBox.question(self,"Confirmar instalação","Instalar ou recuperar "+name+"?")!=QMessageBox.Yes:return
        self.log.clear();self.log.show();self.status.setText("Instalação em andamento…")
        self.proc.start("/usr/bin/pkexec",["/usr/local/libexec/lunix-instalar",mode]);self.render()
    def finished(self,code,state):
        self.status.setText("Instalação concluída." if code==0 and state==QProcess.NormalExit else "Instalação interrompida ou com erro. Consulte o registro.");self.refresh()
    def failure(self,error):
        self.status.setText("Não foi possível iniciar a instalação.");self.refresh()
    def closeEvent(self,e):
        if self.proc.state()!=QProcess.NotRunning:
            QMessageBox.information(self,"Instalação em andamento","Aguarde a conclusão antes de fechar.");e.ignore()
        else:e.accept()
app=QApplication(sys.argv)
QIcon.setThemeName("breeze-dark")
w=Central();w.show()
if "--self-test" in sys.argv:
    def rows():
        app.processEvents()
        return w.scroll.widget().layout().count()-1
    assert len(APPS)==22
    assert rows()==22, "Inventário completo"
    w.search.setText("Brave")
    assert rows()==1, "Pesquisa Brave"
    w.search.setText("ZZZ_sem_resultado_123")
    assert rows()==0, "Pesquisa sem resultados"
    w.search.clear()
    w.filter.setCurrentIndex(1)
    installed=rows()
    w.filter.setCurrentIndex(2)
    available=rows()
    assert installed>0 and available>0 and installed+available==22, "Filtros complementares"
    w.filter.setCurrentIndex(0)
    assert rows()==22, "Retorno ao inventário completo"
    print("Central: inventário, filtros e pesquisa OK")
    w.close();sys.exit(0)
sys.exit(app.exec_())
