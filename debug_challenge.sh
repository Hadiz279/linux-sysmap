#!/bin/bash
REPORT="system-report.txt"
echo "System Report" > $REPORT
echo "Generated: $(date +%Y-%m-%d)" >> $REPORT
echo "CPU:" >> $REPORT
cat /proc/cpuinfo | grep "model" >> $REPORT
echo "Memory:" >> $REPORT
cat /proc/meminfo >> $REPORT
echo "Disk:" >> $REPORT
df >> $REPORT
echo "Top processes" >> $REPORT
ps aux | sort | head -10 >> $REPORT
echo "Done"
