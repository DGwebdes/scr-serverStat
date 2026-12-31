#!/bin/bash 

#### COLORS 
RED='\033[2;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;7;33m'
BLUE='\033[0;3;4;34m'
RESET='\033[0m'

echo -e "${YELLOW}Checking the status of the server resources ${RESET}"
echo 
check_cpu(){
	# Total CPU usage
	read -r cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat

	local cpu_last_sum=$((user + nice + system + idle + iowait + irq + softirq + steal))
	local cpu_last_idle=$((idle + iowait))
	declare -i timer=10
	while [[ $timer > 0 ]]; do
		sleep 1

		# Current CPU snapshot
		read -r cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat

		# Calculate total CPU time
		cpu_sum=$((user + nice + system + idle + iowait + irq + softirq + steal))

		# Calculate idle time
		cpu_idle=$((idle + iowait))

		# Differences between snapshots
		cpu_delta=$((cpu_sum - cpu_last_sum))
		cpu_idle_delta=$((cpu_idle - cpu_last_idle))

		# Calculate CPU Usage
		if (( cpu_delta > 0 )); then
			cpu_used=$((cpu_delta - cpu_idle_delta))
			cpu_usage=$(awk -v used="$cpu_used" -v total="$cpu_delta" \
				'BEGIN { printf "%.2f", (used / total) * 100 }')

			echo "CPU usage: ${cpu_usage}%"
		else
			echo "CPU usage: unavailable"
		fi

		# Update previous snapshots
		cpu_last_sum=$cpu_sum
		cpu_last_idle=$cpu_idle


		timer=$((timer-1))
	done
}

# Total Memory (free vs used)
check_mem(){
	local mem_values
	local mem_total
	local mem_free
	local mem_avail

	mapfile -t mem_values< <(grep -E 'MemTotal|MemFree|MemAvailable' < /proc/meminfo | awk '{ print $2 }')

	mem_total=${mem_values[0]}
	mem_free=${mem_values[1]}
	mem_avail=${mem_values[2]}


	mem_usage=$(( mem_total - mem_avail ))
	pct=$(( (mem_usage * 100) / mem_total ))
	
	# Convert values to GiB
	total_gb=$(awk -v tmem="$mem_total" 'BEGIN { printf "%.2f", tmem / 1024 / 1024 }')
	free_gb=$(awk -v fmem="$mem_free" 'BEGIN { printf "%.2f", fmem / 1024 / 1024 }')
	avail_gb=$(awk -v amem="$mem_avail" 'BEGIN { printf "%.2f", amem / 1024 / 1024 }')

	usage_gb=$(awk -v mem="$mem_usage" 'BEGIN { printf "%.2f", mem / 1024 / 1024 }')
	
	echo """
	Total: $total_gb GiB.
	Free: $free_gb GiB.
	Available: $avail_gb GiB.
	Usage: $usage_gb GiB.
	"""

	echo "$(date '+%H:%M:%S') Memory: ${pct}%"
}

# Total Disk (free vs used)
check_disk(){
	# Fetch information from the provided mounted disk passed as the argument of -d
	# 
	local mntfs="$1"
	read -r filesys total used avail use_percent mounted_at <<< "$(df -B1 "$mntfs" | awk 'NR==2 { print $1, $2, $3, $4, $5, $6 }')"

	echo """
	fs: $filesys
	Total: $total
	Used: $used
	Available: $avail
	Percent: $use_percent
	Mounted at: $mounted_at
	Path Provided: $mntfs
	"""
	
	# Converting from Bytes to human readable formats
	total_gb=$(awk -v totalg="$total" 'BEGIN { printf "%.2f", totalg / 1024 / 1024 / 1024 }')
	used_gb=$(awk -v usedg="$used" 'BEGIN { printf "%.2f", usedg / 1024 / 1024 / 1024 }')
	avail_gb=$(awk -v availg="$avail" 'BEGIN { printf "%.2f", availg / 1024 / 1024 / 1024 }')
	echo
	echo "Converted to GiB:"
	echo "Total: $total_gb GiB; Used: $used_gb GiB; Available: $avail_gb GiB;"
}

disk_io(){
	# Get the target device from $1 argument (expected as sda#)
	#
	targdev="$1"
	read -r read_s written_s time_io <<< "$(awk -v tmptarg="$targdev" '$3==tmptarg { print $6, $10, $13 }' /proc/diskstats )"
	echo """
	Read: $read_s;
	Written: $written_s 
	IOTime: $time_io
	"""

	echo
	echo "Target: $targdev"
}

# Top 5 processes by memory.
top_5_mem(){
	echo "Top 5 processes by memory"
	ps aux --sort=-%mem --no-headers | head -n 5
}

# Top 5 processes by CPU
top_5_cpu(){
	echo "Top 5 processes by cpu"
	ps aux --sort=-%cpu --no-headers | head -n 5
}
sys_info(){
	echo -e "${BLUE}Uptime results:${RESET}"
	uptime
	echo
	echo -e "${BLUE}Who is logged${RESET}"
	who
	echo 
	echo -e "${BLUE}OS Version${RESET}"
	uname -a
}

helper_info(){
	echo -e """
		${GREEN}Script usage: $(basename $0) [-c] [-m] [-d] [-s] [-t <cpu|memory>] ${RESET}
			
		-c		To monitor CPU usage over time. It will block the rest of the script for about 10s by default.
		-d		To report disk space usage. Takes one argument, the mounted device to inspect passed as </path-following-leading-slash>
		-i		To report disk I/O Activity. Takes one argument, the partition to inspect, passed as <sda#>
		-m		To report memory usage
		-t		To fetch the top 5 processes. Takes one of two options [cpu] or [memory], and report accordingly.
		-h		Displays this message
		-s		Overall system helpful information
	"""
}

# Script runs from here with options
# Return if no options were provided
if [[ $# -eq 0 ]]; then
	helper_info
	exit 1
fi

while getopts ':hcmi:d:st:' OPTION; do
	case "$OPTION" in
		c)
			echo -e "Checking ${BLUE}CPU${RESET} usage"
			check_cpu
			;;
		m)
			echo -e "Checking ${BLUE}Memory${RESET} usage"
			check_mem
			;;
		d)
			echo -e "Checking ${BLUE}Disk${RESET} usage"
			dvalue="$OPTARG"

			check_disk "$dvalue"
			;;
		i)
			echo "Check Disk I/O"
			ivalue="$OPTARG"
			disk_io "$ivalue"
			;;
		s)
			echo "System information"
			sys_info
			;;
		t)
			tvalue="$OPTARG"
			
			if [[ "$OPTARG" = "memory" ]]; then
				top_5_mem
			elif [[ "$OPTARG" = "cpu" ]]; then
				top_5_cpu
			else
				echo "The arg value is invalid: $OPTARG"
			fi
			;;
		h)
			helper_info
			exit 0;
			;;
		\?)
			echo "Invalid Option. Use -h for usage information" >&2
			exit 1
			;;
		:)
			echo "Error: -${OPTARG} requires argument"
			;;
	esac
done
shift $((OPTIND -1))

if (( $# > 0)); then
	echo "Error: unexpected arguments: $*; Use -h for usage information" >&2
	exit 1
fi

