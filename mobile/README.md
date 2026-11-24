# AgriSmart Mobile - Aplicación Android IoT para Monitoreo Agroambiental
**Cliente Móvil 100% Offline para Redes LAN / Wi-Fi Local**

---

## 1. Visión General
Esta aplicación móvil desarrollada en **Flutter 3.x** permite a agrónomos, administradores y operadores de campo monitorear en tiempo real e históricamente las condiciones agroambientales (temperatura de aire y suelo, humedad ambiental, humedad de suelo, pH de agua de riego y calidad LoRaWAN) transmitidas por nodos ESP32 y gateways RAK7240CV2 hacia el servidor local FastAPI.

---

## 2. Requisitos Previos para Compilación
* **Flutter SDK**: `>= 3.10.0` (Dart `>= 3.0.0`)
* **Android Studio / Android SDK**: API Level 34 (Android 14) con soporte para Android 7.0+ (API 24+)
* **Java Development Kit (JDK)**: OpenJDK 17

---

## 3. Instrucciones Paso a Paso para Compilar el APK

### 3.1 Descarga de Dependencias (Máquina con Conexión)
Antes de llevar el código al entorno sin internet, descargue las dependencias ejecutando en la raíz de `mobile/`:
```bash
flutter pub get
```

### 3.2 Compilación del APK para Android (Release)
Para generar el archivo ejecutable optimizado `.apk` para instalar en tablets o teléfonos Android:
```bash
flutter build apk --release
```
El archivo compilado se generará en la ruta:
```text
build/app/outputs/flutter-apk/app-release.apk
```

### 3.3 Instalación en el Dispositivo Android
Transfiera el archivo `app-release.apk` a su teléfono o tablet Android mediante cable USB o tarjeta SD:
1. En el dispositivo Android, habilite la instalación desde orígenes desconocidos (*Ajustes -> Seguridad -> Fuentes desconocidas*).
2. Abra el instalador `.apk` y complete la instalación.
3. Conéctese a la red Wi-Fi local de la finca o parcela (la misma red donde está el servidor Ubuntu).

---

## 4. Configuración Inicial de Conexión en la App

1. Abra la aplicación **AgriSmart IoT**.
2. Toque el ícono de **Configuración** (engranaje) o la insignia de estado en la barra superior.
3. Ingrese la dirección IP del servidor Ubuntu (ejemplo: `192.168.1.100`) y el puerto (por defecto `8000`).
4. Presione **Guardar y Probar Conexión**.
5. La insignia cambiará a color verde: `En línea (XX ms)`.

> [!IMPORTANT]
> **Conectividad en Wi-Fi sin Salida a Internet**:  
> Algunos dispositivos Android advierten "Esta red Wi-Fi no tiene acceso a Internet". Asegúrese de seleccionar la opción **"Mantener conexión siempre a esta red"** en el diálogo del sistema operativo para evitar que Android desconecte el Wi-Fi automáticamente.
