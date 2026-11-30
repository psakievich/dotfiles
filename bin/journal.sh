#!/bin/bash

JDIR=${RECORDS_HOME:-$HOME/.local/}journal

if [ ! -d "$JDIR" ]; then
  mkdir -p "${JDIR}"
fi

dfile="${JDIR}/$(date "+%m-%d").md"
now="## $(date "+%Y (%A)")"

if [ ! -f "$dfile" ]; then
  touch "$dfile"
fi

if ! grep "$now" "$dfile" &> /dev/null ; then
  echo "$now" > "$dfile"
fi

${EDITOR:-vim} "$dfile"
