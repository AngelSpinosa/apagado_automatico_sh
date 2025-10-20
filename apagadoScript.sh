#!/bin/bash

# ==========================================================
# Script para apagar el sistema a una hora fija (2:00 AM)
# y mostrar un aviso de cancelación una hora antes (1:00 AM)
# ==========================================================

# 1. Definir las variables de tiempo
APAGADO_HORA="02:00"
TIEMPO_APAGADO_SEGUNDOS=$(date -d "$APAGADO_HORA" +%s)
TIEMPO_ACTUAL_SEGUNDOS=$(date +%s)
INTERVALO_SEGUNDOS=3600  # 1 hora = 3600 segundos

# Si la hora de apagado ya pasó hoy, se programa para mañana
if [ "$TIEMPO_ACTUAL_SEGUNDOS" -ge "$TIEMPO_APAGADO_SEGUNDOS" ]; then
    TIEMPO_APAGADO_SEGUNDOS=$(date -d "$APAGADO_HORA + 1 day" +%s)
fi

# Calcular el tiempo de espera hasta el aviso (1:00 AM)
TIEMPO_AVISO_SEGUNDOS=$(("$TIEMPO_APAGADO_SEGUNDOS" - "$INTERVALO_SEGUNDOS"))
TIEMPO_ESPERA_AVISO=$(("$TIEMPO_AVISO_SEGUNDOS" - "$TIEMPO_ACTUAL_SEGUNDOS"))

# Función para mostrar el aviso de Zenity
mostrar_aviso() {
    # Muestra un diálogo con botón de 'Cancelar'
    zenity --question \
           --title="Apagado Automático Programado" \
           --text="¡ATENCIÓN! El sistema se apagará automáticamente a las $APAGADO_HORA.\n\nTienes una hora para cancelar esta acción si necesitas seguir usando Internet.\n\n¿Deseas CANCELAR el apagado programado?" \
           --width=400 \
           --ok-label="Cancelar Apagado" \
           --cancel-label="Continuar Apagado"
    
    # $? (exit status) es 0 si se presiona el botón principal (Cancelar Apagado)
    if [ $? -eq 0 ]; then
        echo "Apagado CANCELADO por el usuario." | logger -t "ApagadoAutomatico"
        exit 0
    else
        echo "Apagado CONTINUADO. Programando shutdown en 60 minutos." | logger -t "ApagadoAutomatico"
        # Programar el apagado forzado en 60 minutos
        sudo shutdown -h +60 "Apagado automático programado a las $APAGADO_HORA. Ya no se puede cancelar." &
    fi
}

# 2. Esperar hasta la hora del aviso (1:00 AM)
if [ "$TIEMPO_ESPERA_AVISO" -gt 0 ]; then
    echo "Programando aviso para la hora $TIEMPO_AVISO_SEGUNDOS (faltan $TIEMPO_ESPERA_AVISO segundos)" | logger -t "ApagadoAutomatico"
    sleep "$TIEMPO_ESPERA_AVISO"
    mostrar_aviso
else
    # Este caso se da si ejecutas el script entre la 1:00 AM y las 2:00 AM
    echo "La hora de aviso ya ha pasado. Ejecutando aviso inmediatamente." | logger -t "ApagadoAutomatico"
    mostrar_aviso
fi

exit 0
