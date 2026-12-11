#!/bin/zsh
# Generates the arcade announcer voice lines (assets/audio/sfx/vo_*.ogg).
# macOS `say` (voice Ralph) -> ffmpeg lo-fi chain: pitch down, 11 kHz resample + bitcrush,
# band-pass like a cabinet speaker, soft-clip drive and a short slap-back echo.
set -e
cd "${0:A:h}/.."
FF=$(.scratch/audio-venv/bin/python -c "import imageio_ffmpeg; print(imageio_ffmpeg.get_ffmpeg_exe())")
OUT=assets/audio/sfx
TMP=.scratch/vo
mkdir -p "$TMP" "$OUT"
VOICE="Ralph"

# key|text|rate|pitch|gain(dB)|echo
VO_LINES=(
  "vo_for|For loop machine gun!|185|0.90|9|0.25"
  "vo_nest|Nested shotgun!|175|0.90|9|0.25"
  "vo_while|While true laser!|175|0.90|9|0.25"
  "vo_python|Import python!|170|0.90|9|0.25"
  "vo_java|Java garbage collection!|185|0.90|9|0.25"
  "vo_vibe_coding|Vibe coding!|140|0.84|14|0.45"
  "vo_ftj|Fuel the jet!|165|0.90|10|0.3"
  "vo_clock_out|Clocking out!|170|0.92|9|0.25"
  "vo_mission_complete|Mission complete!|150|0.88|11|0.4"
)

for line in "${VO_LINES[@]}"; do
  IFS='|' read -r key text rate pitch gain echo <<< "$line"
  say -v "$VOICE" -r "$rate" -o "$TMP/$key.aiff" "$text"
  sr=$(printf "%.0f" $((22050 * pitch)))
  "$FF" -y -loglevel error -i "$TMP/$key.aiff" -af "\
aresample=22050,asetrate=$sr,aresample=11025,\
acrusher=bits=8:mix=0.35:mode=log:aa=1,aresample=44100,\
highpass=f=170,lowpass=f=4200,\
equalizer=f=1800:t=q:w=1.2:g=5,\
volume=${gain}dB,asoftclip=type=tanh,\
aecho=0.85:0.5:70|140:${echo}|$(printf "%.2f" $((echo * 0.5))),\
silenceremove=start_periods=1:start_threshold=-45dB,\
apad=pad_dur=0.12,volume=$((gain - 2))dB,alimiter=limit=0.95:level=false" \
    -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$OUT/$key.ogg"
  echo "$key -> $OUT/$key.ogg"
done
