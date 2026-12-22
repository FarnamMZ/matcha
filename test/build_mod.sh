#!/bin/bash
# Compiles the small test mod into $WORK/tagtest.jar. Needs a JDK 25 (JAVA_HOME or on the PATH).
set -e
H=$(cd "$(dirname "$0")" && pwd); : "${TESTGAME:?}" "${WORK:?}"; B=${JAVA_HOME:+$(cygpath -u "$JAVA_HOME")/bin/}; OUT=$WORK/modclasses; rm -rf "$OUT"; mkdir -p "$OUT"
CP=$(sed 's/^-cp "//; s/"$//' "$TESTGAME/cp.txt" | tr -d '\r\n'); IRIS=$(cygpath -m "$(ls "$TESTGAME"/mods/iris*.jar | head -1)")
printf -- '-cp "%s;%s"\n' "$CP" "$IRIS" > "$WORK/javac.args"
"${B}javac" -nowarn @"$(cygpath -m "$WORK")/javac.args" -d "$(cygpath -m "$OUT")" $(find "$H/mod" -name '*.java' | xargs -n1 cygpath -m)
cp "$H"/mod/*.json "$OUT/"; "${B}jar" cf "$(cygpath -m "$WORK")/tagtest.jar" -C "$(cygpath -m "$OUT")" .
