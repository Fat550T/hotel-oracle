@echo off
if not exist out mkdir out
javac -encoding UTF-8 -d out src\main\java\hotel\*.java
java -cp "out;lib\*;src\main\resources" hotel.Main
pause
