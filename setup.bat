@echo off
setlocal enabledelayedexpansion

echo ========================================
echo Python Network Monitor - Setup Script
echo ========================================
echo.

REM Check if Python is installed
python --version >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: Python is not installed!
    echo Please install Python from: https://www.python.org/downloads/
    echo Make sure to check "Add Python to PATH" during installation.
    echo.
    pause
    exit /b 1
)

echo [OK] Python found
python --version
echo.

REM Create project directory
set PROJECT_DIR=python_network_monitor
if not exist "%PROJECT_DIR%" mkdir "%PROJECT_DIR%"
cd "%PROJECT_DIR%"

echo Step 1: Creating virtual environment...
echo =======================================
echo.

if not exist "venv" (
    python -m venv venv
    if %errorLevel% neq 0 (
        echo ERROR: Failed to create virtual environment
        pause
        exit /b 1
    )
    echo [OK] Virtual environment created
) else (
    echo [SKIP] Virtual environment already exists
)

echo.
echo Step 2: Activating virtual environment...
echo =========================================
echo.

call venv\Scripts\activate.bat
if %errorLevel% neq 0 (
    echo ERROR: Failed to activate virtual environment
    pause
    exit /b 1
)

echo [OK] Virtual environment activated
echo.

echo Step 3: Installing required packages...
echo =======================================
echo.

echo Installing psutil...
pip install psutil
if %errorLevel% neq 0 (
    echo ERROR: Failed to install psutil
    pause
    exit /b 1
)

echo Installing PyQt5...
pip install PyQt5
if %errorLevel% neq 0 (
    echo ERROR: Failed to install PyQt5
    pause
    exit /b 1
)

echo Installing pyqtgraph...
pip install pyqtgraph
if %errorLevel% neq 0 (
    echo ERROR: Failed to install pyqtgraph
    pause
    exit /b 1
)

echo [OK] All packages installed successfully
echo.

echo Step 4: Creating network monitor script...
echo ==========================================
echo.

