# CPU Monitor

## 简介

一个轻量的 Linux CPU 使用率监控脚本，按核心记录 CPU 占用，输出 CSV 日志，配合 HTML 页面可视化查看。

## 使用方法

### 1. 运行监控

```bash
chmod +x cpu_monitor.sh

# 前台运行（Ctrl+C 停止）
./cpu_monitor.sh

# 后台运行
nohup ./cpu_monitor.sh &

# 查看后台进程
ps aux | grep cpu_monitor

# 停止后台进程
kill $(pgrep -f cpu_monitor.sh)
```

### 2. 筛选高负载记录

查看总使用率超过 90% 的记录：

```bash
awk -F',' 'NR>1 && $2+0 > 90 {count++; print} END {print "共 " count " 条"}' cpu_usage_*.log
```

可自行调整 `90` 为其他阈值。

### 3. 可视化查看

将日志文件下载到本地，用浏览器打开 `cpu_viewer.html`，加载 `.log` 文件即可查看图表。

项目附带 `cpu_usage_test.log` 测试日志，可直接用于体验可视化功能。

---

# CPU Monitor

## Introduction

A lightweight Linux CPU usage monitor that logs per-core utilization to CSV, with an HTML viewer for visualization.

## Usage

### 1. Run Monitor

```bash
chmod +x cpu_monitor.sh

# Foreground (Ctrl+C to stop)
./cpu_monitor.sh

# Background
nohup ./cpu_monitor.sh &

# Check background process
ps aux | grep cpu_monitor

# Stop background process
kill $(pgrep -f cpu_monitor.sh)
```

### 2. Filter High-Load Records

Find records where total CPU usage exceeds 90%:

```bash
awk -F',' 'NR>1 && $2+0 > 90 {count++; print} END {print "Total: " count}' cpu_usage_*.log
```

Adjust `90` to any threshold you need.

### 3. Visualization

Download the log file to your local machine, open `cpu_viewer.html` in a browser, and load the `.log` file to view charts.

A sample `cpu_usage_test.log` is included for trying out the viewer.
