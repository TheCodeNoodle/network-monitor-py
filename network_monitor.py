import sys
import psutil
from collections import deque
from PyQt5.QtWidgets import (QApplication, QMainWindow, QWidget, QVBoxLayout, 
                             QHBoxLayout, QLabel, QScrollArea, QFrame)
from PyQt5.QtCore import QTimer, Qt
from PyQt5.QtGui import QFont
import pyqtgraph as pg

class InterfaceWidget(QFrame):
    def __init__(self, interface_name, parent=None):
        super().__init__(parent)
        self.interface_name = interface_name
        self.download_history = deque(maxlen=120)
        self.upload_history = deque(maxlen=120)
        self.prev_bytes_sent = 0
        self.prev_bytes_recv = 0
        
        self.setFrameStyle(QFrame.Box | QFrame.Raised)
        self.setLineWidth(2)
        self.setup_ui()
        
    def setup_ui(self):
        layout = QVBoxLayout()
        layout.setSpacing(10)
        
        # Interface name header
        name_label = QLabel(self.interface_name)
        font = QFont()
        font.setPointSize(12)
        font.setBold(True)
        name_label.setFont(font)
        layout.addWidget(name_label)
        
        # Download stats
        download_layout = QHBoxLayout()
        self.download_speed_label = QLabel("Download: 0.00 B/s")
        self.download_total_label = QLabel("Total RX: 0.00 B")
        download_layout.addWidget(self.download_speed_label)
        download_layout.addStretch()
        download_layout.addWidget(self.download_total_label)
        layout.addLayout(download_layout)
        
        # Download graph
        self.download_plot = pg.PlotWidget()
        self.download_plot.setBackground('w')
        self.download_plot.setMaximumHeight(80)
        self.download_plot.setLabel('left', 'MB/s')
        self.download_plot.showGrid(x=True, y=True, alpha=0.3)
        self.download_curve = self.download_plot.plot(pen=pg.mkPen(color='b', width=2))
        layout.addWidget(self.download_plot)
        
        # Upload stats
        upload_layout = QHBoxLayout()
        self.upload_speed_label = QLabel("Upload: 0.00 B/s")
        self.upload_total_label = QLabel("Total TX: 0.00 B")
        upload_layout.addWidget(self.upload_speed_label)
        upload_layout.addStretch()
        upload_layout.addWidget(self.upload_total_label)
        layout.addLayout(upload_layout)
        
        # Upload graph
        self.upload_plot = pg.PlotWidget()
        self.upload_plot.setBackground('w')
        self.upload_plot.setMaximumHeight(80)
        self.upload_plot.setLabel('left', 'MB/s')
        self.upload_plot.showGrid(x=True, y=True, alpha=0.3)
        self.upload_curve = self.upload_plot.plot(pen=pg.mkPen(color='r', width=2))
        layout.addWidget(self.upload_plot)
        
        self.setLayout(layout)
    
    def format_bytes(self, bytes_value):
        """Format bytes to human readable format"""
        units = ['B/s', 'KB/s', 'MB/s', 'GB/s']
        unit_index = 0
        value = float(bytes_value)
        
        while value >= 1024.0 and unit_index < len(units) - 1:
            value /= 1024.0
            unit_index += 1
        
        return f"{value:.2f} {units[unit_index]}"
    
    def format_total_bytes(self, bytes_value):
        """Format total bytes to human readable format"""
        units = ['B', 'KB', 'MB', 'GB', 'TB']
        unit_index = 0
        value = float(bytes_value)
        
        while value >= 1024.0 and unit_index < len(units) - 1:
            value /= 1024.0
            unit_index += 1
        
        return f"{value:.2f} {units[unit_index]}"
    
    def update_stats(self, stats):
        """Update interface statistics"""
        bytes_sent = stats.bytes_sent
        bytes_recv = stats.bytes_recv
        
        # Calculate speeds (bytes per second)
        if self.prev_bytes_sent > 0:
            upload_speed = bytes_sent - self.prev_bytes_sent
            download_speed = bytes_recv - self.prev_bytes_recv
        else:
            upload_speed = 0
            download_speed = 0
        
        self.prev_bytes_sent = bytes_sent
        self.prev_bytes_recv = bytes_recv
        
        # Update labels
        self.download_speed_label.setText(f"Download: {self.format_bytes(download_speed)}")
        self.download_total_label.setText(f"Total RX: {self.format_total_bytes(bytes_recv)}")
        self.upload_speed_label.setText(f"Upload: {self.format_bytes(upload_speed)}")
        self.upload_total_label.setText(f"Total TX: {self.format_total_bytes(bytes_sent)}")
        
        # Update history (convert to MB/s for graph)
        self.download_history.append(download_speed / 1024.0 / 1024.0)
        self.upload_history.append(upload_speed / 1024.0 / 1024.0)
        
        # Update graphs
        self.download_curve.setData(list(self.download_history))
        self.upload_curve.setData(list(self.upload_history))


