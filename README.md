# Server Stats script

Bash script to help monitor system resources.
Meant to be run by admins or operations or anyone curious about their system.

## How to use

The script takes arguments which define which resource to look into
Results are output to the terminal and can be redirected to files.
Not properly formatted yet.

Clone the repository to the system to monitor.

```bash
git clone https://github.com/DGwebdes/scr-serverStat.git
```

Run it locally:
```bash
server-stats.sh -<flag>
```

Script usage: server-stats.sh [-c] [-m] [-d] [-s] [-t <cpu|memory>]
			
		-c		To monitor CPU usage over time. It will block the rest of the script.
		-d		To report disk space usage.
		-m		To report memory usage
		-t		To fetch the top 5 processes. Takes one of two options [cpu] or [memory], and report accordingly.
		-h		Displays this message
		-s		Overall system helpful information


You can monitor: 
- [x] CPU usage
- [x] Memory usage
- [x] Disk Space (used and free)
- [v] Disk I/O Activity [Partially done]
- [x] Basic System Information - uptime, os version, etc.
- [x] Top 5 processes, filtered by memory or cpu usage

---


_Inspired by:_
[Roadmap.sh](https://roadmap.sh/projects/server-stats)
