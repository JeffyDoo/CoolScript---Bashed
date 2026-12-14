#!/bin/bash

declare -A VARS
declare -A FUNCS

mainLoop=()

run=""
skip=0
multicase=0
cond_result=""
depth=0
skipDepth=0

#its recording if its holding somthing
is_recording=""

#*********************************************************************************READ EACH LINE***************************************************************
read_line() {
	local current="$1"
	[[ -z "$current" || "$current" == \#* ]] && return

	without_tabs="$current"
	cmd="${without_tabs%% *}"

	if [[ "$cmd" == "if" ]]; then
		check_condition
		cmd_if "$cond_result"
		return
	elif [[ "$cmd" == "elif" ]]; then
		check_condition
		cmd_elif "$cond_result"
		return
	elif [[ "$cmd" == "else" ]]; then
		cmd_else
		return
	elif [[ "$cmd" == "end" ]]; then
		multicase=0 #done
		cmd_end
		return
	fi
	
	if [[ "$skipDepth" == 0 ]]; then
		if [[ "$current" != \#* ]]; then
			if [[ "$current" == *"!"*"!"* ]]; then
				inner_cmd="${current#*!}"
				inner_cmd="${inner_cmd%!*}"
				inner_cmd="${inner_cmd# }"
				inner_cmd="${inner_cmd% }"
				before="${current%%!*}"
				after="${current##*!}"
				
				result="$(read_line "$inner_cmd")"
				current="${before}${result}${after}"
			fi

			without_tabs="$current"
			cmd="${without_tabs%% *}"
			
			if [[ "$cmd" == "speak" ]]; then
				
				if [[ "$without_tabs" == speak\ -* ]]; then
					var="${without_tabs#speak -}"
					var="${var%-}"
					cmd_speak "${VARS[$var]}"
				else 
					format
					cmd_speak "$text"
				fi
				
			fi
			
			if [[ "$cmd" == "math" ]]; then
				format
				cmd_math "$text"
			fi
			if [[ "$cmd" == "set" ]]; then
				format
				var="${text%% is *}"
				val="${text#* is }"
				cmd_set "$var" "$val"
			fi
			if [[ "$cmd" == "ask" ]]; then
				format
				cmd_ask "$text"
			fi
			if [[ "$cmd" == "random" ]]; then
				format
			first_num="${text%% to *}"
			second_num="${text#* to }"
			cmd_random "$first_num" "$second_num"
			# 1
			# 100
			# 1 to 100
			
		fi
		
		if [[ -n "$cmd" && -n "${FUNCS[$cmd]}" ]]; then
			if [[ "$without_tabs" == *" _"* ]]; then
				format

				read -ra argList <<< "$text"
				local i=1
				for arg in "${argList[@]}"; do
					VARS["arg$i"]="$arg"
					((i++))
				done
				
				# greetUser _-userName-_
				# greetUser _Connor_
				# greetUser _-userName- 25_
				# greetUser _Connor 25_
				
			fi
			while IFS= read -r func_line; do
				[[ -n "$func_line" ]] && read_line "$func_line"
			done <<< "${FUNCS[$cmd]}"
		fi

		if [[ "$cmd" == "wait" ]]; then
			format
			cmd_wait "$text"
		fi
	fi
else
	return
fi
}

#********************************************************************Count Depth****************************************************************************************

countDepth() {
	if [[ "$cmd" == "if" ]]; then
		((depth++))
	elif [[ "$cmd" == "end" ]]; then
		((depth--))
	fi
}

#***************************************************************************FORMAT*************************************************************************************************************
format() {
	text="${without_tabs#*_}"
	text="${text%_}"

	for key in "${!VARS[@]}"; do
		text="${text//-$key-/${VARS[$key]}}"
	done
	
}
#**************************************************************************CHECK CONDITION***************************************************************************
check_condition() {
	format

	cond_result="false"
	
	if [[ "${without_tabs}" == *"is not"* ]]; then
		local left="${text%% is not *}"
		local right="${text#* is not }"

		check_case "$without_tabs"
		
		[[ "$left" != "$right" ]] && cond_result="true"
		
	elif [[ "${without_tabs}" == *"is less than"* ]]; then
		local left="${text%% is less than *}"
		local right="${text#* is less than }"
		(( $(echo "$left < $right" | bc -l) )) && cond_result="true"
		
	elif [[ "${without_tabs}" == *"is greater than"* ]]; then
		local left="${text%% is greater than *}"
		local right="${text#* is greater than }"
		(( $(echo "$left > $right" | bc -l) )) && cond_result="true"
		
	else
		local left="${text%% is *}"
		local right="${text#* is }"

		check_case "$without_tabs"		
		
		[[ "$left" == "$right" ]] && cond_result="true"
	fi
}
#********************************************************************************CMDs*****************************************************************************************
cmd_speak() {
	echo -e "$1"
}
cmd_math() {
	echo -e "$1" | bc 2>/dev/null
}
cmd_set() {
	VARS["$1"]="$2"
}
cmd_ask() {
	read -rp "$1 " answer < /dev/tty
	echo "$answer"
} 
cmd_if() {
	if ((skipDepth > 0)); then
		((skipDepth++))
		run+="1"
	elif [[ "$1" == true ]]; then
		skipDepth=0
		run+="1"
	else
		skipDepth=1
		run+="0"
	fi
}
cmd_elif() {
	if ((skipDepth <= 1)); then
		if [[ "${run: -1}" == 0 ]] && [[ "$1" == true ]]; then
			run="${run%?}1"
			skipDepth=0

		else
			skipDepth=1

		fi
	fi
}

cmd_else() {
	if ((skipDepth <= 1)); then
		if [[ "${run: -1}" == 0 ]];then
			run="${run%?}1"
			skipDepth=0
		else
			skipDepth=1
		fi
	fi
	
}
cmd_end() {
	run="${run%?}"
	if ((skipDepth > 0)); then
		((skipDepth--))
	fi
}
cmd_random() {
	shuf -i "$1-$2" -n 1
}
cmd_function() {
	FUNCS["$1"]="$2"
}
cmd_wait() {
	sleep "$1"
}
#***********************************************************************************ANY/SOLO/MULTI-case code************************************************************

check_case(){

	local prefix="${without_tabs}"

	if [[ "$prefix" == *"solocase"* ]]; then
		left="${left,,}"
		right="${right,,}"
		
	elif [[ "$prefix" == *"multicase"* || "$multicase" == 1 ]]; then
		left="${left,,}"
		right="${right,,}"
		multicase=1
	fi
}

#*************************************************************************************MAIN LOOP***********************************************************************************
while IFS= read -r line || [[ -n "$line" ]]; do
	without_tabs="${line#"${line%%[!$'\t ']*}"}"
	cmd="${without_tabs%% *}"

	if [[ "$cmd" == "function" ]]; then
		format
		FUNCS["$text"]=""
		is_recording="$text"
		depth=1
	elif [[ -n "$is_recording" ]]; then
		countDepth
		if [[ "$depth" == 0 ]]; then 
			is_recording=""
		else
			FUNCS["$is_recording"]+="$without_tabs"$'\n'
		fi
	
	else
		read_line "$without_tabs"
	fi
	
done < "$1"

#I tried adding for and while loops, but it was tourture i spent two days on with almost no tracked programing so im simply giving up, this was fun for a second ut now im just tired and it works well enough so i dont care
