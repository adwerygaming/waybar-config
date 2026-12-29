#!/bin/bash

STATUS_FILE="${XDG_RUNTIME_DIR:-/run/user/1000}/qs-control-panel.json"

if [[ -r "$STATUS_FILE" ]]; then
    cat "$STATUS_FILE"
else
    echo '{"text":"","alt":"none","class":"none"}'
fi
