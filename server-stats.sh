#!/bin/bash 

echo "Checking the status of the server resources"
echo 
check_cpu(){
	# Total CPU usage
	read -r cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat

	cpu_last_sum=$((user + nice + system + idle + iowait + irq + softirq + steal))
	cpu_last_idle=$((idle + iowait))

	while :; do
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
	
	echo "Total: $total_gb GiB."
	echo "Free: $free_gb GiB."
	echo "Available: $avail_gb GiB."
	echo "Usage: $usage_gb GiB."

	echo "$(date '+%H:%M:%S') Memory: ${pct}%"
}

# Total Disk (free vs used)
check_disk(){
	# Fetch information from the provided mounted disk "/" as default for now
	read -r filesys total used avail use_percent mounted_at <<< "$(df -B1 / | awk 'NR==2 { print $1, $2, $3, $4, $5, $6 }')"
	echo "fs: $filesys"
	echo "Total: $total"
	echo "used: $used"
	echo "Available: $avail"
	echo "Percent: $use_percent"
	echo "Mounted: $mounted_at"

	# Converting from Bytes to human readable formats
	total_gb=$(awk -v totalg="$total" 'BEGIN { printf "%.2f", totalg / 1024 / 1024 / 1024 }')
	used_gb=$(awk -v usedg="$used" 'BEGIN { printf "%.2f", usedg / 1024 / 1024 / 1024 }')
	avail_gb=$(awk -v availg="$avail" 'BEGIN { printf "%.2f", availg / 1024 / 1024 / 1024 }')

	echo "Converted: $total_gb; $used_gb; $avail_gb;"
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
	echo "Uptime results:"
	uptime
	echo
	echo "Who is logged"
	who
	echo 
	echo "OS Version"
	uname -a
}

helper_info(){
	echo """
		Script usage: $(basename $0) [-c] [-m] [-d] [-s] [-t <cpu|memory>]
			
		-c		To monitor CPU usage over time. It will block the rest of the script.
		-d		To report disk space usage.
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

while getopts ':hcmdst:' OPTION; do
	case "$OPTION" in
		c)
			echo "Checking CPU usage"
			check_cpu
			;;
		m)
			echo "Checking Memory usage"
			check_mem
			;;
		d)
			echo "Checking Disk usage"
			check_disk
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
#		*)
#			echo "Invalid Option. Use -h for help"
#			exit 1
#			;;
	esac
done
shift $((OPTIND -1))

if (( $# > 0)); then
	echo "Error: unexpected arguments: $*" >&2
	exit 1
fi

# Optional: OS version, load average, logged in users, failed login attempts, uptime.
