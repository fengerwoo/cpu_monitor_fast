#!/usr/bin/env bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/cpu_usage_$(date +%Y%m%d_%H%M%S).log"
INTERVAL="${INTERVAL:-0.1}"
TOP_PROCESS_COUNT=5

CORES=$(nproc)
HEADER="timestamp,total"
for i in $(seq 0 $((CORES - 1))); do
    HEADER="$HEADER,core$i"
done
for i in $(seq 1 "$TOP_PROCESS_COUNT"); do
    HEADER="$HEADER,proc${i}_name,proc${i}_cpu"
done
echo "$HEADER" > "$LOG_FILE"

echo "CPU 监控已启动，日志写入: $LOG_FILE"
echo "按 Ctrl+C 停止"

read_cpu_stats() {
    grep '^cpu' /proc/stat
}

read_process_stats() {
    local stat_file stat_line comm rest state ppid pgrp session tty_nr tpgid flags minflt cminflt majflt cmajflt utime stime

    for stat_file in /proc/[0-9]*/stat; do
        [ -r "$stat_file" ] || continue
        IFS= read -r stat_line < "$stat_file" || continue
        [[ "$stat_line" =~ ^[0-9]+[[:space:]]\((.*)\)[[:space:]](.*)$ ]] || continue
        comm="${BASH_REMATCH[1]}"
        comm="${comm//$'\t'/ }"
        comm="${comm//$'\n'/ }"
        rest="${BASH_REMATCH[2]}"
        read -r state ppid pgrp session tty_nr tpgid flags minflt cminflt majflt cmajflt utime stime _ <<< "$rest"
        [[ "$utime" =~ ^[0-9]+$ && "$stime" =~ ^[0-9]+$ ]] || continue
        printf '%s\t%s\n' "$comm" $((utime + stime))
    done
}

csv_escape() {
    local value="${1:-}"
    if [[ "$value" == *","* || "$value" == *\"* || "$value" == *$'\r'* || "$value" == *$'\n'* ]]; then
        value="${value//\"/\"\"}"
        printf '"%s"' "$value"
    else
        printf '%s' "$value"
    fi
}

build_top_process_fields() {
    local prev="$1"
    local curr="$2"
    local total_jiffies="$3"
    local i=0

    while IFS=$'\t' read -r delta name; do
        i=$((i + 1))
        printf ','
        csv_escape "$name"
        if [ "$total_jiffies" -gt 0 ]; then
            awk -v delta="$delta" -v total="$total_jiffies" 'BEGIN { printf ",%.1f", delta * 100 / total }'
        else
            printf ',0.0'
        fi
    done < <(awk '
        BEGIN { FS = OFS = "\t" }
        NR == FNR {
            prev[$1] += $2
            next
        }
        {
            curr[$1] += $2
        }
        END {
            for (name in curr) {
                delta = curr[name] - prev[name]
                if (delta > 0) print delta, name
            }
        }
    ' "$prev" "$curr" | sort -rn | head -n "$TOP_PROCESS_COUNT")

    while [ "$i" -lt "$TOP_PROCESS_COUNT" ]; do
        printf ',,'
        printf '0.0'
        i=$((i + 1))
    done
}

prev_stats=$(read_cpu_stats)
prev_process_stats=$(mktemp)
curr_process_stats=$(mktemp)
trap 'rm -f "$prev_process_stats" "$curr_process_stats"' EXIT
read_process_stats > "$prev_process_stats"

while true; do
    sleep "$INTERVAL"

    curr_stats=$(read_cpu_stats)
    read_process_stats > "$curr_process_stats"
    timestamp=$(date +%Y-%m-%dT%H:%M:%S.%3N)

    LINE="$timestamp"
    total_cpu_delta=0

    while IFS= read -r curr_line; do
        cpu_name=$(awk '{print $1}' <<< "$curr_line")
        prev_line=$(grep "^$cpu_name " <<< "$prev_stats")

        read -r _ cu cn cs ci ciow ci_irq cs_irq cst cgu cgn <<< "$curr_line"
        read -r _ pu pn ps pi piow pi_irq ps_irq pst pgu pgn <<< "$prev_line"

        delta_user=$((cu - pu))
        delta_nice=$((cn - pn))
        delta_sys=$((cs - ps))
        delta_idle=$((ci - pi))
        delta_iowait=$((ciow - piow))
        delta_irq=$((ci_irq - pi_irq))
        delta_softirq=$((cs_irq - ps_irq))
        delta_steal=$((cst - pst))

        total=$((delta_user + delta_nice + delta_sys + delta_idle + delta_iowait + delta_irq + delta_softirq + delta_steal))
        busy=$((total - delta_idle - delta_iowait))

        if [ "$cpu_name" = "cpu" ]; then
            total_cpu_delta=$total
        fi

        if [ "$total" -gt 0 ]; then
            usage=$(awk "BEGIN {printf \"%.1f\", $busy * 100 / $total}")
        else
            usage="0.0"
        fi

        LINE="$LINE,$usage"
    done <<< "$curr_stats"

    LINE="$LINE$(build_top_process_fields "$prev_process_stats" "$curr_process_stats" "$total_cpu_delta")"
    echo "$LINE" >> "$LOG_FILE"

    prev_stats="$curr_stats"
    mv "$curr_process_stats" "$prev_process_stats"
    curr_process_stats=$(mktemp)
done
