# Manual de Usuario - Aplicación Móvil AgriSmart IoT
## Guía de Instalación, Configuración y Operación en Campo (Red LAN Offline)

**Aplicación**: AgriSmart IoT para Android  
**Versión**: 1.0.0 (Release de Producción)  
**Archivo Instalador**: `release/apk/agrismart-release-v1.0.0.apk` (51 MB)  
**Dirigido a**: Administradores de Finca, Técnicos Agrícolas y Operadores de Campo

---

## 1. Introducción y Requisitos Previos

La aplicación móvil **AgriSmart IoT** permite monitorear variables agroambientales (temperatura ambiente, humedad del aire, temperatura de suelo, humedad del suelo, pH del agua de riego y nivel de batería) provenientes de nodos LoRaWAN instalados en las parcelas agrícolas.

### Requisitos del Dispositivo
- Teléfono o tablet Android versión **8.0 (Oreo) o superior** (Android 8 a 15).
- Memoria RAM: Mínimo 2 GB.
- Espacio libre de almacenamiento: Mínimo 150 MB.
- Conectividad Wi-Fi para enlazar con el router local de la finca.
- **Importante**: La aplicación y la red local funcionan **100% sin acceso a Internet**.

---

## 2. Instalación de la Aplicación Móvil (Paso a Paso)

Dado que el entorno no dispone de conexión a Internet ni acceso a Google Play Store, la aplicación se transfiere e instala directamente mediante archivo APK:

### Paso 1: Transferencia del Archivo APK
1. Conectar una memoria USB o el cable USB del dispositivo Android a la computadora donde se encuentra el proyecto AgriSmart.
2. Copiar el archivo:
   `release/apk/agrismart-release-v1.0.0.apk`
   a la carpeta **Descargas** (Downloads) o memoria interna del dispositivo Android.

### Paso 2: Habilitar Orígenes Desconocidos en Android
1. En el dispositivo Android, abrir **Ajustes** $\rightarrow$ **Seguridad y Privacidad** (o *Aplicaciones*).
2. Seleccionar **Instalar aplicaciones desconocidas** (o *Orígenes desconocidos*).
3. Habilitar el permiso para el administrador de archivos utilizado (por ejemplo, *Archivos*, *Files de Google* o *Mis Archivos*).

### Paso 3: Instalación
1. Abrir el administrador de archivos en el teléfono o tablet.
2. Navegar a la carpeta donde se copió `agrismart-release-v1.0.0.apk`.
3. Tocar el archivo y seleccionar **Instalar**.
4. Si el sistema muestra una advertencia de seguridad indicando que la app no proviene de Google Play, presionar **Instalar de todas formas**.
5. Al finalizar, presionar **Abrir**.

---

## 3. Conexión Inicial con el Servidor Local

Al abrir la aplicación por primera vez, el sistema intentará conectarse a la dirección IP predeterminada (`http://192.168.1.100:8000`). Para enlazar con el servidor de la finca:

```
[ PASO 1: Conectar a Wi-Fi de la Finca ]
  - En Ajustes de Android, conectarse a la red Wi-Fi local (ej: "AgriSmart_LAN").
  - Si Android muestra la notificación "Red Wi-Fi sin acceso a Internet",
    seleccionar: "Mantener conexión siempre".

[ PASO 2: Ingresar a la Pantalla de Configuración ]
  - En la aplicación, presionar el ícono de engrane (⚙) en la esquina superior derecha
    o seleccionar la pestaña "Ajustes" en el menú inferior.

[ PASO 3: Parametrizar Dirección del Servidor ]
  - Dirección IP del Servidor: Ingresar la IP local asignada al Ubuntu Server
    (ejemplo: 192.168.1.50).
  - Puerto HTTP: Mantener 8000 (puerto estándar de AgriSmart Backend).

[ PASO 4: Probar y Guardar ]
  - Presionar el botón "PROBAR CONEXIÓN".
  - El sistema realizará un ping HTTP al servidor. Si el enlace es correcto,
    mostrará: "Conexión exitosa (Latencia: 24 ms)".
  - Presionar "GUARDAR CONFIGURACIÓN".
```

> **Nota**: La configuración se almacena en la memoria del dispositivo y se mantendrá guardada incluso si el teléfono se apaga o reinicia.

---

## 4. Guía de Uso de los Módulos de la Aplicación

La aplicación se organiza en una barra de navegación inferior con acceso directo a 5 vistas principales:

### 1. Pantalla de Inicio (Dashboard General)
- **Tarjeta de Conectividad**: Muestra el estado del enlace con el servidor local (*En línea* con indicador verde o *Desconectado* con indicador rojo).
- **Contadores de Nodos**:
  - **Total de Nodos**: Cantidad de dispositivos registrados en la plataforma.
  - **Nodos Activos**: Dispositivos con comunicación reciente dentro de la ventana esperada.
  - **Nodos Inactivos**: Dispositivos que no han emitido reportes en el tiempo configurado (alerta de batería baja o daño físico).
