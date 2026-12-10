#!/bin/bash
# show video format of each 24/7 live file
cd /opt/live
for d in */; do
  f="$d/full.mp4"; [ -f "$f" ] || continue
  echo "== ${d%/}"
  ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,profile,width,height,r_frame_rate,pix_fmt,bit_rate -of default=nw=1 "$f" | tr '\n' ' '; echo
  ffprobe -v error -select_streams v:0 -skip_frame nokey -show_entries frame=pts_time -read_intervals %+30 -of csv=p=0 "$f" | head -4 | tr '\n' ' '; echo
  ffprobe -v error -select_streams a:0 -show_entries stream=codec_name,sample_rate -of default=nw=1 "$f" | tr '\n' ' '; echo
done
