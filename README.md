############ linux-sysmap ###########
* GIVES a complete system
* report for any Linux machine — useful for server onboarding, incident
* investigation, and infrastructure documentation.

########## Basic usage #########
bash sysmap.sh

########## IT REPORTS ###########
* CPU model, cores, speed
* Memory (total/used/available)
* Disk usage per partition (bytes and inodes)
* Filesystem creation time (when the OS was installed)
* Top 10 largest files system-wide
* All network interfaces and open ports
* Running processes (top 15 by CPU and memory)
* Running services (systemd)
* User accounts and current sessions
* Firewall status

############# Requirements ##############
* bash 4+
* Tested on: Ubuntu 22.04, Debian 11, macOS 13
* Some sections require sudo
