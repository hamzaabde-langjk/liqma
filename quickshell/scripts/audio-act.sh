#!/usr/bin/env bash
# usage: audio-act.sh default-sink|default-source <name> | sink-volume|source-volume <name> <percent> | sink-mute|source-mute <name>
case "$1" in
  default-sink)   pactl set-default-sink "$2" ;;
  default-source) pactl set-default-source "$2" ;;
  sink-volume)    pactl set-sink-volume "$2" "$3%" ;;
  source-volume)  pactl set-source-volume "$2" "$3%" ;;
  sink-mute)      pactl set-sink-mute "$2" toggle ;;
  source-mute)    pactl set-source-mute "$2" toggle ;;
esac
