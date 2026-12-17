#!/bin/bash

trap '
	stty echo < /dev/tty 2>/dev/null; 
	printf "\e[?25h" > /dev/tty 2>/dev/null; 
	killall mpg123 2>/dev/null
' EXIT

declare -A VARS
declare -A FUNCS

mainLoop=()

if_stack=""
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

	cmd_line="$current"
	cmd="${cmd_line%% *}"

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

			cmd_line="$current"
			cmd="${cmd_line%% *}"
			
			if [[ "$cmd" == "speak" ]]; then
				
				if [[ "$cmd_line" == speak\ -* ]]; then
					var="${cmd_line#speak -}"
					var="${var%-}"
					cmd_speak "${VARS[$var]}"
				else 
					format
					cmd_speak "$parsed_text"
				fi
				
			fi
			
			if [[ "$cmd" == "math" ]]; then
				format
				cmd_math "$parsed_text"
			fi
			if [[ "$cmd" == "set" ]]; then
				format
				var="${parsed_text%% is *}"
				val="${parsed_text#* is }"
				cmd_set "$var" "$val"
			fi
			if [[ "$cmd" == "ask" ]]; then
				format
				cmd_ask "$parsed_text"
			fi
			if [[ "$cmd" == "random" ]]; then
				format
				first_num="${parsed_text%% to *}"
				second_num="${parsed_text#* to }"
				cmd_random "$first_num" "$second_num"
				# 1
				# 100
				# 1 to 100
			fi
			
			if [[ -n "$cmd" && -n "${FUNCS[$cmd]}" ]]; then
				if [[ "$cmd_line" == *" _"* ]]; then
					format

					read -ra argList <<< "$parsed_text"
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
				cmd_wait "$parsed_text"
			fi

			if [[ "$cmd" == "clear" ]]; then
				if [[ "$cmd_line" == *"_safe_"* ]]; then
					cmd_clear "true"
				else
					cmd_clear "false"
				fi
			fi

			if [[ "$cmd" == "help" ]]; then
				cmd_help "$cmd_line"
			fi

			if [[ "$cmd" == "exit" ]]; then
				cmd_exit
			fi
			if [[ "$cmd" == "keyboard" ]]; then
				cmd_keyboard "$cmd_line"
			fi
			if [[ "$cmd" == "sound" ]]; then
				format
				cmd_sound "$parsed_text"
			fi
			if [[ "$cmd" == "find" ]]; then
				format 
				cmd_find "$parsed_text"
			fi
			if [[ "$cmd" == "read" ]]; then
				format 
				cmd_read "$parsed_text"
			fi
			if [[ "$cmd" == "write" ]]; then
				format
				cmd_write "$parsed_text"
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
	parsed_text="${cmd_line#*_}"
	parsed_text="${parsed_text%_}"

	for key in "${!VARS[@]}"; do
		parsed_text="${parsed_text//-$key-/"${VARS[$key]}"}"
	done
}

#**************************************************************************CHECK CONDITION***************************************************************************

check_condition() {
	format

	cond_result="false"
	
	if [[ "${cmd_line}" == *"is not"* ]]; then
		local left="${parsed_text%% is not *}"
		local right="${parsed_text#* is not }"

		check_case "$cmd_line"
		
		[[ "$left" != "$right" ]] && cond_result="true"
		
	elif [[ "${cmd_line}" == *"is less than"* ]]; then
		local left="${parsed_text%% is less than *}"
		local right="${parsed_text#* is less than }"
		(( $(echo "$left < $right" | bc -l) )) && cond_result="true"
		
	elif [[ "${cmd_line}" == *"is greater than"* ]]; then
		local left="${parsed_text%% is greater than *}"
		local right="${parsed_text#* is greater than }"
		(( $(echo "$left > $right" | bc -l) )) && cond_result="true"
		
	else
		local left="${parsed_text%% is *}"
		local right="${parsed_text#* is }"

		check_case "$cmd_line"		
		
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
		if_stack+="1"
	elif [[ "$1" == true ]]; then
		skipDepth=0
		if_stack+="1"
	else
		skipDepth=1
		if_stack+="0"
	fi
}
cmd_elif() {
	if ((skipDepth <= 1)); then
		if [[ "${if_stack: -1}" == 0 ]] && [[ "$1" == true ]]; then
			if_stack="${if_stack%?}1"
			skipDepth=0
		else
			skipDepth=1
		fi
	fi
}

