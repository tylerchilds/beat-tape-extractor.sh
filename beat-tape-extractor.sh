#!/bin/bash
# simple_bash_extract.sh

INPUT="beat_tape.aif"
SILENCE_THRESHOLD="-40dB"
MIN_SILENCE="0.5"           # 50ms silence gaps
MIN_SEGMENT="0.05"

echo "Detecting silence gaps..."

# Get silence timestamps
ffmpeg -i "$INPUT" -af silencedetect=noise=$SILENCE_THRESHOLD:duration=$MIN_SILENCE -f null - 2>&1 | \
    grep -E "silence_(start|end)" | \
    sed -n 's/.*silence_start: \([0-9.]*\).*/START \1/p; s/.*silence_end: \([0-9.]*\).*/END \1/p' > timestamps.txt

echo "=== Timestamps found ==="
cat timestamps.txt

echo -e "\n=== Generating extraction commands ==="

# Process timestamps to create segments
awk -v min_seg="$MIN_SEGMENT" -v input="$INPUT" '
BEGIN { start_time = 0; segment_num = 1 }
/START/ { 
    end_time = $2
    duration = end_time - start_time
    if (duration > min_seg) {
        printf "echo \"Extracting segment %d: %.2fs to %.2fs (%.1fs)\"\n", segment_num, start_time, end_time, duration
        printf "ffmpeg -y -i \"%s\" -ss %.2f -t %.2f -c:a libmp3lame -q:a 2 output/sample_%03d.mp3\n\n", input, start_time, duration, segment_num
        segment_num++
    }
}
/END/ { start_time = $2 }
' timestamps.txt > extract_commands.sh

chmod +x extract_commands.sh

echo "Generated extract_commands.sh"
echo "Run with: ./extract_commands.sh"
