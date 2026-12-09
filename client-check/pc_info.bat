@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM Практическая работа 8 (часть 2): аудит клиентского ПК
REM Автор: Шапков Глеб Юрьевич

set "REPORT=%~dp0pc_report.txt"
set "APPS_RAW=%TEMP%\apps_raw.txt"
set "APPS_LIST=%TEMP%\apps_list.txt"
set /a BASE_TOTAL=5
set /a REC_COUNT=0

REM Дата и время формирования отчёта
set "STAMP="
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "Get-Date -Format 'dd.MM.yyyy HH:mm:ss'"`) do (
    set "STAMP=%%A"
)
if not defined STAMP set "STAMP=%DATE% %TIME%"

> "%REPORT%" type nul

call :log "Диагностика и аудит клиентского компьютера"
call :log "Дата и время формирования: !STAMP!"
call :log "========================================"
call :log ""

REM --- Блок 1: Операционная система ---
echo [1/6] Сбор сведений об ОС...
set "OS_CAPTION="
set "OS_VERSION="
for /f "usebackq tokens=1,* delims==" %%A in (`powershell -NoProfile -Command "[Console]::OutputEncoding=[Text.Encoding]::UTF8; $o=Get-CimInstance Win32_OperatingSystem; 'Caption='+$o.Caption; 'Version='+$o.Version"`) do (
    if "%%A"=="Caption" set "OS_CAPTION=%%B"
    if "%%A"=="Version" set "OS_VERSION=%%B"
)
call :log "Операционная система"
call :log "----------------------------------------"
if defined OS_CAPTION (
    call :log "Название: !OS_CAPTION!"
) else (
    call :log "Название: данные получить не удалось"
)
if defined OS_VERSION (
    call :log "Версия: !OS_VERSION!"
) else (
    call :log "Версия: данные получить не удалось"
)
call :log ""

REM --- Блок 2: Процессор ---
echo [2/6] Сбор сведений о процессоре...
set "CPU_NAME="
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[Console]::OutputEncoding=[Text.Encoding]::UTF8; $c=Get-CimInstance Win32_Processor | Select-Object -First 1; if($c){$c.Name.Trim()}"`) do (
    set "CPU_NAME=%%A"
)
call :log "Процессор"
call :log "----------------------------------------"
if defined CPU_NAME (
    call :log "!CPU_NAME!"
) else (
    call :log "Данные о процессоре получить не удалось"
)
call :log ""

REM --- Блок 3: Оперативная память ---
echo [3/6] Сбор сведений об оперативной памяти...
set "MEM_TOTAL_GB="
set "MEM_FREE_GB="
for /f "usebackq tokens=1,2 delims==" %%A in (`powershell -NoProfile -Command "$o=Get-CimInstance Win32_OperatingSystem; 'TOTAL='+[math]::Floor($o.TotalVisibleMemorySize/1MB); 'FREE='+[math]::Floor($o.FreePhysicalMemory/1MB)"`) do (
    if "%%A"=="TOTAL" set "MEM_TOTAL_GB=%%B"
    if "%%A"=="FREE" set "MEM_FREE_GB=%%B"
)
call :log "Оперативная память"
call :log "----------------------------------------"
if defined MEM_TOTAL_GB (
    call :log "Всего памяти: !MEM_TOTAL_GB! ГБ"
) else (
    call :log "Всего памяти: данные получить не удалось"
)
if defined MEM_FREE_GB (
    call :log "Свободно памяти: !MEM_FREE_GB! ГБ"
) else (
    call :log "Свободно памяти: данные получить не удалось"
)
call :log ""

REM --- Блок 4: Диск C ---
echo [4/6] Проверка диска C...
set "DISK_SIZE_GB="
set "DISK_FREE_GB="
for /f "usebackq tokens=1,2 delims==" %%A in (`powershell -NoProfile -Command "$d=Get-CimInstance Win32_LogicalDisk | Where-Object DeviceID -eq 'C:'; if($d){'SIZE='+[math]::Floor($d.Size/1GB); 'FREE='+[math]::Floor($d.FreeSpace/1GB)}"`) do (
    if "%%A"=="SIZE" set "DISK_SIZE_GB=%%B"
    if "%%A"=="FREE" set "DISK_FREE_GB=%%B"
)
call :log "Диск C"
call :log "----------------------------------------"
if defined DISK_SIZE_GB (
    call :log "Всего места: !DISK_SIZE_GB! ГБ"
) else (
    call :log "Всего места: данные получить не удалось"
)
if defined DISK_FREE_GB (
    call :log "Свободно места: !DISK_FREE_GB! ГБ"
) else (
    call :log "Свободно места: данные получить не удалось"
)
call :log ""

