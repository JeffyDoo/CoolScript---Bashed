#!/bin/bash

declare -A VARS

format() {
	text="${without_tabs#*_}"
	text="${text%_}"	
}
cmd_speak() {
	echo -e "$1"
}
cmd_math() {
	echo -e "$1" | bc 2>/dev/null
}
cmd_set() {
	VARS["$1"]="$2"
}

while IFS= read -r line || [[ -n "$line"  ]]; do

	without_tabs="${line#"${line%%[!$'\t']*}"}"
	tab_count=$(( ${#line} - ${#without_tabs} ))
	cmd="${without_tabs%% *}"

	if [[ "$cmd" == "speak" ]]; then
		if [[ "$without_tabs" == speak\ -* ]]; then
			var="${without_tabs#speak -}"
			var="${var%-}"
			cmd_speak "${VARS[$var]}"
		else 
			format
			cmd_speak "$text"
			#returns cmd_speakhi		
			#cmd_speak _hi_
		fi
	fi
	
	if [[ "$cmd" == "math" ]]; then
		format
		cmd_math "$text"
	fi
	if [[ "$cmd" == "set" ]]; then
		format
		var="${text%% is *}"
		val="${text#* is *}"
		cmd_set "$var"  "$val"
	fi

done < "$1"
