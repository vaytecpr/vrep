@echo off
TITLE Vaytec RepSystem - Lanzador de Servidor y App

:: 0. Verificar si MySQL está en ejecución
echo Verificando estado de MySQL...
:: Buscamos el proceso mysqld.exe en la lista de tareas activas
tasklist /FI "IMAGENAME eq mysqld.exe" 2>NUL | find /I /N "mysqld.exe">NUL
if "%ERRORLEVEL%"=="1" (
    echo [INFO] MySQL no detectado. Intentando iniciar el servicio automaticamente...
    
    :: Intenta iniciar los nombres de servicio mas comunes (requiere privilegios de Admin)
    net start mysql >nul 2>&1
    if %ERRORLEVEL% NEQ 0 net start mysql80 >nul 2>&1
    
    :: Damos unos segundos para que el motor termine de arrancar
    timeout /t 5 /nobreak > nul
    
    :: Verificamos una segunda vez
    tasklist /FI "IMAGENAME eq mysqld.exe" 2>NUL | find /I /N "mysqld.exe">NUL
    if "%ERRORLEVEL%"=="1" (
        echo.
        echo [ERROR] No se pudo iniciar MySQL. 
        echo Inicie MySQL manualmente o ejecute este script como ADMINISTRADOR.
        echo.
        pause
        exit
    )
    echo [OK] Servicio MySQL iniciado con exito.
)
echo [OK] MySQL detectado.

:: 1. Iniciar el Servidor de Imágenes Node.js
echo Iniciando servidor de imagenes (Puerto 3000)...
:: Se asume que el servidor esta en la misma carpeta o una subcarpeta llamada 'server'
:: Si esta en la raiz, usa 'cd /d "%~dp0"'
start "NodeJS Image Server" cmd /k "cd /d "%~dp0" && npm start"

:: Pequeña pausa para asegurar que el servidor suba antes que la app (3 segundos)
timeout /t 3 /nobreak > nul

:: 2. Iniciar la Aplicación Flutter
echo Iniciando aplicacion Flutter...
:: Cambiamos al directorio del proyecto Flutter y ejecutamos
start "Flutter App" cmd /k "cd /d "%~dp0" && flutter run -d windows"

echo.
echo ==========================================
echo El sistema se esta iniciando en ventanas separadas.
echo No cierres las terminales abiertas.
echo ==========================================
pause