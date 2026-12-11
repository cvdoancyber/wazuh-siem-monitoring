#!/bin/bash

YARA_BIN="/usr/bin/yara"
JQ_BIN="/usr/bin/jq"
YARA_RULES="/usr/local/bin/test_wazuh.yar"
LOG_FILE="/var/ossec/logs/active-responses.log"
DEBUG_LOG="/tmp/yara_scan_debug.log"

read INPUT_JSON
echo "[$(date)] INPUT_JSON=$INPUT_JSON" >> "$DEBUG_LOG"

FILE_PATH=$(echo "$INPUT_JSON" | "$JQ_BIN" -r '.parameters.alert.syscheck.path // .parameters.alert.data.path // empty')
echo "[$(date)] FILE_PATH=$FILE_PATH" >> "$DEBUG_LOG"

if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
  echo "[$(date)] FILE_PATH invalid -> exit" >> "$DEBUG_LOG"
  exit 0
fi

sleep 2

MATCH_RESULT=""
for i in 1 2 3; do
  MATCH_RESULT=$("$YARA_BIN" "$YARA_RULES" "$FILE_PATH" 2>/dev/null)
  echo "[$(date)] try=$i MATCH_RESULT=$MATCH_RESULT" >> "$DEBUG_LOG"
  [ -n "$MATCH_RESULT" ] && break
  sleep 1
done

if [ -n "$MATCH_RESULT" ]; then
  RULE_NAME=$(echo "$MATCH_RESULT" | awk '{print $1}')
  echo "wazuh-yara: INFO - Scan result: $RULE_NAME $FILE_PATH" >> "$LOG_FILE"
  echo "[$(date)] wrote to $LOG_FILE" >> "$DEBUG_LOG"
else
  echo "[$(date)] no match after retries" >> "$DEBUG_LOG"
fi

exit 0
