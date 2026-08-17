#!/bin/bash
set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
RESOURCES_DIR="${SCRIPT_DIR}/../Sources/MacHand/Resources"

mkdir -p "${RESOURCES_DIR}"

MODEL_URL="https://storage.googleapis.com/mediapipe-models/gesture_recognizer/gesture_recognizer/float16/1/gesture_recognizer.task"
MODEL_PATH="${RESOURCES_DIR}/gesture_recognizer.task"

echo "Downloading MediaPipe gesture_recognizer.task to ${MODEL_PATH}..."
curl -L -o "${MODEL_PATH}" "${MODEL_URL}"

echo "Model downloaded successfully."
