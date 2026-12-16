#!/bin/bash

trap 'stty echo < /dev/tty 2>/dev/null; printf "\e[?25h" > /dev/tty 2>/dev/null; killall mpg123 2>/dev/null' EXIT

declare -A VARS
declare -A FUNCS

mainLoop=()

run=""
skip=0
multicase=0
cond_result=""
depth=0
skipDepth=0
keyboard_off=0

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

			if [[ "$cmd" == "clear" ]]; then
				if [[ "$without_tabs" == *"_safe_"* ]]; then
					cmd_clear "true"
				else
					cmd_clear "false"
				fi
			fi

			if [[ "$cmd" == "help" ]]; then
				cmd_help "$without_tabs"
			fi

			if [[ "$cmd" == "exit" ]]; then
				cmd_exit
			fi
			if [[ "$cmd" == "keyboard" ]]; then
				cmd_keyboard "$without_tabs"
			fi
			if [[ "$cmd" == "sound" ]]; then
				format
				cmd_sound "$text"
			fi
			if [[ "$cmd" == "find" ]]; then
				format 
				cmd_find "$text"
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
		text="${text//-$key-/"${VARS[$key]}"}"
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
	read -r -t 0.01 -n 10000 discard < /dev/tty 2>/dev/null
	stty echo < /dev/tty 2>/dev/null
	printf '\e[?25h' > /dev/tty
	read -erp "$1 " answer < /dev/tty
	if [[ "$keyboard_off" == 1 ]]; then
		stty -echo < /dev/tty 2>/dev/null
		printf '\e[?25l' > /dev/tty
	fi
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
cmd_clear() {
	if [[ "$1" == "true" ]]; then
		clear -x
	else
		clear
	fi
}
cmd_help() {
	if [[ "$cmd" == "help" ]]; then
		if [[ "$without_tabs" == *"_speak_"* ]]; then
			cmd_speak "Prints information to the terminal"
		elif [[ "$without_tabs" == *"_math_"* ]]; then
			cmd_speak "Solves a math problem and prints it to the terminal unless stored as a variable"
		elif [[ "$without_tabs" == *"_set_"* ]]; then
			cmd_speak "Stores its argument as a variable under a set name"
		elif [[ "$without_tabs" == *"_ask_"* ]]; then
			cmd_speak "Asks the terminal a question, does not store it unless paired with set, see set for more details"
		elif [[ "$without_tabs" == *"_random_"* ]]; then
			cmd_speak "Pulls a random number from within the set bounds min and max"
		elif [[ "$without_tabs" == *"_clear_"* ]]; then
			cmd_speak "Clears the terminal when run, can be run either on its own to delete all text or as clear _safe_ to simply hide the text"
		elif [[ "$without_tabs" == *"_help_"* ]]; then
			cmd_speak "If you don't know how to use this one, there's no hope for you"
		elif [[ "$without_tabs" == *"_is not_"* ]]; then
			cmd_speak "Only runs its code if its left value is not equal to its right"
		elif [[ "$without_tabs" == *"_is greater than_"* ]]; then
			cmd_speak "Only runs its code if its left value is greater than its right"
		elif [[ "$without_tabs" == *"_is less than_"* ]]; then
			cmd_speak "Only runs its code if its left value is less than its right"
		elif [[ "$without_tabs" == *"_is_"* ]]; then
			cmd_speak "Only runs its code if its left value is equal to its right"
		elif [[ "$without_tabs" == *"_function_"* ]]; then
			cmd_speak "Saves a chunk of code under a set name for use later"
		elif [[ "$without_tabs" == *"_arg_"* ]] || [[ "$without_tabs" == *"_arg1_"* ]]; then
			cmd_speak "arg1, arg2, arg3 and so on are variables you can pass to your functions"
		elif [[ "$without_tabs" == *"_wait_"* ]]; then
			cmd_speak "Suspends your program for the set amount of time"
		elif [[ "$without_tabs" == *"_exit_"* ]]; then
			cmd_speak "Stops the program immediately"
		elif [[ "$without_tabs" == *"_keyboard_"* ]]; then
			cmd_speak "Turns keyboard typing visibility and cursor on or off (keyboard _on_ / keyboard _off_)"
		elif [[ "$without_tabs" == *"_sound_"* ]]; then
			cmd_speak "Plays sound when paired with a file path"
		elif [[ "$without_tabs" == *"_live_"* ]]; then
			cmd_speak "Keeps your music and script running at the same time"
		elif [[ "$without_tabs" == *"_find_"* ]]; then
			cmd_speak "Find a file of the users computer"

		elif [[ "$without_tabs" == *"_all_"* ]]; then
			cmd_speak "Commands: speak, math, set, ask, random, clear, help, exit, keyboard, is, is not, is greater than, is less than, function, arg1, wait, sound"
		else 
			cmd_speak "Please input a valid command, see help _all_ for a list"
		fi
	fi
}
cmd_exit() {
	exit 0
}
cmd_keyboard() {
	if [[ "$without_tabs" == *"_on_"* ]]; then
		keyboard_off=0
		read -r -t 0.01 -n 10000 discard < /dev/tty 2>/dev/null
		stty echo < /dev/tty 2>/dev/null
		printf '\e[?25h' > /dev/tty
	elif [[ "$without_tabs" == *"_off_"* ]]; then
		keyboard_off=1
		stty -echo < /dev/tty 2>/dev/null
		printf '\e[?25l' > /dev/tty
	fi
}
cmd_sound() {
	local file="${1//\\/}"
	
	if [[ "$without_tabs" == *"_off_"* ]]; then
		killall mpg123 2>/dev/null
	elif [[ -f "$file" ]] && [[ "$without_tabs" == *" live "* ]] && command -v mpg123 >/dev/null 2>&1; then
		mpg123 -q "$file" >/dev/null 2>&1 &
	elif [[ -f "$file" ]] && command -v mpg123 >/dev/null 2>&1; then
		mpg123 -q "$file" >/dev/null 2>&1 
	fi
}
cmd_find() {
	local name="${1//\\/}"
	local num=1
	if [[ "$without_tabs" != "find _"* ]]; then
		num="${without_tabs%% _*}"
		num="${num#* }"
	fi
	local result
	result=$(locate -i -b "$name*" 2>/dev/null | sed -n "${num}p")
	if [[ -z "$result" ]]; then
		result=$(find "$HOME" -iname "${name}*" 2>/dev/null | sed -n "${num}p")
	fi
	if [[ -n "$result" ]]; then
		echo "$result"
	else
		cmd_speak "wrong"
	fi
# find 1
# find 1 _file_
# find 1 _file_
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

#I tried adding for and while loops, but it was torture i spent two days on with almost no tracked programing so im simply giving up, this was fun for a second ut now im just tired and it works well enough so i dont care
