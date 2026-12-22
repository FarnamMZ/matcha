#!/bin/bash
# Plays test plans in a separate copy of the game and collects the screenshots.
#   run.sh <pack.zip> <out name> ["1 2 3 4"]      results: $WORK/<out name>
# TESTGAME  folder with mods/, config/, resourcepacks/sb.zip, options.txt and cp.txt (class path of the game)
# WORK      folder with plan1.txt ... plan4.txt; games run in there too     SIZE  window size, default 960x540
set -u
H=$(cd "$(dirname "$0")" && pwd); : "${TESTGAME:?}" "${WORK:?}"; T=$TESTGAME; S=$WORK; Z="$1"; O="$S/$2"; N=$(basename "$Z")
M="$(cygpath -m "$APPDATA")/ModrinthApp/meta"; JAVA=${JAVA:-$(ls -d "$M"/java_versions/*25*/bin/java.exe | head -1)}; SIZE=${SIZE:-960x540}
mkdir -p "$O"; [ -f "$S/tagtest.jar" ] || bash "$H/build_mod.sh" || exit 1
for i in ${3:-1 2 3 4}; do R=$S/run$i; mkdir -p $R/{shaderpacks,resourcepacks,config,mods,screenshots}
 cp -u "$T/mods/"{iris,sodium,fabric-api}*.jar $R/mods/; cp "$S/tagtest.jar" $R/mods/; cp "$T/config/"* $R/config/ 2>/dev/null; cp "$T/options.txt" "$T/cp.txt" $R/; cp -rn "$T/natives" $R/ 2>/dev/null
 cp "$T/resourcepacks/sb.zip" $R/resourcepacks/; cp "$Z" $R/shaderpacks/; cp "$H"/scenes/*.txt $R/
 sed -i 's#^resourcePacks:.*#resourcePacks:["vanilla","file/sb.zip"]#; s/^maxFps:.*/maxFps:260/; s/^renderClouds:.*/renderClouds:"true"/' $R/options.txt
 sed "s/^pack:PACK/pack:$N/" $S/plan$i.txt > $R/plan.txt; rm -f $R/screenshots/*.png
 ( cd $R; timeout 240 "$JAVA" -Xms1G -Xmx2500M --sun-misc-unsafe-memory-access=allow --enable-native-access=ALL-UNNAMED "-Dorg.lwjgl.system.SharedLibraryExtractPath=$(cygpath -m "$R")/natives" "-Djna.tmpdir=$(cygpath -m "$R")/natives" @cp.txt net.fabricmc.loader.impl.launch.knot.KnotClient --username TagTest --version 26.2 --gameDir . --assetsDir "$M/assets" --assetIndex 32 --uuid 00000000000000000000000000000001 --accessToken 0 --versionType release --width ${SIZE%x*} --height ${SIZE#*x} > run.log 2>&1
   echo "run$i exit $? $(ls screenshots | wc -l) shots / $(grep -c '^o:\|^off:\|^s:' plan.txt)"; cp screenshots/*.png "$O/" 2>/dev/null; cp run.log "$O/run$i.log" ) &
done; wait
grep -h "TAGTEST" $O/run*.log | grep -v "OPT " | sed 's/.*TAGTEST\] //' | sort | uniq -c
