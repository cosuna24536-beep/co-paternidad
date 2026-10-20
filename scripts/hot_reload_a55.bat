@echo off
title CoParenting MX - Hot Reload en Vivo (Galaxy A55)
cd /d "d:\03_Proyectos\co-paternidad\apps\mobile-flutter"

echo ==========================================================
echo    CoParenting MX - Sesion de Hot Reload en Vivo
echo    Dispositivo: Samsung Galaxy A55 (RZCXB1WK7MR)
echo ==========================================================
echo Controles interactivos una vez iniciada la app:
echo   - Presiona 'r' para Hot Reload (actualizar cambios visuales)
echo   - Presiona 'R' para Hot Restart (reiniciar estado)
echo   - Presiona 'q' para salir
echo ==========================================================
echo.

flutter run -d RZCXB1WK7MR
pause
