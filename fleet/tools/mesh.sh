#!/bin/bash
# 几何库无需 Android 运行时，可直接用 JDK 导出。
set -eu
cd "$(dirname "$0")/.."
mkdir -p build/baker
javac -encoding UTF-8 -d build/baker app/src/main/java/cn/windfleet/island/{Fleet,Shape,Vehicle,WorkTruck,Transit,TownCar}.java tools/Bake.java
java -cp build/baker cn.windfleet.island.Bake > build/baker/mesh.csv
