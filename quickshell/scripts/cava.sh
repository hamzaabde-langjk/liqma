#!/bin/bash
TMPFILE=$(mktemp /tmp/cava-config-XXXXXX)
cat > "$TMPFILE" << 'CAVA_CONFIG'
[general]
framerate=60
bars=10
[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 1000
[smoothing]
integral = 0
waves=0
gravity = 10000000
[input]
method=pulse
source=auto
CAVA_CONFIG
cava -p "$TMPFILE"
rm -f "$TMPFILE"
