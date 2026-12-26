#!/bin/bash

self_dir=$(dirname $(realpath ${BASH_SOURCE[0]}))
${self_dir}/bwrap.sh ${self_dir} ~/ntws/ntws
