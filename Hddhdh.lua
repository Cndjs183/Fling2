#!/system/bin/sh

# ============================================
# ИСПРАВЛЕННЫЙ скрипт fling
# ============================================

# Проверка аргументов
if [ $# -lt 4 ]; then
    echo "Использование: $0 X1 Y1 X2 Y2 [DURATION_MS]"
    echo "Пример: $0 500 1000 500 200 300"
    exit 1
fi

X1=$1
Y1=$2
X2=$3
Y2=$4
DURATION=${5:-200}

# ===== ОШИБКА №1: неправильный поиск устройства =====
# ИСПРАВЛЕНО: ищем правильно
TOUCH_DEVICE=""
for dev in /dev/input/event*; do
    if getevent -p $dev 2>/dev/null | grep -q "ABS_MT_POSITION"; then
        TOUCH_DEVICE=$dev
        break
    fi
done

if [ -z "$TOUCH_DEVICE" ]; then
    echo "❌ Ошибка: устройство сенсора не найдено!"
    echo "Попробуйте найти вручную: getevent -p | grep -B5 MT_POSITION"
    exit 1
fi

echo "✅ Использую: $TOUCH_DEVICE"

# ===== ОШИБКА №2: неправильные коды событий =====
# ИСПРАВЛЕНО: универсальные коды
EV_SYN=0
EV_KEY=1
EV_ABS=3

# Коды для пальца (универсальные)
ABS_MT_POSITION_X=0x35  # 53
ABS_MT_POSITION_Y=0x36  # 54
ABS_MT_TRACKING_ID=0x39 # 57
ABS_MT_PRESSURE=0x3a    # 58
BTN_TOUCH=0x14a         # 330

# ===== ОШИБКА №3: неправильный синтаксис sendevent =====
# ИСПРАВЛЕНО: используем hex или decimal

# DOWN
sendevent $TOUCH_DEVICE $EV_ABS $ABS_MT_TRACKING_ID 1
sendevent $TOUCH_DEVICE $EV_ABS $ABS_MT_POSITION_X $X1
sendevent $TOUCH_DEVICE $EV_ABS $ABS_MT_POSITION_Y $Y1
sendevent $TOUCH_DEVICE $EV_KEY $BTN_TOUCH 1
sendevent $TOUCH_DEVICE $EV_SYN 0 0

# ===== ОШИБКА №4: sleep слишком маленький =====
# ИСПРАВЛЕНО: добавляем задержку
sleep 0.05

# MOVE с промежуточными точками
STEPS=10
for i in $(seq 1 $STEPS); do
    # ===== ОШИБКА №5: bc не установлен =====
    # ИСПРАВЛЕНО: используем целочисленную арифметику
    CX=$((X1 + (X2 - X1) * i / STEPS))
    CY=$((Y1 + (Y2 - Y1) * i / STEPS))
    
    sendevent $TOUCH_DEVICE $EV_ABS $ABS_MT_POSITION_X $CX
    sendevent $TOUCH_DEVICE $EV_ABS $ABS_MT_POSITION_Y $CY
    sendevent $TOUCH_DEVICE $EV_SYN 0 0
    
    # ===== ОШИБКА №6: usleep не работает =====
    # ИСПРАВЛЕНО: используем sleep
    sleep 0.02
done

# UP
sendevent $TOUCH_DEVICE $EV_ABS $ABS_MT_TRACKING_ID -1
sendevent $TOUCH_DEVICE $EV_KEY $BTN_TOUCH 0
sendevent $TOUCH_DEVICE $EV_SYN 0 0

echo "✅ Fling выполнен!"