cmd_else() {
	if ((skipDepth <= 1)); then
		if [[ "${if_stack: -1}" == 0 ]];then
			if_stack="${if_stack%?}1"
			skipDepth=0
		else
			skipDepth=1
		fi
	fi
}
cmd_end() {
	if_stack="${if_stack%?}"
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
		if [[ "$cmd_line" == *"_speak_"* ]]; then
			cmd_speak "Prints information to the terminal"
		elif [[ "$cmd_line" == *"_math_"* ]]; then
			cmd_speak "Solves a math problem and prints it to the terminal unless stored as a variable"
		elif [[ "$cmd_line" == *"_set_"* ]]; then
			cmd_speak "Stores its argument as a variable under a set name"
		elif [[ "$cmd_line" == *"_ask_"* ]]; then
			cmd_speak "Asks the terminal a question, does not store it unless paired with set, see set for more details"
		elif [[ "$cmd_line" == *"_random_"* ]]; then
			cmd_speak "Pulls a random number from within the set bounds min and max"
		elif [[ "$cmd_line" == *"_clear_"* ]]; then
			cmd_speak "Clears the terminal when run, can be run either on its own to delete all text or as clear _safe_ to simply hide the text"
		elif [[ "$cmd_line" == *"_help_"* ]]; then
			cmd_speak "If you don't know how to use this one, there's no hope for you"
		elif [[ "$cmd_line" == *"_is not_"* ]]; then
			cmd_speak "Only runs its code if its left value is not equal to its right"
		elif [[ "$cmd_line" == *"_is greater than_"* ]]; then
			cmd_speak "Only runs its code if its left value is greater than its right"
		elif [[ "$cmd_line" == *"_is less than_"* ]]; then
			cmd_speak "Only runs its code if its left value is less than its right"
		elif [[ "$cmd_line" == *"_is_"* ]]; then
			cmd_speak "Only runs its code if its left value is equal to its right"
		elif [[ "$cmd_line" == *"_function_"* ]]; then
			cmd_speak "Saves a chunk of code under a set name for use later"
		elif [[ "$cmd_line" == *"_arg_"* ]] || [[ "$cmd_line" == *"_arg1_"* ]]; then
			cmd_speak "arg1, arg2, arg3 and so on are variables you can pass to your functions"
		elif [[ "$cmd_line" == *"_wait_"* ]]; then
			cmd_speak "Suspends your program for the set amount of time"
		elif [[ "$cmd_line" == *"_exit_"* ]]; then
			cmd_speak "Stops the program immediately"
		elif [[ "$cmd_line" == *"_keyboard_"* ]]; then
			cmd_speak "Turns keyboard typing visibility and cursor on or off (keyboard _on_ / keyboard _off_)"
		elif [[ "$cmd_line" == *"_sound_"* ]]; then
			cmd_speak "Plays sound when paired with a file path"
		elif [[ "$cmd_line" == *"_live_"* ]]; then
			cmd_speak "Keeps your music and script running at the same time"
		elif [[ "$cmd_line" == *"_find_"* ]]; then
			cmd_speak "Find a file of the users computer"
		elif [[ "$cmd_line" == *"_read_"* ]]; then 
			cmd_speak "Prints a file's contents to the terminal"
		elif [[ "$cmd_line" == *"_write_"* ]]; then
			cmd_speak "Writes the commands contents to a file"
			
		elif [[ "$cmd_line" == *"_all_"* ]]; then
			cmd_speak "Commands: speak, math, set, ask, random, clear, help, exit, keyboard, is, is not, is greater than, is less than, function, arg1, wait, sound, find, write, read"
		else 
			cmd_speak "Please input a valid command, see help _all_ for a list"
		fi
	fi
}
cmd_exit() {
	exit 0
}
cmd_keyboard() {
	if [[ "$cmd_line" == *"_on_"* ]]; then
		keyboard_off=0
		read -r -t 0.01 -n 10000 discard < /dev/tty 2>/dev/null
		stty echo < /dev/tty 2>/dev/null
		printf '\e[?25h' > /dev/tty
	elif [[ "$cmd_line" == *"_off_"* ]]; then
		keyboard_off=1
		stty -echo < /dev/tty 2>/dev/null
		printf '\e[?25l' > /dev/tty
	fi
}
cmd_sound() {
	local file="${1//\\/}"
	
	if [[ "$cmd_line" == *"_off_"* ]]; then
		killall mpg123 2>/dev/null
	elif [[ -f "$file" ]] && [[ "$cmd_line" == *" live "* ]] && command -v mpg123 >/dev/null 2>&1; then
		mpg123 -q "$file" >/dev/null 2>&1 &
	elif [[ -f "$file" ]] && command -v mpg123 >/dev/null 2>&1; then
		mpg123 -q "$file" >/dev/null 2>&1 
	fi
}
cmd_find() {
	local name="${1//\\/}"
	local num=1
	if [[ "$cmd_line" != "find _"* ]]; then
		num="${cmd_line%% _*}"
		num="${num##* }"
	fi
	local result
	result=$(locate -i -b "$name*" 2>/dev/null | sed -n "${num}p")
	if [[ -z "$result" ]]; then
		cmd_speak "No files match that name:"
		cmd_speak "Remember, the file name is not case sensitive, but spaces and symbols do matter"
	fi
	if [[ -n "$result" ]]; then
		echo "$result"
	else
		cmd_speak "*****Error*****"
	fi
# find 1
# find 1 _file_
# find 1 _file_
}
cmd_write() {
	local file="${1%% *}"
	local content="${1#* }"
	local num=1
	if [[ "$cmd_line" != "write _"* && "$cmd_line" != "write add _"* ]]; then
		num="${cmd_line%% _*}"
		num="${num##* }"
	fi
	local path

	path=$(locate -i -b "$file*" 2>/dev/null | sed -n "${num}p")

	if [[ -z "$path" ]]; then
		cmd_speak "No files match that name:"
		cmd_speak "Remember, the file name is not case sensitive, but spaces and symbols do matter"
	else
		if [[ "$cmd_line" == *" add "* ]]; then
			echo -e "$content" >> "$path"
		else
			echo -e "$content" > "$path"
		fi
	fi
}
cmd_read() {
	local file="${1//\\/}"
	local num=1
	if [[ "$cmd_line" != "read _"* ]]; then
		num="${cmd_line%% _*}"
		num="${num##* }"
	fi
	local path

	path=$(locate -i -b "$file*" 2>/dev/null | sed -n "${num}p")
	if [[ -z "$path" ]]; then
		cmd_speak "No files match that name:"
		cmd_speak "Remember, the file name is not case sensitive, but spaces and symbols do matter"
	elif [[ -f "$path" ]]; then
		cat "$path"
	else
		cmd_speak "*****Error*****"
	fi
}

#***********************************************************************************ANY/SOLO/MULTI-case code************************************************************

check_case(){
	local prefix="${cmd_line}"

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
	cmd_line="${line#"${line%%[!$'\t ']*}"}"
	cmd="${cmd_line%% *}"

	if [[ "$cmd" == "function" ]]; then
		format
		FUNCS["$parsed_text"]=""
		is_recording="$parsed_text"
		depth=1
	elif [[ -n "$is_recording" ]]; then
		countDepth
		if [[ "$depth" == 0 ]]; then 
			is_recording=""
		else
			FUNCS["$is_recording"]+="$cmd_line"$'\n'
		fi
	else
		read_line "$cmd_line"
	fi
	
done < "$1"

#I tried adding for and while loops, but it was torture i spent two days on with almost no tracked programing so im simply giving up, this was fun for a second ut now im just tired and it works well enough so i dont care
