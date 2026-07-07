@echo off
echo =======================================================================
echo              INICIADOR DE SISTEMA WMS (BACKEND + FRONTEND)
echo =======================================================================
echo.
echo [1/2] Iniciando servidor Backend de Laravel en http://127.0.0.1:8000 ...
start "Laravel Backend - WMS" cmd /k "cd mi-backend && php artisan serve"

echo [2/2] Iniciando servidor Frontend de Vite/Vue en http://localhost:5173 ...
start "Vue Frontend - WMS" cmd /k "cd mi-frontend && npm run dev"

echo.
echo =======================================================================
echo ¡Ambos servidores se estan iniciando en ventanas secundarias!
echo - Ventana 1: Laravel API
echo - Ventana 2: Vite / Vue 3 App
echo.
echo Presione cualquier tecla para cerrar esta ventana de inicio...
echo =======================================================================
pause > nul
