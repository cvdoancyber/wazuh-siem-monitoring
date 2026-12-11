#!/bin/bash

PID_FILE="/tmp/hidden_malware_pid.txt"

if [ -f "$PID_FILE" ]; then
  PID="$(tr -d '[:space:]' < "$PID_FILE" 2>/dev/null)"

  if [[ "$PID" =~ ^[0-9]+$ ]] && [ -d "/proc/$PID" ]; then
    PROC_NAME="$(cat "/proc/$PID/comm" 2>/dev/null || echo unknown)"

    if ! /bin/ps -p "$PID" -o pid= | /bin/grep -q '[0-9]'; then
      echo "WAZUH-PROC: pid=$PID name=$PROC_NAME exists_in_proc=yes visible_in_ps=no"
    fi
  fi
fi

check_hidden_process_only.sh
#!/bin/bash

PID_FILE="/tmp/hidden_malware_pid.txt"

if [ -f "$PID_FILE" ]; then
  PID="$(tr -d '[:space:]' < "$PID_FILE" 2>/dev/null)"

  if [[ "$PID" =~ ^[0-9]+$ ]] && [ -d "/proc/$PID" ]; then
    PROC_NAME="$(cat "/proc/$PID/comm" 2>/dev/null || echo unknown)"

    if ! /bin/ps -p "$PID" -o pid= | /bin/grep -q '[0-9]'; then
      echo "WAZUH-PROC: pid=$PID name=$PROC_NAME exists_in_proc=yes visible_in_ps=no"
    fi
  fi
fi
