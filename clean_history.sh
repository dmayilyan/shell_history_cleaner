#!/usr/bin/env bash

input="$HOME/.zsh_history"
output="$HOME/.zsh_history"
dry_run=0
dedupe=1
remove_missing=0

usage() {
	cat <<-EOF
	Usage: clean_history.sh [-d|--dry-run] [-u|--dedupe] [-r|--remove-missing]

	  -d, --dry-run         print expected output line count, don't write
	  -u, --dedupe          remove duplicate history entries (default: on)
	  -r, --remove-missing  drop entries whose single-word command doesn't exist
	  -h, --help            show this help
	EOF
}

while (($# > 0)); do
	case "$1" in
		-d|--dry-run) dry_run=1 ;;
		-u|--dedupe) dedupe=1 ;;
		-r|--remove-missing) remove_missing=1 ;;
		-h|--help) usage; exit 0 ;;
		*) exit 1 ;;
	esac
	shift
done

command_exists() {
	local value="$1"
	[[ "$value" != *" "* ]] && command -v "$value" &>/dev/null
}

extract_values() {
	cut -d';' -f2 "$input"
}

dedupe_values() {
	if ((dedupe == 1)); then
		echo "Deduplicating commands..." >&2
		awk '!seen[$0]++'
	else
		cat
	fi
}

filter_existing() {
	local value
	if ((remove_missing == 1)); then
		echo "Removing missing commands..." >&2
		while read -r value; do
			if [[ "$value" == *" "* ]] || command_exists "$value"; then
				echo "$value"
			fi
		done
	else
		cat
	fi
}

lookup_lines() {
	local value
	while read -r value; do
		grep -Fam1 -- ";$value" "$input"
	done
}

cleaned() {
	extract_values | dedupe_values | filter_existing | lookup_lines
}

echo "Input lines: $(wc -l < "$input")" >&2

result=$(cleaned)

if ((dry_run == 1)); then
	echo "Expected output lines: $(wc -l <<<"$result")" >&2
else
	cp -- "$input" "$input.bak"
	echo "Output lines: $(wc -l <<<"$result")" >&2
	echo "$result" > "$output"
fi
