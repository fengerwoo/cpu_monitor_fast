
  # 获取脚本所在目录
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  LOG_FILE="$SCRIPT_DIR/cpu_usage_$(date +%Y%m%d_%H%M%S).log"

  # 写入表头
  CORES=$(nproc)
  HEADER="timestamp,total"
  for i in $(seq 0 $((CORES - 1))); do
      HEADER="$HEADER,core$i"
  done
  echo "$HEADER" > "$LOG_FILE"

  echo "CPU 监控已启动，日志写入: $LOG_FILE"
  echo "按 Ctrl+C 停止"

  # 上一次各 CPU 的时间快照
  read_cpu_stats() {
      grep '^cpu' /proc/stat
  }

  prev_stats=$(read_cpu_stats)

  while true; do
      sleep 0.1

      curr_stats=$(read_cpu_stats)
      timestamp=$(date +%Y-%m-%dT%H:%M:%S.%3N)

      LINE="$timestamp"

      while IFS= read -r curr_line; do
          cpu_name=$(echo "$curr_line" | awk '{print $1}')
          prev_line=$(echo "$prev_stats" | grep "^$cpu_name ")

          # 读取当前和上次的时间字段
          read -r _ cu cn cs ci ciow ci_irq cs_irq cst cgu cgn <<< "$curr_line"
          read -r _ pu pn ps pi piow pi_irq ps_irq pst pgu pgn <<< "$prev_line"

          # 计算差值
          delta_user=$(( cu - pu ))
          delta_nice=$(( cn - pn ))
          delta_sys=$(( cs - ps ))
          delta_idle=$(( ci - pi ))
          delta_iowait=$(( ciow - piow ))
          delta_irq=$(( ci_irq - pi_irq ))
          delta_softirq=$(( cs_irq - ps_irq ))
          delta_steal=$(( cst - pst ))

          total=$(( delta_user + delta_nice + delta_sys + delta_idle + delta_iowait + delta_irq + delta_softirq + delta_steal ))
          busy=$(( total - delta_idle - delta_iowait ))

          if [ "$total" -gt 0 ]; then
              usage=$(awk "BEGIN {printf \"%.1f\", $busy * 100 / $total}")
          else
              usage="0.0"
          fi

          LINE="$LINE,$usage"
      done <<< "$curr_stats"

      echo "$LINE" >> "$LOG_FILE"
      prev_stats="$curr_stats"
  done
