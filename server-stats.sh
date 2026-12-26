#!/bin/bash 

echo "Checking the status of the server resources"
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
	echo "Hello Disk"
}

# Top 5 processes by memory.
top_5_mem(){
	echo "Top 5 processes by memory"
}

# Top 5 processes by CPU
top_5_cpu(){
	echo "Top 5 processes by cpu"
}

helper_info(){
	echo "Script usage: $(basename $0) [-c] [-m] [-d] [-t <cpu|memory>]"
}

# Script runs from here with options
#
if [[ $# -eq 0 ]]; then
	helper_info
	exit 1
fi

while getopts ':hcmdt:' OPTION; do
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
		t)
			tvalue="$OPTARG"
			if [[ $OPTARG = "memory" ]]
			then
				top_5_mem
			elif [[ $OPTARG = "cpu" ]]
			then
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
			echo "Invalid Option -h for usage information" >&2
			exit 1
			;;
	esac
done

# Optional: OS version, load average, logged in users, failed login attempts, uptime.
