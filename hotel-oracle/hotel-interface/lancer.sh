#!/bin/sh
mkdir -p out
javac -encoding UTF-8 -d out src/main/java/hotel/*.java && java -cp "out:lib/*:src/main/resources" hotel.Main
