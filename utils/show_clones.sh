zfs get -H -o name,value origin -r guest/lxc | awk '$2 != "-"'
