#!/bin/bash

declare -A VARS
declare -A FUNCS

run=0
skip=0
anycase=0
depth=0

#its recording if its holding somthing
is_recording=""

#*********************************************************************************READ EACH LINE***************************************************************
read_line() {
	local current="$1"
	[[ -z "$current" || "$current" == \#* ]] && return

	without_tabs="$current"
	cmd="${without_tabs%% *}"

	if [[ "$cmd" == "if" ]]; then
		cmd_if "$(check_condition)"
		return
	elif [[ "$cmd" == "elif" ]]; then
		cmd_elif "$(check_condition)"
		return
	elif [[ "$cmd" == "else" ]]; then
		cmd_else
		return
	elif [[ "$cmd" == "end" ]]; then
		anycase=1 #add so you it makes the entrie block anycase unless you use anycase only
		cmd_end
		return
	fi
	
	if [[ "$skip" == 0 ]]; then
		if [[ "$current" != \#* ]]; then
			if [[ "$current" == *"!"* ]]; then
				inner_cmd="${current#*!}"
				inner_cmd="${inner_cmd%!*}"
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
			while IFS= read -r func_line; do
				[[ -n "$func_line" ]] && read_line "$func_line"
			done <<< "${FUNCS[$cmd]}"
		fi
	fi
else
	return
fi
}
#******************************************************FORMAT****************************************************************************************
format() {
	text="${without_tabs#*_}"
	text="${text%_}"
	
	while [[ "$text" == *"-"*"-"* ]]; do
		before_var="${text%%-*}"
		var_part="${text#*-}"
		var_name="${var_part%%-*}"
		after_var="${var_part#*-}"
		text="${before_var}${VARS[$var_name]}${after_var}"
	done
}
#**************************************************************************CHECK CONDITION***************************************************************************
check_condition() {
	format
	
	if [[ "${without_tabs}" == *"is not"* ]]; then
		local left="${text%% is not *}"
		local right="${text#* is not }"
		
		if [[ "$without_tabs" == *"anycase"* ]]; then
			left="${left,,}"
			right="${right,,}"
		fi
		
		[[ "$left" != "$right" ]] && echo "true" || echo "false"
		
	elif [[ "${without_tabs}" == *"is less than"* ]]; then
		local left="${text%% is less than *}"
		local right="${text#* is less than }"
		(( $(echo "$left < $right" | bc -l) )) && echo "true" || echo "false"
		
	elif [[ "${without_tabs}" == *"is greater than"* ]]; then
		local left="${text%% is greater than *}"
		local right="${text#* is greater than }"
		(( $(echo "$left > $right" | bc -l) )) && echo "true" || echo "false"
		
	else
		local left="${text%% is *}"
		local right="${text#* is }"
		if [[ "${without_tabs}" == *"anycase "* ]]; then
			left="${left,,}"
			right="${right,,}"
		fi
		[[ "$left" == "$right" ]] && echo "true" || echo "false"
	fi
}
#********************************************************************************CMDs**********************************************************************8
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
	if [[ "$1" == true ]]; then
		run=1
		skip=0
	else
		run=0
		skip=1
	fi
}
cmd_elif() {
	
	if [[ "$run" == 0 ]] && [[ "$1" == true ]]; then
		run=1
		skip=0
	else
		skip=1
	fi
}

cmd_else() {
	if [[ "$run" == 0 ]]; then
		run=1
		skip=0
	else
		skip=1
	fi
	
}
cmd_end() {
	run=0
	skip=0
}
cmd_random() {
	shuf -i "$1-$2" -n 1
}
cmd_function() {
	FUNCS["$1"]="$2"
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
		if [[ "$cmd" == "if" ]]; then
			((depth++))
			FUNCS["$is_recording"]+="$without_tabs"$'\n'
		elif [[ "$cmd" == "end" ]]; then
			((depth--))
			if [[ "${depth}" == 0 ]]; then
				is_recording=""
			else
				FUNCS["$is_recording"]+="$without_tabs"$'\n'
			fi
		else
			FUNCS["$is_recording"]+="$without_tabs"$'\n'
		fi
	else
		read_line "$without_tabs"
	fi
	
done < "$1"
