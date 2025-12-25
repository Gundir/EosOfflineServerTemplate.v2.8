#!/bin/bash
DIR=$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )
cd "${DIR}"
. ./config.ini
open http://$host:$port
python server.py $host:$port
