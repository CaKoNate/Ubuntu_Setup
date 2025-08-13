#!/bin/bash

LOGFILE="/var/log/fake_voicemail.log"
TIMESTAMP=$(date)

echo "==============================" >> "$LOGFILE"
echo "📤 Voicemail GIẢ LẬP gửi lúc $TIMESTAMP" >> "$LOGFILE"

# Lọc ra các dòng quan trọng và bỏ phần base64/audio
grep -E "To:|Subject:|Bạn có cuộc gọi nhỡ" >> "$LOGFILE"

echo "📎 File ghi âm: msgXXXX.wav (không hiển thị nội dung base64)" >> "$LOGFILE"
echo "==============================" >> "$LOGFILE"