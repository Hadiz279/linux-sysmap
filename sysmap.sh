#!/bin/bash
####################################################
# sysmap.sh - Automated System Analysis Report
# Author: Hadiz279
# Github: 
# Usage: bash sysmap.sh
###################################################

set -euo pipefail

DATE=$(date +%Y-%m-%d)
TIME=$(date +%H:%M:%S)
HOSTNAME=$(hostname -f 2>/dev/null || hostname)
OUTPUT_FILE="${sysmap_report-${HOSTNAME}-${DATE}.md}"
SCRIPT_VERSION="1.0.0"

section() {
    echo -e "\n#################### $1\n" >> "$OUTPUT_FILE"
}

code_block() {
    echo '```' >> "$OUTPUT_FILE"
    eval "$1" 2>/dev/null >> "$OUTPUT_FILE" || echo "Command failed or requires elevated privileges" >> "$OUTPUT_FILE"
    echo '```' >> "$OUTPUT_FILE"
}

detect_os() {
	if [[ -f /etc/os-release ]]; then
		source /etc/os-release
		echo "$NAME $VERSION_ID"
	elif [[ "$(uname)" == "Darwin" ]]; then
		echo "macOS $(sw_vers -productVersion)"
	else
		echo "Unknown OS"
	fi
}

OS=$(detect_os)
echo "Starting sysmap on $HOSTNAME ($OS)"
echo "Output: $OUTPUT_FILE"

# Starting report
cat > "$OUTPUT_FILE" << HEADER


|-------------------------Field--------------------------|--------------------------Value----------------------|

| **Hostname**                                           |                          $HOSTNAME                  |
| **Generated**                                          |                       $DATE at $TIME                |
| **OS**                                                 |                             $OS                     |
| **Kernel**                                             |                        $(uname -r)                  |
| **Architecture**                                       |                        $(uname -m)                  |
| **Script Version**                                     |                       $SCRIPT_VERSION               |

HEADER

#####################
# CPU INFORMATION
#####################

echo "Collecting CPU information..."
section "CPU Information"
if [[ -f /proc/cpuinfo ]]; then
	{
	echo '```'
	 echo "Model:     $(grep 'model name' /proc/cpuinfo | head -1 | cut -d: -f2 | xargs)"
        echo "Cores:     $(grep -c '^processor' /proc/cpuinfo)"
        echo "Threads:   $(grep 'siblings' /proc/cpuinfo | head -1 | awk '{print $3}' 2>/dev/null || echo 'N/A')"
        echo "Speed:     $(grep 'cpu MHz' /proc/cpuinfo | head -1 | awk '{print $4, "MHz"}' 2>/dev/null || echo 'N/A')"
	echo '```'

} >> "$OUTPUT_FILE"

elif [[ "$(uname)" == "Darwin" ]]; then
  code_block "sysctl -n machdep.cpu.brand_string && sysctl -n hw.physicalcpu && sysctl -n hw.logicalcpu"
fi	

#################
# MEMORY
#################
echo "Collecting memory info..."
section "Memory"
if command -v free &>/dev/null; then
    code_block "free -h"
else
    code_block "vm_stat | grep -E 'Pages (free|active|inactive|wired)'"
fi

#################
# DISK USAGE
################
echo "Collecting disk info..."
section "Disk Usage"
code_block "df -hT 2>/dev/null || df -h"
section "Inode Usage"
code_block "df -i 2>/dev/null || echo 'inode info not available'"
section "Block Devices"
code_block "lsblk -f 2>/dev/null || diskutil list 2>/dev/null || echo 'lsblk not available'"

#####################
#FILESYSTEM
###################
echo "Checking filesystem creation time..."
section "Filesystem Creation Time"
{
    echo '```'
    # Find root device
    ROOT_DEV=$(df / | tail -1 | awk '{print $1}')
    if command -v tune2fs &>/dev/null; then
        sudo tune2fs -l "$ROOT_DEV" 2>/dev/null | grep -E "Filesystem (created|UUID|magic)" \
            || echo "tune2fs requires sudo or filesystem is not ext4"
    else
        echo "tune2fs not available on this system"
    fi
    echo '```'
} >> "$OUTPUT_FILE"

#####################
# 10 LARGEST FILES
######################
#echo "Finding largest files (this may take a moment)..."
#section "Top 10 Largest Files (system-wide, excluding /proc /sys /dev)"
#{
#    echo '```'
#    find / \
#        -not \( -path /proc -prune \) \
#        -not \( -path /sys -prune \) \
#        -not \( -path /dev -prune \) \
#        -not \( -path /run -prune \) \
#        -type f -size +1M \
#        -printf '%s\t%p\n' 2>/dev/null \
#        | sort -rn \
#        | head -10 \
#        | awk '{printf "%.1f MB\t%s\n", $1/1048576, $2}'
#    echo '```'
#} >> "$OUTPUT_FILE"

###########################
#NETWORK
##########################
echo "Collecting network info..."
section "Network Interfaces"
code_block "ip addr show 2>/dev/null || ifconfig 2>/dev/null"
section "Routing Table"
code_block "ip route show 2>/dev/null || netstat -rn 2>/dev/null"
section "Open Ports"
code_block "ss -tuln 2>/dev/null || netstat -tuln 2>/dev/null"


###########################
# RUNNING PROCESSES
##########################
echo "Collecting process info..."
section "Top 15 Processes by CPU"
code_block "ps aux --sort=-%cpu | head -16"
section "Top 15 Processes by Memory"
code_block "ps aux --sort=-%mem | head -16"


###########################
# SERVICES
##########################
echo "Collecting service info..."
section "Running Services"
if command -v systemctl &>/dev/null; then
    code_block "systemctl list-units --type=service --state=running --no-pager"
else
    code_block "service --status-all 2>/dev/null | grep '+'"
fi

##########################
# USERS
#########################
echo "Collecting user info..."
section "System Users (UID >= 1000)"
{
    echo '```'
    awk -F: '$3 >= 1000 && $3 < 65534 {print $1, "UID:"$3, "Home:"$6, "Shell:"$7}' /etc/passwd
    echo '```'
} >> "$OUTPUT_FILE"
section "Currently Logged In"
code_block "who"
code_block "last -10"

#########################
# SECURITY
########################
echo "Checking security posture..."
section "Firewall Status"
if command -v ufw &>/dev/null; then
    code_block "sudo ufw status verbose 2>/dev/null"
elif command -v firewall-cmd &>/dev/null; then
    code_block "sudo firewall-cmd --list-all 2>/dev/null"
else
    echo "No recognized firewall tool found (ufw/firewalld)" >> "$OUTPUT_FILE"
fi
section "Failed Login Attempts (last 20)"
code_block "sudo grep 'Failed password' /var/log/auth.log 2>/dev/null | tail -20 || echo 'auth.log not readable'"

############################
# FOOTER
###########################
#{
#    echo ""
#    echo "########################"
#    echo ""
#} >> "$OUTPUT_FILE"

echo "Report complete: $OUTPUT_FILE"
