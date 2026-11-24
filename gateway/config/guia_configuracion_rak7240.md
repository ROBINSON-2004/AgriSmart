# Manual de Integración y Configuración: Gateway RAK7240CV2, LoRaWAN y FastAPI
**Guía Técnica para Conectividad Offline de Nodos ESP32 en Ecuador**

---

## 1. Análisis del Gateway RAK WisGate Edge Prime RAK7240CV2

### 1.1 Hardware y Arquitectura
El **RAK7240CV2** es un gateway LoRaWAN industrial para exteriores (grado de protección IP67) equipado con:
* Procesador MIPS MediaTek MT7628 con Linux OpenWrt.
* Módulo concentrador Semtech SX1302 / SX1303 de 8 o 16 canales concurrentes.
* Módem celular Quectel LTE Cat 4 (variante "C") e interfaz Ethernet 10/100 Mbps con soporte PoE (802.3af/at).
* Antenas externas de alta ganancia (fibra de vidrio) para despliegues agrícolas de largo alcance (> 10 km en línea de vista).

### 1.2 Soporte de Firmware: WisGateOS 1.x vs WisGateOS 2.x
El gateway puede contar con dos generaciones de firmware según el lote de fabricación y actualizaciones:

| Característica | WisGateOS 1.x (Legacy) | WisGateOS 2.x (Recomendado) |
| :--- | :--- | :--- |
| **Base del Sistema** | OpenWrt 18.06 / 19.07 | OpenWrt 21.02 |
| **Motor LoRaWAN Local** | ChirpStack v3 / LoRa Server | ChirpStack v4 Engine |
| **Soporte Built-in Network Server** | Sí (100% Autónomo y Offline) | Sí (100% Autónomo y Offline) |
| **Integración HTTP Webhook** | Application -> Integrations -> HTTP | LoRa Network -> Applications -> Integrations -> HTTP |
| **Cabeceras HTTP Personalizadas** | Soporte vía pares clave-valor | Soporte nativo de `Headers` |
| **Firma del Decoder JS** | `function Decode(fPort, bytes, variables)` | `function decodeUplink(input)` |