(
echo import sys
echo import psutil
echo from collections import deque
echo from PyQt5.QtWidgets import ^(QApplication, QMainWindow, QWidget, QVBoxLayout, 
echo                              QHBoxLayout, QLabel, QScrollArea, QFrame^)
echo from PyQt5.QtCore import QTimer, Qt
echo from PyQt5.QtGui import QFont
echo import pyqtgraph as pg
echo.
echo class InterfaceWidget^(QFrame^):
echo     def __init__^(self, interface_name, parent=None^):
echo         super^(^).__init__^(parent^)
echo         self.interface_name = interface_name
echo         self.download_history = deque^(maxlen=120^)
echo         self.upload_history = deque^(maxlen=120^)
echo         self.prev_bytes_sent = 0
echo         self.prev_bytes_recv = 0
echo         self.setFrameStyle^(QFrame.Box ^| QFrame.Raised^)
echo         self.setLineWidth^(2^)
echo         self.setup_ui^(^)
echo.        
echo     def setup_ui^(self^):
echo         layout = QVBoxLayout^(^)
echo         layout.setSpacing^(10^)
echo         name_label = QLabel^(self.interface_name^)
echo         font = QFont^(^)
echo         font.setPointSize^(12^)
echo         font.setBold^(True^)
echo         name_label.setFont^(font^)
echo         layout.addWidget^(name_label^)
echo         download_layout = QHBoxLayout^(^)
echo         self.download_speed_label = QLabel^("Download: 0.00 B/s"^)
echo         self.download_total_label = QLabel^("Total RX: 0.00 B"^)
echo         download_layout.addWidget^(self.download_speed_label^)
echo         download_layout.addStretch^(^)
echo         download_layout.addWidget^(self.download_total_label^)
echo         layout.addLayout^(download_layout^)
echo         self.download_plot = pg.PlotWidget^(^)
echo         self.download_plot.setBackground^('w'^)
echo         self.download_plot.setMaximumHeight^(80^)
echo         self.download_plot.setLabel^('left', 'MB/s'^)
echo         self.download_plot.showGrid^(x=True, y=True, alpha=0.3^)
echo         self.download_curve = self.download_plot.plot^(pen=pg.mkPen^(color='b', width=2^)^)
echo         layout.addWidget^(self.download_plot^)
echo         upload_layout = QHBoxLayout^(^)
echo         self.upload_speed_label = QLabel^("Upload: 0.00 B/s"^)
echo         self.upload_total_label = QLabel^("Total TX: 0.00 B"^)
echo         upload_layout.addWidget^(self.upload_speed_label^)
echo         upload_layout.addStretch^(^)
echo         upload_layout.addWidget^(self.upload_total_label^)
echo         layout.addLayout^(upload_layout^)
echo         self.upload_plot = pg.PlotWidget^(^)
echo         self.upload_plot.setBackground^('w'^)
echo         self.upload_plot.setMaximumHeight^(80^)
echo         self.upload_plot.setLabel^('left', 'MB/s'^)
echo         self.upload_plot.showGrid^(x=True, y=True, alpha=0.3^)
echo         self.upload_curve = self.upload_plot.plot^(pen=pg.mkPen^(color='r', width=2^)^)
echo         layout.addWidget^(self.upload_plot^)
echo         self.setLayout^(layout^)
echo.    
echo     def format_bytes^(self, bytes_value^):
echo         units = ['B/s', 'KB/s', 'MB/s', 'GB/s']
echo         unit_index = 0
echo         value = float^(bytes_value^)
echo         while value ^>= 1024.0 and unit_index ^< len^(units^) - 1:
echo             value /= 1024.0
echo             unit_index += 1
echo         return f"{value:.2f} {units[unit_index]}"
echo.    
echo     def format_total_bytes^(self, bytes_value^):
echo         units = ['B', 'KB', 'MB', 'GB', 'TB']
echo         unit_index = 0
echo         value = float^(bytes_value^)
echo         while value ^>= 1024.0 and unit_index ^< len^(units^) - 1:
echo             value /= 1024.0
echo             unit_index += 1
echo         return f"{value:.2f} {units[unit_index]}"
echo.    
echo     def update_stats^(self, stats^):
echo         bytes_sent = stats.bytes_sent
echo         bytes_recv = stats.bytes_recv
echo         if self.prev_bytes_sent ^> 0:
echo             upload_speed = bytes_sent - self.prev_bytes_sent
echo             download_speed = bytes_recv - self.prev_bytes_recv
echo         else:
echo             upload_speed = 0
echo             download_speed = 0
echo         self.prev_bytes_sent = bytes_sent
echo         self.prev_bytes_recv = bytes_recv
echo         self.download_speed_label.setText^(f"Download: {self.format_bytes^(download_speed^)}"^)
echo         self.download_total_label.setText^(f"Total RX: {self.format_total_bytes^(bytes_recv^)}"^)
echo         self.upload_speed_label.setText^(f"Upload: {self.format_bytes^(upload_speed^)}"^)
echo         self.upload_total_label.setText^(f"Total TX: {self.format_total_bytes^(bytes_sent^)}"^)
echo         self.download_history.append^(download_speed / 1024.0 / 1024.0^)
echo         self.upload_history.append^(upload_speed / 1024.0 / 1024.0^)
echo         self.download_curve.setData^(list^(self.download_history^)^)
echo         self.upload_curve.setData^(list^(self.upload_history^)^)
echo.
echo.
echo class NetworkMonitor^(QMainWindow^):
echo     def __init__^(self^):
echo         super^(^).__init__^(^)
echo         self.interface_widgets = {}
echo         self.init_ui^(^)
echo         self.timer = QTimer^(^)
echo         self.timer.timeout.connect^(self.update_stats^)
echo         self.timer.start^(1000^)
echo.        
echo     def init_ui^(self^):
echo         self.setWindowTitle^('Network Monitor'^)
echo         self.setGeometry^(100, 100, 900, 700^)
echo         central_widget = QWidget^(^)
echo         self.setCentralWidget^(central_widget^)
echo         main_layout = QVBoxLayout^(^)
echo         title = QLabel^('Real-time Network Statistics'^)
echo         font = QFont^(^)
echo         font.setPointSize^(16^)
echo         font.setBold^(True^)
echo         title.setFont^(font^)
echo         title.setAlignment^(Qt.AlignCenter^)
echo         main_layout.addWidget^(title^)
echo         scroll = QScrollArea^(^)
echo         scroll.setWidgetResizable^(True^)
echo         scroll_widget = QWidget^(^)
echo         self.interfaces_layout = QVBoxLayout^(^)
echo         self.interfaces_layout.setSpacing^(15^)
echo         scroll_widget.setLayout^(self.interfaces_layout^)
echo         scroll.setWidget^(scroll_widget^)
echo         main_layout.addWidget^(scroll^)
echo         central_widget.setLayout^(main_layout^)
echo         self.update_stats^(^)
echo.    
echo     def update_stats^(self^):
echo         try:
echo             stats = psutil.net_io_counters^(pernic=True^)
echo             active_interfaces = set^(^)
echo             for interface_name, interface_stats in stats.items^(^):
echo                 if interface_name.startswith^('lo'^) or interface_name.startswith^('Loopback'^):
echo                     continue
echo                 active_interfaces.add^(interface_name^)
echo                 if interface_name not in self.interface_widgets:
echo                     widget = InterfaceWidget^(interface_name^)
echo                     self.interface_widgets[interface_name] = widget
echo                     self.interfaces_layout.addWidget^(widget^)
echo                 self.interface_widgets[interface_name].update_stats^(interface_stats^)
echo             for interface_name in list^(self.interface_widgets.keys^(^)^):
echo                 if interface_name not in active_interfaces:
echo                     widget = self.interface_widgets[interface_name]
echo                     self.interfaces_layout.removeWidget^(widget^)
echo                     widget.deleteLater^(^)
echo                     del self.interface_widgets[interface_name]
echo             if not self.interface_widgets:
echo                 if not hasattr^(self, 'no_interface_label'^):
echo                     self.no_interface_label = QLabel^('No active network interfaces detected'^)
echo                     self.no_interface_label.setAlignment^(Qt.AlignCenter^)
echo                     font = QFont^(^)
echo                     font.setPointSize^(12^)
echo                     self.no_interface_label.setFont^(font^)
echo                     self.interfaces_layout.addWidget^(self.no_interface_label^)
echo             else:
echo                 if hasattr^(self, 'no_interface_label'^):
echo                     self.interfaces_layout.removeWidget^(self.no_interface_label^)
echo                     self.no_interface_label.deleteLater^(^)
echo                     del self.no_interface_label
echo         except Exception as e:
echo             print^(f"Error updating stats: {e}"^)
echo.
echo.
echo def main^(^):
echo     app = QApplication^(sys.argv^)
echo     app.setStyle^('Fusion'^)
echo     monitor = NetworkMonitor^(^)
echo     monitor.show^(^)
echo     sys.exit^(app.exec_^(^)^)
echo.
echo.
echo if __name__ == '__main__':
echo     main^(^)
) > network_monitor.py

echo [OK] Network monitor script created
echo.

echo Step 5: Creating run script...
echo ==============================
echo.

(
echo @echo off
echo call venv\Scripts\activate.bat
echo python network_monitor.py
echo pause
) > run.bat

echo [OK] Run script created
echo.

echo ========================================
echo Setup Complete!
echo ========================================
echo.
echo The network monitor is ready to use!
echo.
echo To run the application:
echo   1. Double-click: run.bat
echo   OR
echo   2. Run from command line:
echo      cd %PROJECT_DIR%
echo      run.bat
echo.
echo The application will open in a new window.
echo.
echo Starting the network monitor now...
echo.
timeout /t 2 >nul

call run.bat
