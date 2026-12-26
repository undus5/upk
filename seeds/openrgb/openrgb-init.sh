#!/bin/bash

self_dir=$(dirname $(realpath ${BASH_SOURCE[0]}))
exec_path=${self_dir}/openrgb.AppImage
lock_file=/tmp/openrgb.lock

if [[ -z "$OPENRGB_PROFILE" ]]; then
   exit 0
fi

if [[ -f $lock_file || ! -x $exec_path ]]; then
   exit 0
fi

if $exec_path -lp | grep '^[0-9]:' | awk '{print $2}' | grep -q "^$OPENRGB_PROFILE$"; then
   $exec_path --profile "$OPENRGB_PROFILE" &>/dev/null &
   touch $lock_file
fi
