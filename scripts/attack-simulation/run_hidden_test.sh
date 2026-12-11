#!/bin/bash

# Use the DEFAULT name from the original library to avoid recompiling the C source code
PROCESS_NAME="evil_script.py"
PID_FILE="/tmp/hidden_malware_pid.txt"

echo "[*] Starting hidden process simulation (Bypassing AppArmor & Zombie Processes)..."

# 0. Clean up old zombie processes (Strict fix for the "Text file busy" error)
echo "[*] Cleaning up stuck processes from the previous test..."
pkill -9 -f /tmp/tcpdump 2>/dev/null
pkill -9 -f /tmp/$PROCESS_NAME 2>/dev/null
rm -f /tmp/tcpdump
rm -f /tmp/$PROCESS_NAME

# 1. Create a "fake" process by copying the harmless 'sleep' command
cp /bin/sleep /tmp/$PROCESS_NAME

# 2. Run the disguised process in the background
/tmp/$PROCESS_NAME 10000 > /dev/null 2>&1 &
PID=$!

# 3. Save the PID for later management
echo $PID > $PID_FILE
echo "[+] Disguised process '$PROCESS_NAME' has been started with PID: $PID"

# 4. Wait 1 second for the system to stabilize
sleep 1

# 5. Check the stealth capability
echo "[*] Checking stealth capability via the 'ps' command..."
if ps -p $PID > /dev/null 2>&1; then
    echo "[-] FAILURE: The process is STILL VISIBLE on the system."
else
    echo "[+] HUGE SUCCESS: The process is COMPLETELY HIDDEN from ps and top!"
    echo "    You can verify this yourself by running: ps aux | grep $PROCESS_NAME"
    echo ""
    echo "[!] The trap is set. Run the following command to force the Wazuh Agent to scan immediately:"
    echo "    sudo systemctl restart wazuh-agent"
fi
