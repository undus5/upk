#!/usr/bin/bash

if [[ -e ~/upk.d/env.sh ]]; then
   source ~/upk.d/env.sh
fi

proc_name="caddy"
runtime_dir=${CADDY_RUNTIME_DIR:-~/upk.d/run/${proc_name}}
conf_file=${runtime_dir}/caddyfile

self_dir=$(dirname $(realpath ${BASH_SOURCE[0]}))
exec_path=${self_dir}/${proc_name}

if [[ ! -d $runtime_dir ]]; then
   mkdir -p $runtime_dir
fi

start_service() {
   local cmdl="$exec_path run --environ --config $conf_file"
   if ! pidof $proc_name &>/dev/null; then
      if [[ "$1" == "-d" || "$1" == "--debug" ]]; then
         $cmdl
      else
         nohup $cmdl &>/dev/null &
      fi
   fi
}

reload_service() {
   if pidof $proc_name &>/dev/null; then
      $exec_path reload --config $conf_file --force
   fi
}

stop_service() { pidof $proc_name | xargs kill &>/dev/null; }

trust_certs() { $exec_path trust; }

set_capability() {
   local cmdl="setcap 'cap_net_admin,cap_net_bind_service=+ep' $exec_path"
   if [[ "$1" == "-d" || "$1" == "--debug" ]]; then
      echo $cmdl
   else
      $cmdl
   fi
}

case $1 in
   start)
      start_service $2
      ;;
   stop)
      stop_service
      ;;
   reload)
      reload_service
      ;;
   restart)
      stop_service
      start_service
      ;;
   trust)
      trust_certs
      ;;
   setcap)
      set_capability $2
      ;;
   *)
      echo "usage: $(basename $0) <start|stop|reload|restart|trust|setcap>"
esac
