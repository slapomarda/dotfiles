pragma Singleton
pragma ComponentBehavior: Bound
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property real memoryTotal: 1
    property real memoryFree: 0
    property real memoryUsed: Math.max(0, memoryTotal - memoryFree)
    property real memoryUsedPercentage: memoryTotal > 0 ? (memoryUsed / memoryTotal) : 0
    property real swapTotal: 1
    property real swapFree: 0
    property real swapUsed: Math.max(0, swapTotal - swapFree)
    property real swapUsedPercentage: swapTotal > 0 ? (swapUsed / swapTotal) : 0
    property real cpuUsage: 0
    property real gpuUsage: 0
    property int cpuTemp: 0
    property int gpuTemp: 0
    property var previousCpuStats

    Timer {
        interval: 2500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            fileMeminfo.reload();
            fileStat.reload();

            const textMeminfo = fileMeminfo.text();
            const memTotalMatch = textMeminfo.match(/MemTotal:\s*(\d+)/);
            const memAvailMatch = textMeminfo.match(/MemAvailable:\s*(\d+)/);
            const swapTotalMatch = textMeminfo.match(/SwapTotal:\s*(\d+)/);
            const swapFreeMatch = textMeminfo.match(/SwapFree:\s*(\d+)/);
            if (memTotalMatch) memoryTotal = Number(memTotalMatch[1]);
            if (memAvailMatch) memoryFree = Number(memAvailMatch[1]);
            if (swapTotalMatch) swapTotal = Number(swapTotalMatch[1]);
            if (swapFreeMatch) swapFree = Number(swapFreeMatch[1]);

            const textStat = fileStat.text();
            const cpuLine = textStat.match(/^cpu\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)/);
            if (cpuLine) {
                const stats = cpuLine.slice(1).map(Number);
                const total = stats.reduce((a, b) => a + b, 0);
                const idle = stats[3];
                if (previousCpuStats) {
                    const totalDiff = total - previousCpuStats.total;
                    const idleDiff = idle - previousCpuStats.idle;
                    cpuUsage = totalDiff > 0 ? (1 - idleDiff / totalDiff) : 0;
                }
                previousCpuStats = { total, idle };
            }

            if (!sensorProc.running) {
                sensorProc.running = true;
            }
        }
    }

    Process {
        id: sensorProc
        // GPU da nvidia-smi, CPU (Package id 0) da sensors
        command: ["sh", "-c", "nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits; sensors | grep 'Package id 0' | awk '{print $4}' | sed 's/+//;s/°C//'"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split(/\r?\n/);
                if (lines.length >= 1 && lines[0].includes(',')) {
                    const gpuData = lines[0].split(',').map(s => Number(s.trim()));
                    if (Number.isFinite(gpuData[0])) {
                        const rawGpu = Math.max(0, Math.min(1, gpuData[0] / 100));
                        root.gpuUsage = root.gpuUsage === 0 ? rawGpu : (root.gpuUsage * 0.4 + rawGpu * 0.6);
                    }
                    if (Number.isFinite(gpuData[1])) {
                        root.gpuTemp = Math.round(gpuData[1]);
                    }
                }
                if (lines.length >= 2) {
                    const cpuT = Number(lines[1].trim());
                    if (Number.isFinite(cpuT)) {
                        root.cpuTemp = Math.round(cpuT);
                    }
                }
            }
        }
    }

    FileView { id: fileMeminfo; path: "/proc/meminfo" }
    FileView { id: fileStat; path: "/proc/stat" }
}