> [!NOTE]
> **Compatibilidad Garantizada**: El decodificador desarrollado en [agrismart_decoder.js](file:///home/robinson/Documentos/AgriSmart/gateway/payload_decoders/agrismart_decoder.js) incluye ambas funciones (`decodeUplink` y `Decode`), por lo que opera sin modificaciones en cualquier versión de firmware del RAK7240CV2.

---

## 2. Análisis Regional de Frecuencia: Ecuador (Normativa ARCOTEL)

### 2.1 Marco Regulatorio Ecuatoriano
En Ecuador, el uso del espectro radioeléctrico está regulado por la **ARCOTEL** (*Agencia de Regulación y Control de las Telecomunicaciones*) bajo el **Plan Nacional de Frecuencias** (Resolución 04-03-ARCOTEL-2020 y anexos para sistemas de radiocomunicación de baja potencia y espectro ensanchado):
* La banda libre ISM aplicable es **902 a 928 MHz**.
* Potencia máxima radiada aparente (PIRE): 1 Vatio (30 dBm) con salto de frecuencia o modulación digital de espectro ensanchado.

### 2.2 Comparativa Técnica: AU915 vs US915 para AgriSmart

```
Banda 902 MHz ──────────────────────────────────────────────────────── 928 MHz
US915 Uplinks: [ 902.3 ─── 914.9 MHz ]    Downlinks: [ 923.3 ─── 927.5 MHz ]
AU915 Uplinks:    (Separado de 900 MHz)   [ 915.2 ─── 927.8 MHz ] Downlinks: [ 923.3 ─── 927.5 ]
```

| Parámetro Técnico | Plan US915 (Sub-band 2) | Plan AU915 (Sub-band 2) | Impacto en AgriSmart IoT |
| :--- | :--- | :--- | :--- |
| **Canales de Subida** | 903.9 a 905.3 MHz (CH 8-15) | 916.8 a 918.2 MHz (CH 8-15) | Ambos dentro de la banda 902-928 MHz autorizada por ARCOTEL. |
| **Tamaño Máximo en DR0 (SF10 vs SF12)** | **11 bytes** (LoRaWAN 1.0.2 / 1.0.3) | **51 bytes** (DR0 a DR5) | **Crítico**: En US915, un payload de 12 bytes no entra en DR0 (requiere DR1/SF9 o superior). En AU915 entra holgadamente en todas las tasas de datos. |
| **Convivencia Radioeléctrica** | Cercano al límite inferior (902 MHz), donde algunos enlaces fijos o celulares pueden generar ruido. | La subida opera en 915-928 MHz, zona óptima y limpia en zonas agrícolas ecuatorianas. | Menor piso de ruido (*Noise Floor*) y mejor relación señal/ruido (SNR) en AU915. |
| **Disponibilidad de Módulos ESP32** | Soportado en módulos SX1262 / SX1276 (915 MHz). | Idéntico hardware; se define por software en la pila LoRaWAN. | Misma compatibilidad de hardware. |

### 2.3 Decisión y Configuración Recomendada
* **Configuración Principal Recomendada**: **AU915 Sub-band 2 (FSB2 - Canales 8 al 15)**. Permite que el nodo transmita los 12 bytes completos a máxima cobertura (DR0 / SF12) en parcelas distantes.
* **Alternativa Compatible (US915 FSB2)**: Si el gateway ya tiene cargado un plan US915 de fábrica, se debe configurar el ESP32 para operar entre DR1 (SF9) y DR4 (SF7), donde el tamaño máximo permitido es de 53 a 222 bytes.

---

## 3. Especificación del Payload Binario y Decodificador JavaScript

### 3.1 Estructura Binaria del Paquete (12 Bytes)
El nodo ESP32 empaqueta todas las lecturas en 12 bytes (*Big-Endian*):

| Offset | Longitud | Variable | Tipo de Dato | Escala / Resolución | Rango Válido | Centinela Error |
| :---: | :---: | :--- | :---: | :---: | :---: | :---: |
| **0 - 1** | 2 bytes | Temperatura Ambiente | `int16_t` | `/ 100.0` (0.01 °C) | -40.00 a +85.00 °C | `0x7FFF` |
| **2 - 3** | 2 bytes | Humedad Ambiente | `uint16_t` | `/ 100.0` (0.01 %) | 0.00 a 100.00 % | `0xFFFF` |
| **4 - 5** | 2 bytes | Temp. Termopar / Suelo | `int16_t` | `/ 10.0` (0.1 °C) | -50.0 a +400.0 °C | `0x7FFF` |
| **6 - 7** | 2 bytes | Humedad de Suelo | `uint16_t` | `/ 100.0` (0.01 %) | 0.00 a 100.00 % | `0xFFFF` |
| **8 - 9** | 2 bytes | pH de Agua / Riego | `uint16_t` | `/ 100.0` (0.01) | 0.00 a 14.00 | `0xFFFF` |
| **10 - 11**| 2 bytes | Voltaje de Batería | `uint16_t` | `/ 1000.0` (mV a V) | 0.00 a 5.00 V | `0xFFFF` |

> [!IMPORTANT]
> **Metadatos de Calidad RF (RSSI y SNR)**:  
> El ESP32 **no debe transmitir el RSSI ni el SNR en el payload**. Estos valores son medidos físicamente por el concentrador SX1302 del gateway al recibir la señal de radio en el aire y son inyectados automáticamente en el JSON del webhook dentro del arreglo `rxInfo`.

### 3.2 Ejemplo de Decodificación Paso a Paso
* **Payload Hexadecimal Recibido**: `0992197800D70D9802AD0EEC`
  * `0x0992` = 2450 $\rightarrow$ $2450 / 100 = \mathbf{24.50\ ^{\circ}\text{C}}$
  * `0x1978` = 6520 $\rightarrow$ $6520 / 100 = \mathbf{65.20\ \%}$
  * `0x00D7` = 215 $\rightarrow$ $215 / 10 = \mathbf{21.5\ ^{\circ}\text{C}}$
  * `0x0D98` = 3480 $\rightarrow$ $3480 / 100 = \mathbf{34.80\ \%}$
  * `0x02AD` = 685 $\rightarrow$ $685 / 100 = \mathbf{6.85}$
  * `0x0EEC` = 3820 $\rightarrow$ $3820 / 1000 = \mathbf{3.82\ \text{V}}$

---

## 4. Procedimiento de Configuración en el RAK7240CV2 (Paso a Paso)

### Paso 1: Configurar el Modo de Operación LoRaWAN
1. Ingrese a la interfaz web de WisGateOS: `http://192.168.1.50` (o la IP asignada en su LAN).
2. Navegue a **LoRa Network** $\rightarrow$ **Mode Configuration**.
3. Seleccione el modo **Built-in Network Server** (Servidor de Red Integrado).
4. En **Channel Plan**, seleccione **AU915** (o **US915**) con **Sub-band 2 (Channels 8-15)**.
5. Guarde y aplique los cambios.

### Paso 2: Crear el Perfil de Dispositivo (Device Profile)
1. Navegue a **LoRa Network** $\rightarrow$ **Device Profiles** $\rightarrow$ **Add Device Profile**.
2. Parámetros:
   * **Profile Name**: `AgriSmart-ESP32-Profile`
   * **LoRaWAN MAC Version**: `1.0.3`
   * **Regional Parameters Revision**: `RP002-1.0.3` (o `B`)
   * **LoRaWAN Regional Plan**: `AU915` (o `US915`)
   * **Max EIRP**: `30 dBm`
   * **Supports Class B / Class C**: Desmarcado (Solo Clase A).

### Paso 3: Crear la Aplicación y Cargar el Decoder JavaScript
1. Navegue a **LoRa Network** $\rightarrow$ **Applications** $\rightarrow$ **Add Application**.
2. Nombre: `AgriSmart-Agroambiental`.
3. Diríjase a la pestaña **Payload Codec**:
   * **Codec Type**: `Custom JavaScript Codec`
   * Pegue el código íntegro de [agrismart_decoder.js](file:///home/robinson/Documentos/AgriSmart/gateway/payload_decoders/agrismart_decoder.js).
   * Guarde la aplicación.

### Paso 4: Configurar la Integración HTTP Webhook
1. Dentro de la aplicación `AgriSmart-Agroambiental`, acceda a la pestaña **Integrations**.
2. Seleccione **HTTP Integration** $\rightarrow$ **Add / Edit**.
3. Parámetros de conexión:
   * **Payload Type**: `JSON`
   * **Uplink Data URL**: `http://192.168.1.100:8000/api/v1/ingesta` *(Sustituya por la IP de su servidor Ubuntu)*.
   * **HTTP Method**: `POST`
   * **Headers**:
     * Key: `X-Gateway-Token`
     * Value: `AgriSmart_Gateway_Secret_2026`
   * **Event Endpoints**: Marque únicamente **Uplink Data** (desmarque join, status y ack para optimizar la red).
4. Guarde y active la integración.

### Paso 5: Registrar los Nodos ESP32 (OTAA)
1. En la aplicación, navegue a **Devices** $\rightarrow$ **Add Device**.
2. Parámetros de aprovisionamiento:
   * **Device Name**: `ESP32-Lote-1-Norte`
   * **Device EUI**: `A8404100E2B80002` (16 caracteres hexadecimales).
   * **Device Profile**: `AgriSmart-ESP32-Profile`
   * **JoinEUI / AppEUI**: `0000000000000000` (o el EUI asignado al despliegue).
   * **Application Key (AppKey)**: Clave criptográfica de 32 caracteres hex (128 bits).

---

## 5. Prácticas de Seguridad Criptográfica

1. **Protección del AppKey**:
   * El `AppKey` es el secreto raíz a partir del cual se derivan las claves de sesión `AppSKey` y `NwkSKey` durante el proceso de unión OTAA (*Over-The-Air Activation*).
   * **Regla estricta**: El `AppKey` nunca debe ser expuesto en repositorios Git públicos, documentación de usuario ni en el código fuente de la aplicación móvil Flutter.
2. **Autenticación en Red Local**:
   * El webhook HTTP está protegido mediante la cabecera `X-Gateway-Token`, evitando que equipos no autorizados conectados a la LAN Wi-Fi puedan inyectar mediciones falsas en FastAPI.
