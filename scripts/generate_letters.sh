#!/bin/sh
# Generates the eight spoken-letter WAVs for the audio stream.
# TTS source is macOS `say` (Samantha) — machine timbre is identical every
# session, which is desirable for a training stimulus. Loudness is normalized
# to the same integrated target so no letter is quieter than another.
set -e

TMP="/private/var/folders/7c/76yhd2613nn5c9y_h7ksv5vm0000gn/T/opencode/letters"
mkdir -p "$TMP" sounds

for L in c h k l q r s t; do
  say -v Samantha -o "$TMP/$L.aiff" "$L"
  # trim edge silence (-55 dB, keeps consonant breath), then normalize to -16 LUFS / -1.5 dBTP
  ffmpeg -hide_banner -loglevel info -y -i "$TMP/$L.aiff" \
    -af "silenceremove=start_periods=1:start_silence=0.02:start_threshold=-55dB:stop_periods=-1:stop_silence=0.08:stop_threshold=-55dB,loudnorm=I=-16:TP=-1.5:print_format=summary" \
    -ar 44100 -ac 1 -sample_fmt s16 "sounds/$L.wav" 2> "$TMP/$L.loudnorm.log"
  IN=$(awk -F': ' '/Input Integrated/ {print $2}' "$TMP/$L.loudnorm.log")
  OUT=$(awk -F': ' '/Output Integrated/ {print $2}' "$TMP/$L.loudnorm.log")
  printf "sounds/%s.wav  in=%s  out=%s\n" "$L" "${IN:-?}" "${OUT:-?}"
done

echo "--- durations"
for L in c h k l q r s t; do
  D=$(afinfo "sounds/$L.wav" | awk -F': ' '/estimated duration/ {print $2}')
  printf "sounds/%s.wav  %s\n" "$L" "${D:-?}"
done
