@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM Тема: Диагностика клиентского компьютера
REM Автор: Шапков Глеб Юрьевич
REM Дата: 09.12.2026

set "REPORT=%~dp0pc_report.txt"

REM Заголовок отчёта
> "%REPORT%" echo Диагностика компьютера
>> "%REPORT%" echo ========================================
>> "%REPORT%" echo.

REM Операционная система
>> "%REPORT%" echo Операционная система
>> "%REPORT%" echo ----------------------------------------
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[Console]::OutputEncoding=[Text.Encoding]::UTF8; $o=Get-CimInstance Win32_OperatingSystem; 'Caption='+$o.Caption; 'Version='+$o.Version"`) do (
    >> "%REPORT%" echo %%A
)
>> "%REPORT%" echo.

REM Процессор
>> "%REPORT%" echo Процессор
>> "%REPORT%" echo ----------------------------------------
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[Console]::OutputEncoding=[Text.Encoding]::UTF8; (Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()"`) do (
    >> "%REPORT%" echo %%A
)
>> "%REPORT%" echo.

REM Оперативная память
>> "%REPORT%" echo Оперативная память
>> "%REPORT%" echo ----------------------------------------
set "MEM_TOTAL_KB=0"
set "MEM_FREE_KB=0"
for /f "usebackq tokens=1,2 delims==" %%A in (`powershell -NoProfile -Command "$o=Get-CimInstance Win32_OperatingSystem; 'TOTAL='+$o.TotalVisibleMemorySize; 'FREE='+$o.FreePhysicalMemory"`) do (
    if "%%A"=="TOTAL" set "MEM_TOTAL_KB=%%B"
    if "%%A"=="FREE" set "MEM_FREE_KB=%%B"
)
set /a MEM_TOTAL_GB=MEM_TOTAL_KB / 1048576
set /a MEM_FREE_GB=MEM_FREE_KB / 1048576
>> "%REPORT%" echo Всего памяти: !MEM_TOTAL_GB! ГБ
>> "%REPORT%" echo Свободно памяти: !MEM_FREE_GB! ГБ
>> "%REPORT%" echo.

REM Свободное место на диске C
>> "%REPORT%" echo Диск C
>> "%REPORT%" echo ----------------------------------------
set "DISK_SIZE_B=0"
set "DISK_FREE_B=0"
for /f "usebackq tokens=1,2 delims==" %%A in (`powershell -NoProfile -Command "$d=Get-CimInstance Win32_LogicalDisk | Where-Object DeviceID -eq 'C:'; 'SIZE='+$d.Size; 'FREE='+$d.FreeSpace"`) do (
    if "%%A"=="SIZE" set "DISK_SIZE_B=%%B"
    if "%%A"=="FREE" set "DISK_FREE_B=%%B"
)
set "DISK_SIZE_MB=!DISK_SIZE_B:~0,-6!"
set "DISK_FREE_MB=!DISK_FREE_B:~0,-6!"
if "!DISK_SIZE_MB!"=="" set "DISK_SIZE_MB=0"
if "!DISK_FREE_MB!"=="" set "DISK_FREE_MB=0"
set /a DISK_SIZE_GB=DISK_SIZE_MB / 1074
set /a DISK_FREE_GB=DISK_FREE_MB / 1074
>> "%REPORT%" echo Всего места: !DISK_SIZE_GB! ГБ
>> "%REPORT%" echo Свободно места: !DISK_FREE_GB! ГБ
>> "%REPORT%" echo.

REM Список установленных программ (из реестра)
>> "%REPORT%" echo Установленные программы
>> "%REPORT%" echo ----------------------------------------
for %%K in (
    "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall"
    "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
) do (
    for /f "tokens=2,* delims=	 " %%A in ('reg query %%K /s /v DisplayName 2^>nul ^| findstr /i "DisplayName"') do (
        set "APP=%%B"
        set "APP=!APP:REG_SZ =!"
        set "APP=!APP:REG_EXPAND_SZ =!"
        for /f "tokens=* delims= " %%C in ("!APP!") do set "APP=%%C"
        if not "!APP!"=="" >> "%REPORT%" echo !APP!
    )
)

REM Вывод отчёта в окно
type "%REPORT%"
echo.
echo Отчёт сохранён
pause