class NetworkMonitor(QMainWindow):
    def __init__(self):
        super().__init__()
        self.interface_widgets = {}
        self.init_ui()
        
        # Setup update timer (1 second interval)
        self.timer = QTimer()
        self.timer.timeout.connect(self.update_stats)
        self.timer.start(1000)
        
    def init_ui(self):
        self.setWindowTitle('Network Monitor')
        self.setGeometry(100, 100, 900, 700)
        
        # Central widget
        central_widget = QWidget()
        self.setCentralWidget(central_widget)
        
        # Main layout
        main_layout = QVBoxLayout()
        
        # Title
        title = QLabel('Real-time Network Statistics')
        font = QFont()
        font.setPointSize(16)
        font.setBold(True)
        title.setFont(font)
        title.setAlignment(Qt.AlignCenter)
        main_layout.addWidget(title)
        
        # Scroll area for interfaces
        scroll = QScrollArea()
        scroll.setWidgetResizable(True)
        scroll_widget = QWidget()
        self.interfaces_layout = QVBoxLayout()
        self.interfaces_layout.setSpacing(15)
        scroll_widget.setLayout(self.interfaces_layout)
        scroll.setWidget(scroll_widget)
        
        main_layout.addWidget(scroll)
        central_widget.setLayout(main_layout)
        
        # Initial update
        self.update_stats()
    
    def update_stats(self):
        """Update network statistics for all interfaces"""
        try:
            # Get all network interfaces
            stats = psutil.net_io_counters(pernic=True)
            
            # Track which interfaces are still active
            active_interfaces = set()
            
            for interface_name, interface_stats in stats.items():
                # Skip loopback and inactive interfaces
                if interface_name.startswith('lo') or interface_name.startswith('Loopback'):
                    continue
                
                active_interfaces.add(interface_name)
                
                # Create widget if it doesn't exist
                if interface_name not in self.interface_widgets:
                    widget = InterfaceWidget(interface_name)
                    self.interface_widgets[interface_name] = widget
                    self.interfaces_layout.addWidget(widget)
                
                # Update stats
                self.interface_widgets[interface_name].update_stats(interface_stats)
            
            # Remove widgets for interfaces that are no longer active
            for interface_name in list(self.interface_widgets.keys()):
                if interface_name not in active_interfaces:
                    widget = self.interface_widgets[interface_name]
                    self.interfaces_layout.removeWidget(widget)
                    widget.deleteLater()
                    del self.interface_widgets[interface_name]
            
            # Show message if no interfaces
            if not self.interface_widgets:
                if not hasattr(self, 'no_interface_label'):
                    self.no_interface_label = QLabel('No active network interfaces detected')
                    self.no_interface_label.setAlignment(Qt.AlignCenter)
                    font = QFont()
                    font.setPointSize(12)
                    self.no_interface_label.setFont(font)
                    self.interfaces_layout.addWidget(self.no_interface_label)
            else:
                if hasattr(self, 'no_interface_label'):
                    self.interfaces_layout.removeWidget(self.no_interface_label)
                    self.no_interface_label.deleteLater()
                    del self.no_interface_label
                    
        except Exception as e:
            print(f"Error updating stats: {e}")


def main():
    app = QApplication(sys.argv)
    
    # Set application style
    app.setStyle('Fusion')
    
    monitor = NetworkMonitor()
    monitor.show()
    
    sys.exit(app.exec_())


if __name__ == '__main__':
    main()