REM --- Блок 5: Опрос 64- и 32-битного реестра ---
echo [5/6] Опрос реестра установленных программ...
> "%APPS_RAW%" type nul
for %%K in (
    "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall"
    "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
) do (
    for /f "tokens=1,2,*" %%A in ('reg query %%K /s /v DisplayName 2^>nul ^| findstr /i "DisplayName"') do (
        set "APP=%%C"
        if defined APP (
            >> "%APPS_RAW%" echo(!APP!
        )
    )
)

powershell -NoProfile -Command "[Console]::OutputEncoding=[Text.Encoding]::UTF8; if(Test-Path '%APPS_RAW%'){Get-Content -Encoding UTF8 '%APPS_RAW%' | ForEach-Object {$_.Trim()} | Where-Object {$_} | Sort-Object -Unique | Set-Content -Encoding UTF8 '%APPS_LIST%'}"

call :log "Установленные программы"
call :log "----------------------------------------"
if exist "%APPS_LIST%" (
    for /f "usebackq delims=" %%A in ("%APPS_LIST%") do (
        set "RAW_LINE=%%A"
        call :log_var RAW_LINE
    )
) else (
    call :log "Список программ получить не удалось"
)
call :log ""

REM --- Блок 6: Анализ базового и излишнего ПО ---
echo [6/6] Анализ установленного ПО...
call :log "Рекомендации по базовому офисному ПО"
call :log "----------------------------------------"

call :check_base "Офисный пакет" "Office LibreOffice OpenOffice МойОфис" "Не обнаружен офисный пакет. Для работы с документами и таблицами рекомендуется установить LibreOffice или МойОфис."
call :check_base "Архиватор" "7-Zip WinRAR WinZip" "Не обнаружен архиватор. Для работы с вложениями в почте рекомендуется установить 7-Zip или WinRAR."
call :check_base "Программа для чтения PDF" "Acrobat Foxit SumatraPDF" "Не обнаружена программа для чтения PDF. Рекомендуется установить SumatraPDF или Foxit PDF Reader."
call :check_base "Браузер" "Chrome Firefox Яндекс Edge" "Не обнаружен браузер. Рекомендуется установить Chrome, Firefox или Яндекс Браузер."
call :check_base "Антивирус" "Defender Kaspersky ESET Dr.Web" "В реестре не найден сторонний антивирус. Проверьте, что встроенный Защитник Windows активен и обновляется."
call :log ""

call :log "ПО, не относящееся к базовым офисным задачам (к проверке)"
call :log "----------------------------------------"
call :log "Примечание: вывод ниже является рекомендацией к проверке, а не указанием к удалению."
call :log ""

call :check_extra "Игровое ПО и платформы" "Steam Epic GOG Origin Ubisoft Battle.net Riot game gaming"
call :check_extra "Торрент-клиенты и P2P" "torrent uTorrent BitTorrent qBittorrent Vuze"
call :check_extra "Мессенджеры для личного общения" "Discord Telegram WhatsApp Viber Skype"
call :check_extra "Развлечения и оформление" "Wallpaper OBS Soundpad VLC Winamp AIMP"

call :log "Итог проверки"
call :log "----------------------------------------"
call :log "Проверено категорий базового ПО: !BASE_TOTAL!"
call :log "Выдано рекомендаций: !REC_COUNT!"
call :log "Отчёт сохранён: %REPORT%"

if exist "%APPS_RAW%" del /f /q "%APPS_RAW%" >nul 2>&1
if exist "%APPS_LIST%" del /f /q "%APPS_LIST%" >nul 2>&1

echo.
pause
exit /b 0

:log
set "LOG_LINE=%~1"
call :log_var LOG_LINE
exit /b 0

:log_var
REM Вывод через !VAR! не ломается на &, |, <, > в названиях программ
set "OUT=!%~1!"
if not defined OUT (
    echo(
    >> "%REPORT%" echo(
) else (
    echo(!OUT!
    >> "%REPORT%" echo(!OUT!
)
exit /b 0

:check_base
set "CAT=%~1"
set "TERMS=%~2"
set "ADVICE=%~3"
set "FOUND="
for %%T in (%TERMS%) do (
    if not defined FOUND (
        for /f "usebackq delims=" %%M in (`findstr /i /c:"%%~T" "%APPS_LIST%" 2^>nul`) do (
            if not defined FOUND set "FOUND=%%M"
        )
    )
)
if defined FOUND (
    echo(!FOUND! | findstr /i "Edge" >nul
    if not errorlevel 1 (
        if /i "%CAT%"=="Браузер" (
            set "MSG=[OK] %CAT%: найдено (!FOUND! — компонент системы, не признак ручной настройки)"
            call :log_var MSG
            exit /b 0
        )
    )
    set "MSG=[OK] %CAT%: требование выполнено (!FOUND!)"
    call :log_var MSG
) else (
    set /a REC_COUNT+=1
    set "MSG=[!] %CAT%: %ADVICE%"
    call :log_var MSG
)
exit /b 0

:check_extra
set "GRP=%~1"
set "TERMS=%~2"
set "HITS=%TEMP%\group_hits.txt"
> "%HITS%" type nul
for %%T in (%TERMS%) do (
    findstr /i /c:"%%~T" "%APPS_LIST%" >> "%HITS%" 2>nul
)
set "ANY="
call :log "%GRP%:"
for /f "usebackq delims=" %%M in (`powershell -NoProfile -Command "[Console]::OutputEncoding=[Text.Encoding]::UTF8; Get-Content -Encoding UTF8 '%HITS%' | Sort-Object -Unique"`) do (
    set "ANY=1"
    set /a REC_COUNT+=1
    set "MSG=  - %%M (не относится к базовым офисным задачам и подлежит проверке)"
    call :log_var MSG
)
if not defined ANY (
    call :log "  - не найдено"
)
if exist "%HITS%" del /f /q "%HITS%" >nul 2>&1
call :log ""
exit /b 0