- **Resumen Agroambiental**: Tarjetas rápidas con el promedio actual de temperatura, humedad ambiental, humedad de suelo y pH en toda la plantación.

### 2. Pantalla de Nodos (Listado de Parcelas)
- Presenta la lista detallada de todos los nodos de monitoreo.
- Cada tarjeta de nodo indica:
  - **Nombre del Nodo**: Etiqueta descriptiva (ej: *Nodo Parcela Norte - Aguacate*).
  - **DevEUI**: Identificador único LoRaWAN de 16 caracteres hexadecimales.
  - **Parcela**: Sector o lote agrícola asignado.
  - **Estado Operativo**: Etiqueta `ACTIVO` (verde) o `INACTIVO` (gris).
  - **Última Comunicación**: Tiempo transcurrido desde el último reporte recibido.
- Al tocar un nodo, la aplicación lo selecciona como nodo activo para las vistas de Monitoreo, Historial y Estadísticas.

### 3. Pantalla de Monitoreo (Telemetría en Tiempo Real)
Visualiza las 7 variables clave recibidas en el último reporte del nodo seleccionado:

| Métrica | Ícono | Unidad | Rango de Referencia Típico |
| :--- | :---: | :---: | :--- |
| **Temperatura Ambiente** | 🌡️ | °C | 15.0 °C a 32.0 °C |
| **Humedad Ambiental** | 💧 | % | 45.0 % a 85.0 % |
| **Temperatura de Suelo (Termopar)** | 🧪 | °C | 18.0 °C a 26.0 °C |
| **Humedad del Suelo** | 🌱 | % | 30.0 % a 60.0 % (según cultivo) |
| **pH del Agua / Solución** | ⚗️ | pH | 5.5 a 7.0 (Óptimo neutro/ligeramente ácido) |
| **Calidad de Radio LoRaWAN** | 📶 | dBm / dB | RSSI > -110 dBm, SNR > 0 dB |
| **Batería del Nodo** | 🔋 | V | 3.6 V a 4.2 V (Batería Li-ion / 18650) |

- **Deslizar para actualizar (Pull-to-refresh)**: Deslizar hacia abajo en la pantalla para forzar la consulta de los datos más recientes.

### 4. Pantalla de Historial
- Permite auditar el registro cronológico de mediciones para analizar el comportamiento agronómico a lo largo del tiempo.
- **Filtro por Fechas**: Presionar el botón de calendario para seleccionar fecha de inicio y fecha de fin.
- **Detalle de Fila**: Muestra la fecha/hora exacta en que el sensor tomó la medición (`medido_en`), valores de las variables y calidad de señal.

### 5. Pantalla de Estadísticas (Curvas y Gráficas Interactivas)
- Selector de variable para graficar: Temperatura Ambiente, Humedad, Humedad de Suelo, Termopar o pH.
- **Gráfica Temporal (FL Chart)**: Curva suave con gradiente interactivo que muestra las tendencias del cultivo. Tocar cualquier punto para ver el valor y la hora exacta.
- **Tarjetas de Agregación**:
  - **Valor Mínimo**: Registro más bajo en el período.
  - **Valor Máximo**: Pico más alto registrado.
  - **Promedio**: Media aritmética calculada por la base de datos.
  - **Muestras**: Cantidad de lecturas procesadas.

---

## 5. Preguntas Frecuentes y Resolución de Problemas

### 1. La aplicación dice "Desconectado" y no muestra datos
- **Causa 1**: El dispositivo no está conectado a la red Wi-Fi de la finca.
  - *Solución*: Abrir Ajustes de Wi-Fi en Android y conectarse a la red local correspondiente.
- **Causa 2**: La IP configurada en la app no coincide con la IP del servidor.
  - *Solución*: Ir a Configuración (⚙) en la app, verificar la IP del servidor Ubuntu y presionar "PROBAR CONEXIÓN".
- **Causa 3**: El servidor Ubuntu o los contenedores Docker están detenidos.
  - *Solución*: En la consola del servidor, verificar ejecutando `./scripts/status.sh`. Si están caídos, iniciar con `./scripts/start.sh`.

### 2. Un nodo aparece como "INACTIVO" o con comunicación antigua
- **Causa 1**: La batería del nodo ESP32 se agotó en campo (voltaje < 3.3 V).
  - *Solución*: Reemplazar o recargar la celda 18650 del nodo sensor.
- **Causa 2**: El nodo se encuentra fuera de cobertura LoRaWAN o una estructura metálica bloquea la señal.
  - *Solución*: Reubicar la antena del nodo o elevar la antena del gateway RAK7240CV2.
- **Causa 3**: Sensor desconectado (muestra valores nulos o 0x7FFF / 0xFFFF).
  - *Solución*: Revisar el cableado del termopar o sonda de suelo en la caja estanca del nodo.

### 3. ¿La aplicación consume datos móviles de mi plan celular?
- **No**. La aplicación funciona exclusivamente a través de la red local Wi-Fi local de la finca. No realiza ninguna llamada a servidores de Internet, no contiene anuncios ni recopila datos externos.
