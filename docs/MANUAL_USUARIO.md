# MANUAL DE USUARIO - APLICACIÓN MÓVIL AGRISMART IOT
## Guía de Instalación, Configuración, Monitoreo en Campo y Diagnóstico

---

**Sistema**: AgriSmart IoT Mobile  
**Versión**: 1.0.0 (Release de Producción)  
**Plataforma**: Android 8.0 a Android 15  
**Archivo APK**: `release/apk/agrismart-release-v1.0.0.apk` (51 MB)  
**Entorno de Operación**: Red Local Wi-Fi de Finca (100% Offline, Sin Conexión a Internet)  
**Destinatarios**: Administradores de Finca, Ingenieros Agrónomos, Técnicos de Riego y Operadores de Campo  

---

## ÍNDICE GENERAL

1. [Introducción y Propósito del Sistema](#1-introducción-y-propósito-del-sistema)
2. [Requisitos del Dispositivo Android](#2-requisitos-del-dispositivo-android)
3. [Instalación de la Aplicación (APK por USB)](#3-instalación-de-la-aplicación-apk-por-usb)
4. [Configuración Inicial de la Dirección del Servidor](#4-configuración-inicial-de-la-dirección-del-servidor)
5. [Indicadores del Estado de Conexión](#5-indicadores-del-estado-de-conexión)
6. [Pantalla de Inicio (Dashboard General)](#6-pantalla-de-inicio-dashboard-general)
7. [Pantalla de Nodos (Gestión de Parcelas)](#7-pantalla-de-nodos-gestión-de-parcelas)
8. [Pantalla de Monitoreo en Vivo (Telemetría de Sensores)](#8-pantalla-de-monitoreo-en-vivo-telemetría-de-sensores)
9. [Pantalla de Historial de Mediciones](#9-pantalla-de-historial-de-mediciones)
10. [Pantalla de Estadísticas y Análisis de Tendencias (FL Chart)](#10-pantalla-de-estadísticas-y-análisis-de-tendencias-fl-chart)
11. [Rangos Agronómicos de Referencia](#11-rangos-agronómicos-de-referencia)
12. [Resolución de Problemas Frecuentes en Campo](#12-resolución-de-problemas-frecuentes-en-campo)

---

## 1. Introducción y Propósito del Sistema

**AgriSmart IoT** es una aplicación móvil diseñada para el monitoreo continuo de variables agroambientales en cultivos agrícolas. Funciona conectada a la red Wi-Fi local generada en la finca o estación central, permitiendo visualizar datos en tiempo real provenientes de sensores inalámbricos LoRaWAN sin necesidad de contar con cobertura celular ni acceso a Internet.

### Variables Agroambientales Monitoreadas:
- **Temperatura del Aire (°C)** y **Humedad Relativa del Aire (%)**.
- **Temperatura del Suelo / Sustrato (°C)** leída mediante termopar industrial.
- **Humedad Volumétrica del Suelo (%)** para control de riego.
- **pH del Agua de Riego / Fertirriego** para nutrición vegetal.
- **Nivel de Batería del Nodo (V)** y **Calidad de Señal de Radio (RSSI / SNR)**.

---

## 2. Requisitos del Dispositivo Android

- **Sistema Operativo**: Android 8.0 (Oreo / API 26) o superior (comprobado hasta Android 15).
- **Conectividad**: Módulo Wi-Fi habilitado.
- **Memoria RAM**: 2 GB mínimo (Recomendado 3 GB o superior).
- **Almacenamiento Libre**: Al menos 150 MB de espacio disponible.
- **Importante**: No se requiere tarjeta SIM, plan de datos celulares ni cuenta de Google.

---

## 3. Instalación de la Aplicación (APK por USB)

Dado que la finca opera sin conexión a Internet, la aplicación no se descarga de Google Play Store, sino que se instala directamente mediante el archivo ejecutable `.apk`.

### Paso 1: Transferencia del Archivo al Teléfono o Tablet
1. Conectar el teléfono o tablet a la computadora mediante cable USB, o utilizar una memoria USB OTG.
2. Localizar el archivo instalador en la computadora:
   ```text
   /home/robinson/Documentos/AgriSmart/release/apk/agrismart-release-v1.0.0.apk
   ```
3. Copiar el archivo `agrismart-release-v1.0.0.apk` a la carpeta **Descargas** (Downloads) del dispositivo Android.

### Paso 2: Habilitar la Instalación de Orígenes Desconocidos
1. En el dispositivo Android, abrir **Ajustes** $\rightarrow$ **Seguridad y Privacidad** $\rightarrow$ **Instalar aplicaciones desconocidas**.
2. Seleccionar el administrador de archivos del teléfono (ej: *Files de Google*, *Mis Archivos* o *Gestor de Archivos*).
3. Activar la opción **Permitir desde esta fuente**.

### Paso 3: Ejecutar la Instalación
1. Abrir el administrador de archivos y pulsar sobre `agrismart-release-v1.0.0.apk`.
2. Presionar **Instalar**.
3. Si Google Play Protect muestra una advertencia de "Aplicación no reconocida" (debido a que la app fue firmada para entorno local privado), presionar **Más detalles** $\rightarrow$ **Instalar de todas formas**.
4. Al concluir la instalación, presionar **Abrir**.

---

## 4. Configuración Inicial de la Dirección del Servidor

Para que la aplicación sepa a qué máquina enviar las consultas dentro de la red local, se debe parametrizar la dirección IP local del servidor Ubuntu:

```
┌──────────────────────────────────────────────────────────┐
│              PANTALLA: AJUSTES DE CONEXIÓN               │
│                                                          │
│  Dirección IP del Servidor:                              │
│  ┌────────────────────────────────────────────────────┐  │
│  │ 192.168.1.100                                      │  │
│  └────────────────────────────────────────────────────┘  │
│  (Ingrese la IP local asignada al Ubuntu Server en LAN)  │
│                                                          │
│  Puerto HTTP:                                            │
│  ┌────────────────────────────────────────────────────┐  │
│  │ 8000                                               │  │
│  └────────────────────────────────────────────────────┘  │
│                                                          │
│  ┌────────────────────────────────────────────────────┐  │
│  │            [ PROBAR CONEXIÓN AL SERVIDOR ]         │  │
│  └────────────────────────────────────────────────────┘  │
│  Resultado: [✓] En línea - Latencia: 24 ms               │
│                                                          │
│  ┌────────────────────────────────────────────────────┐  │
│  │            [ GUARDAR CONFIGURACIÓN ]               │  │
│  └────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────┘
```

### Procedimiento:
1. Conectar el teléfono a la red Wi-Fi de la finca (ejemplo: `AgriSmart_WiFi`). Si Android avisa *"Esta red no tiene acceso a Internet"*, elegir **Mantener conexión siempre**.
2. Abrir la aplicación AgriSmart y dirigirse a la pestaña **Ajustes** (ícono de engranaje ⚙ en la barra inferior o superior).
3. En **Dirección IP del Servidor**, escribir la IP local del servidor (ejemplo: `192.168.1.100`).
4. En **Puerto**, confirmar que figure `8000`.
5. Presionar el botón **PROBAR CONEXIÓN**.
   - Si todo es correcto, aparecerá un mensaje verde indicando: *"Conexión exitosa al servidor (Latencia: 24 ms)"*.
6. Presionar **GUARDAR CONFIGURACIÓN**. La dirección quedará almacenada permanentemente en la memoria interna.

---

## 5. Indicadores del Estado de Conexión

En la esquina superior derecha de todas las pantallas principales se muestra una insignia (*badge*) que indica en tiempo real la salud de la conexión con el servidor:

| Insignia Visual | Significado | Causa y Acción Recomendada |
| :---: | :--- | :--- |
| ![Online](https://img.shields.io/badge/En%20línea-24ms-success) | **En Línea (Verde)** | Comunicación fluida con el servidor local. Los datos se actualizan normalmente. |
| ![Testing](https://img.shields.io/badge/Comprobando...-orange) | **Comprobando (Amarillo)** | La aplicación está enviando una solicitud HTTP de verificación de enlace. |
| ![Offline](https://img.shields.io/badge/Desconectado-red) | **Desconectado (Rojo)** | No hay respuesta del servidor. Verificar que el Wi-Fi del teléfono esté encendido y que el servidor Ubuntu esté encendido. |

> **Acceso Rápido**: Al tocar la insignia en cualquier pantalla, la app ejecuta una comprobación instantánea de latencia y muestra la ventana de diagnóstico.

---

## 6. Pantalla de Inicio (Dashboard General)

La pantalla principal proporciona una vista panorámica del estado de toda la explotación agrícola:

```
┌──────────────────────────────────────────────────────────┐
│ AgriSmart IoT                     [ En línea (24ms) ]    │
│ Monitoreo Agroambiental                                  │
├──────────────────────────────────────────────────────────┤
│ ESTADO DE LA RED DE NODOS                                │
│ ┌───────────────┐  ┌───────────────┐  ┌───────────────┐  │
│ │   15 Nodos    │  │   14 Activos  │  │  1 Inactivo   │  │
│ │  Registrados  │  │  Comunicando  │  │  Sin Señal    │  │
│ └───────────────┘  └───────────────┘  └───────────────┘  │
├──────────────────────────────────────────────────────────┤
│ RESUMEN AMBIENTAL DE LA FINCA (PROMEDIO ACTUAL)          │
│ ┌─────────────────────────┐  ┌─────────────────────────┐ │
│ │ 🌡️ Temp. Aire:  23.4 °C  │  │ 💧 Hum. Aire:   65.2 %  │ │
│ └─────────────────────────┘  └─────────────────────────┘ │
│ ┌─────────────────────────┐  ┌─────────────────────────┐ │
│ │ 🌱 Hum. Suelo:  48.5 %  │  │ ⚗️ pH Riego:    6.85    │ │
│ └─────────────────────────┘  └─────────────────────────┘ │
├──────────────────────────────────────────────────────────┤
│ ACCESO RÁPIDO A PARCELAS                                 │
│ • Parcela Norte - Palto 01             Último: Hace 2 min│
│ • Parcela Sur - Cítricos               Último: Hace 5 min│
│ • Sector Invernadero - Tomate          Último: Hace 1 min│
└──────────────────────────────────────────────────────────┘
```

- **Contadores de Nodos**:
  - **Nodos Registrados**: Total de dispositivos ESP32 dados de alta en el sistema.
  - **Activos**: Nodos que han emitido lecturas dentro de la ventana esperada.
  - **Inactivos**: Nodos sin comunicación reciente (alerta temprana de batería agotada o daño en campo).
- **Deslizar para refrescar**: Deslizar el dedo hacia abajo en la pantalla para actualizar las cifras instantáneamente.

---

## 7. Pantalla de Nodos (Gestión de Parcelas)

Permite visualizar la lista completa de parcelas y seleccionar qué nodo inspeccionar en detalle.

- **Buscador y Filtros**: Permite filtrar parcelas por nombre o estado operativo (`ACTIVO` / `INACTIVO`).
- **Detalle de cada Tarjeta de Nodo**:
  - **Nombre**: Etiqueta descriptiva (ej: *Sector Norte - Palto 01*).
  - **Identificador DevEUI**: Código único de 16 caracteres hexadecimales asignado al hardware (ej: `A84041000181A001`).
  - **Parcela**: Nombre del lote o sector de cultivo.
  - **Estado Operativo**: Etiqueta en verde `ACTIVO` o en gris `INACTIVO`.
  - **Última Comunicación**: Indica el tiempo transcurrido (ej: *Hace 4 minutos* o *Hace 3 horas*).
- **Seleccionar Nodo**: Al tocar una tarjeta, el nodo queda seleccionado globalmente para las pantallas de **Monitoreo**, **Historial** y **Estadísticas**.

---

## 8. Pantalla de Monitoreo en Vivo (Telemetría de Sensores)

Muestra los datos más recientes capturados por los sensores del nodo seleccionado:

```
┌──────────────────────────────────────────────────────────┐
│ Monitoreo: Sector Norte - Palto 01                       │
│ Parcela: Sector-A │ Última Lectura: 17/11/2026 17:30     │
├──────────────────────────────────────────────────────────┤
│ ┌─────────────────────────┐  ┌─────────────────────────┐ │
│ │ 🌡️ Temperatura Aire    │  │ 💧 Humedad del Aire     │ │
│ │       23.5 °C           │  │         65.2 %          │ │
│ │ Estado: Óptimo          │  │ Estado: Confort         │ │
│ └─────────────────────────┘  └─────────────────────────┘ │
│ ┌─────────────────────────┐  ┌─────────────────────────┐ │
│ │ 🧪 Temp. Suelo (Term.)  │  │ 🌱 Humedad del Suelo    │ │
│ │       21.8 °C           │  │         48.5 %          │ │
│ │ En raíz de cultivo      │  │ Nivel de Riego Adecuado │ │
│ └─────────────────────────┘  └─────────────────────────┘ │
│ ┌─────────────────────────┐  ┌─────────────────────────┐ │
│ │ ⚗️ pH Agua de Riego     │  │ 🔋 Batería del Nodo     │ │
│ │        6.85             │  │        3.750 V          │ │
│ │ Ligeramente Ácido (Bien)│  │ Carga: ~85%             │ │
│ └─────────────────────────┘  └─────────────────────────┘ │
├──────────────────────────────────────────────────────────┤
│ CALIDAD DE RADIO LORAWAN                                 │
│ Potencia de Señal (RSSI): -85 dBm (Buena Cobertura)      │
│ Calidad de Ruido (SNR):   +8.5 dB (Sin Interferencias)   │
└──────────────────────────────────────────────────────────┘
```

- Cada tarjeta cuenta con un color distintivo para facilitar la lectura bajo luz solar directa en campo.
- Si un sensor físico está desconectado o dañado, la tarjeta indicará claramente `--` o *"Sensor no disponible"* en lugar de mostrar datos erróneos.

---

## 9. Pantalla de Historial de Mediciones

Permite auditar el comportamiento agronómico histórico y verificar la evolución temporal de cada variable:

1. **Selector de Rango de Fechas**: Tocar el ícono de calendario 📅 para escoger fecha inicial y fecha final.
2. **Tabla Cronológica de Registros**:
   - Cada fila detalla la hora exacta de la toma de muestra (`medido_en`), temperatura, humedad de aire, humedad de suelo y pH.
   - Paginación automática: Permite desplazarse hacia atrás para auditar lecturas de días o semanas anteriores.

---

## 10. Pantalla de Estadísticas y Análisis de Tendencias (FL Chart)

Proporciona analítica visual e instantánea calculada directamente por el motor de base de datos PostgreSQL:

```
┌──────────────────────────────────────────────────────────┐
│ ESTADÍSTICAS: Sector Norte - Palto 01                    │
│ Variable: [ Temp. Aire ] [ Humedad ] [ Suelo ] [ pH ]    │
├──────────────────────────────────────────────────────────┤
│ TENDENCIA TEMPORAL (ÚLTIMAS 24 HORAS)                    │
│  28°C ──┐                                                │
│         │      /\                                        │
│  21°C ──┼─/\──/  \────/\─────── Curva Suave (FL Chart)   │
│         │/  \/      \/  \                                │
│  14°C ──┴──────────────────────                          │
│        00:00  06:00  12:00  18:00                        │
├──────────────────────────────────────────────────────────┤
│ RESUMEN DEL PERÍODO AUDITADO                             │
│ ┌───────────────┐  ┌───────────────┐  ┌───────────────┐  │
│ │    MÍNIMO     │  │    MÁXIMO     │  │   PROMEDIO    │  │
│ │    14.5 °C    │  │    28.3 °C    │  │    21.2 °C    │  │
│ └───────────────┘  └───────────────┘  └───────────────┘  │
│ Muestras Procesadas: 96 lecturas                         │
└──────────────────────────────────────────────────────────┘
```

- **Interacción Táctil**: Al pulsar sobre cualquier punto de la curva, la gráfica despliega un tooltip con el valor exacto y la hora en que ocurrió la medición.
- **Selector de Variable**: Permite alternar instantáneamente entre Temperatura del Aire, Humedad Ambiental, Temperatura de Suelo, Humedad de Suelo y pH sin recargar la pantalla.

---

## 11. Rangos Agronómicos de Referencia

Para apoyar la toma de decisiones del personal de campo, se proporcionan los siguientes umbrales estándar de referencia:

| Variable | Rango Óptimo | Nivel de Advertencia | Nivel Crítico (Acción Requerida) |
| :--- | :---: | :---: | :--- |
| **Temperatura del Aire** | 18.0 a 28.0 °C | 12.0 - 17.9 °C / 28.1 - 34.0 °C | < 10 °C (Riesgo Helada) / > 35 °C (Estrés Térmico) |
| **Humedad del Aire** | 50.0 a 75.0 % | 40.0 - 49.9 % / 75.1 - 85.0 % | > 90 % (Proliferación de Hongos / Botrytis) |
| **Humedad del Suelo** | 40.0 a 65.0 % | 25.0 - 39.9 % (Riego Próximo) | < 20 % (Estrés Hídrico Severo) / > 85 % (Saturación/Asfixia) |
| **pH del Agua de Riego** | 6.0 a 6.8 pH | 5.5 - 5.9 / 6.9 - 7.5 pH | < 5.0 (Acidez Tóxica) / > 8.0 (Bloqueo de Nutrientes) |
| **Voltaje de Batería** | 3.70 a 4.20 V | 3.40 a 3.69 V | < 3.30 V (Reemplazar/Recargar Celda Inmediatamente) |

---

## 12. Resolución de Problemas Frecuentes en Campo

### 1. La insignia superior marca "Desconectado" en rojo
- **Comprobación 1**: Verificar que el Wi-Fi del teléfono esté encendido y conectado a la red local de la finca.
- **Comprobación 2**: Ir a Ajustes (⚙) en la app y pulsar "Probar Conexión". Si falla, confirmar que la IP ingresada coincide con la IP del servidor Ubuntu (ej: `192.168.1.100`).
- **Comprobación 3**: Verificar que el servidor Ubuntu y los contenedores estén corriendo ejecutando `./scripts/status.sh` en el servidor.

### 2. Un nodo aparece como "INACTIVO"
- El nodo no ha transmitido reportes en los últimos 60 minutos.
- **Causa más habitual**: Batería 18650 agotada en campo o el interruptor de encendido del nodo está en apagado.
- **Causa 2**: Obstrucción física o antena LoRa floja en la caja estanque del nodo.

### 3. Las gráficas aparecen vacías o dicen "Sin mediciones en el rango"
- Verificar que el rango de fechas seleccionado en el filtro incluya el período en que el nodo estuvo transmitiendo.
- Pulsar el botón de refrescar o seleccionar "Últimas 24 horas".

### 4. ¿Puedo usar la aplicación fuera del alcance de la red Wi-Fi?
- Al alejarse de la cobertura Wi-Fi del router de la finca, la aplicación pasará a estado *Desconectado*. Sin embargo, mantendrá en pantalla la última información consultada para permitir la revisión de notas técnicas en campo. Al regresar al área de cobertura, la reconexión es automática e instantánea.
