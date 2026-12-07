#!/usr/bin/env bash
# Shortcut: ./build.sh [debug|release] is classeurtool build.
# Every other step: ./build/classeurtool <command> (help lists them).
cd "$(dirname "$0")" && mkdir -p build && formula build --emit-obj --collection trame=ext/trame/src --collection vendor=ext/trame/vendor tools/classeurtool -o build/classeurtool.o && cc -no-pie build/classeurtool.o -lm -ldl -lpthread -o build/classeurtool && rm -f build/classeurtool.o && exec ./build/classeurtool build "$@"
