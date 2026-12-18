#!/bin/bash

JDIR=${RECORDS_HOME:-$HOME/.local/}journal

if [ ! -d "$JDIR" ]; then
  mkdir -p "${JDIR}"
fi


days_ago=${1:-0}

# date shifted back by $days_ago, in the given format
# GNU date (Linux) takes -d; BSD date (macOS) takes -v
jdate() {
  date -d "$days_ago days ago" "$1" 2>/dev/null ||
    date -v "-${days_ago}d" "$1"
}

dfile="${JDIR}/$(jdate "+%m-%d").md"
now="## $(jdate "+%Y (%A)")"

if [ ! -f "$dfile" ]; then
  touch "$dfile"
fi

if ! grep "$now" "$dfile" &> /dev/null ; then
  echo "$now" >> "$dfile"
fi

${EDITOR:-vim} "$dfile"
