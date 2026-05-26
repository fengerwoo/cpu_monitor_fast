# CPU Monitor

## 简介

一个轻量的 Linux CPU 使用率监控脚本，按核心记录 CPU 占用，并在每个采样点记录 CPU 占用排名前 5 的进程名及其占整机总 CPU 的比例，输出 CSV 日志，配合 HTML 页面可视化查看。

## 使用方法

### 1. 运行监控

```bash
chmod +x cpu_monitor.sh

# 前台运行（Ctrl+C 停止）
./cpu_monitor.sh

# 后台运行
nohup ./cpu_monitor.sh >/dev/null 2>&1 &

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

### 3. 日志字段

日志表头格式：

```text
timestamp,total,core0,core1,...,proc1_name,proc1_cpu,...,proc5_name,proc5_cpu
```

- `total` 和 `coreN` 为 CPU 使用率百分比。
- `procN_name` 为该采样点 CPU 增量排名第 N 的进程名，同名多进程会合并统计。
- `procN_cpu` 为该进程名在该采样点占整机总 CPU 的比例，不是单核百分比。例如 8 核机器上某进程跑满 1 个核时约为 `12.5%`。

### 4. 可视化查看

将日志文件下载到本地，用浏览器打开 `cpu_viewer.html`，加载 `.log` 文件即可查看图表。鼠标悬停在曲线上时会显示该采样点的 Top 5 进程，毛刺列表也会显示峰值采样点的 Top 进程。

项目附带 `cpu_usage_test.log` 测试日志，可直接用于体验可视化功能。

---

# CPU Monitor

## Introduction

A lightweight Linux CPU usage monitor that logs per-core utilization, plus the top 5 process names at each sample and each process name's share of total machine CPU, to CSV with an HTML viewer for visualization.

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

### 3. Log Fields

Header format:

```text
timestamp,total,core0,core1,...,proc1_name,proc1_cpu,...,proc5_name,proc5_cpu
```

- `total` and `coreN` are CPU utilization percentages.
- `procN_name` is the process name ranked N by CPU delta at that sample. Processes with the same name are merged.
- `procN_cpu` is that process name's share of total machine CPU at that sample, not a per-core percentage. For example, on an 8-core machine, one fully busy core is about `12.5%`.

### 4. Visualization

Download the log file to your local machine, open `cpu_viewer.html` in a browser, and load the `.log` file to view charts. Hovering over the chart shows the Top 5 processes at that sample, and spike items show the Top processes at each peak sample.

A sample `cpu_usage_test.log` is included for trying out the viewer.
