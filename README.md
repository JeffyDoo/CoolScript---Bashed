# Coolscript

Coolscript is a custom programming language built entirely in Bash for the [Hack Club](https://hackclub.com) program [Bashed](https://hackclub.com).

### Features
Coolscript contains many commands of a typical language, like `speak`, `set`, and `math`.

---

### Installation and uninstallation
Before writing any coolscript code, please run these commands:

`chmod +x ./installer.sh`
and
`./installer.sh`

If you ever feel like uninstalling coolscript, run this command:

`./uninstaller.sh`

---

### Notice
Coolscript does not have `for` loops or `while` loops—you must rely on function recursion for these features.

You must also have `shuf`, `bc`, and `mpg123` (for `.mp3` audio playback with `sound`) installed. Most Linux systems include `shuf`, and `./installer.sh` will install `mpg123` and `bc` automatically.

You can also go to [TextAdventure](https://github.com/JeffyDoo/Textadventure-game-for-coolscript.git) to find a fully functioning coolscript game!
---

| Coolscript command | Description | Bash Equivalent |
| --- | --- | --- |
| `speak _hello_` | Used to print information to the terminal | `echo -e "hello"` |
| `set _x is 5_` | Used to initialize variables | `x="5"` |
| `speak _-x-_` | Similar to typical speak, using variables in place of the word | `echo "$x"` |
| `set _name is !ask _Name?_!_` | Used to ask the user a question and save the answer to a variable | `read -rp "Name? " name` |
| `set _sum is !math _5 + 5_!_` | Used to solve math problems | `sum=$(echo "5 + 5" \| bc)` |
| `set _roll is !random _1 to 10_!_` | Used to save a random number between the first int (min) and second int (max) to a variable | `roll=$(shuf -i 1-10 -n 1)` |
| `wait _2_` | Used to suspend the program for a set amount of time (in seconds) | `sleep 2` |
| `if _-x- is 5_` | A standard if command, runs its code if its condition is true | `if [[ "$x" == "5" ]]; then` |
| `if _-x- is not 5_` | Does the opposite of the if command, runs if its condition is false | `if [[ "$x" != "5" ]]; then` |
| `if _-x- is greater than 5_` | Only runs its code if the left value is greater than the right | `if (( $(echo "$x > 5" \| bc -l) )); then` |
| `if _-x- is less than 5_` | Only runs its code if the left value is less than the right | `if (( $(echo "$x < 5" \| bc -l) )); then` |
| `if solocase _-word- is hi_` | Same as if, but not case sensitive | `if [[ "${word,,}" == "hi" ]]; then` |
| `if multicase _-word- is hi_` | Same as if, but makes its entire if-elif-else block not case sensitive | `shopt -s nocasematch` |
| `elif _-x- is 3_` | Only runs its code if the left value is equal to the right and the block above it is false | `elif [[ "$x" == "3" ]]; then` |
| `else` | Only runs its code if the entire block above it is false | `else` |
| `end` | Finishes if blocks and functions | `fi` |
| `function _myFunc_` ... `end` | Creates a function to be called later | `myFunc() { ... }` |
| `myFunc _arg1 arg2_` | Used to run the specific function, pass arg1 and up to pass values through it | `myFunc "arg1" "arg2"` |
| `# comment` | A typical comment, will not run anything after a # | `# comment` |
| `clear` | Used to delete all text off the terminal, is permanently gone | `clear` |
| `clear _safe_` | Used to hide all text on the terminal, can be scrolled back up to | `clear -x` |
| `help _speak_` | Provides a simple definition of the command given (or `help _all_` for a full list), must be run to use | `man` |
| `keyboard _on_` | Uses `on` and `off` to toggle the user's keyboard visibility and cursor | `stty echo` / `stty -echo` |
| `sound` | Can be run as `sound _off_` to stop audio, or `sound _file.mp3_` to play a sound | `mpg123 -q file.mp3` |
| `live` | Allows your script to keep running while `sound` plays in the background (`sound live _file.mp3_`) | `mpg123 -q file.mp3 &` |
| `find _file_` | Used to search your computer for a file starting with the given name and return its path | `locate -i -b "file*"` |
| `write _file -gameScore-_` | Used to write text or a variable to a file, overwriting what was there before | `echo -e "$gameScore" > path` |
| `write add _file -gameScore-_` | Used to append text or a variable to the bottom of a file on a new line | `echo -e "$gameScore" >> path` |
| `read _file_` | Used to print the contents of a file to the terminal | `cat path` |
| `exit` | Cleanly exits the program | `exit 0` |
