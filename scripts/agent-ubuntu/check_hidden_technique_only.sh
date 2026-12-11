#!/bin/bash

if [ -f /etc/ld.so.preload ] && /bin/grep -qi "libprocesshider" /etc/ld.so.preload; then
  echo "WAZUH-PROC-SUSPICIOUS: libprocesshider referenced in /etc/ld.so.preload"
fi

if [ -f /usr/local/lib/libprocesshider.so ]; then
  echo "WAZUH-PROC-SUSPICIOUS: libprocesshider shared library present on system"
fi
