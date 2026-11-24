# 🌾 MANUAL DE USO Y PUESTA EN MARCHA DE AGRISMART IOT
## Guía ilustrada paso a paso para personas sin conocimientos de programación ni informática avanzada

---

> **¿Para quién es este manual?**  
> Este documento fue redactado especialmente para **administradores de finca, ingenieros agrónomos, técnicos agrícolas, mayordomos y operarios de campo**. No necesitas saber programar, ni escribir código, ni ser un experto en computación para instalar, encender, usar y cuidar todo el sistema AgriSmart.

---

## 📑 ÍNDICE DE CONTENIDOS

1. [¿Qué es AgriSmart y cómo funciona todo el sistema?](#1-qué-es-agrismart-y-cómo-funciona-todo-el-sistema)
2. [Las Herramientas del Sistema explicadas con palabras sencillas](#2-las-herramientas-del-sistema-explicadas-con-palabras-sencillas)
3. [Equipos físicos (Hardware) necesarios en la finca](#3-equipos-físicos-hardware-necesarios-en-la-finca)
4. [Paso a Paso: Cómo poner a funcionar el sistema en el Servidor (Computador Central)](#4-paso-a-paso-cómo-poner-a-funcionar-el-sistema-en-el-servidor-computador-central)
5. [Cómo instalar y usar la Aplicación en los Celulares Android](#5-cómo-instalar-y-usar-la-aplicación-en-los-celulares-android)
6. [Cómo ingresar al Panel de Control Web desde cualquier computadora](#6-cómo-ingresar-al-panel-de-control-web-desde-cualquier-computadora)
7. [Tareas de Mantenimiento Diario: Encender, Apagar y Copias de Respaldo](#7-tareas-de-mantenimiento-diario-encender-apagar-y-copias-de-respaldo)
8. [Guía rápida de solución de problemas ("¿Qué hago si...?")](#8-guía-rápida-de-solución-de-problemas-qué-hago-si)

---

## 1. ¿Qué es AgriSmart y cómo funciona todo el sistema?

**AgriSmart** es una estación tecnológica inteligente para el campo. Su misión es medir de forma automática y constante la salud de tus cultivos y del suelo (humedad de la tierra, temperatura ambiental, temperatura del abono o compostaje, acidez/pH del agua y nivel de batería de los equipos).

Lo más importante: **funciona 100% desconectado de Internet (Air-Gapped)**. No necesitas contratar planes de datos de celular, ni señal satelital, ni servicios en la nube. Todo el sistema vive físicamente dentro de tu finca.

### El viaje de los datos (Paso a paso de cómo viaja la información):

```
┌─────────────────┐       Ondas de Radio LoRa      ┌─────────────────────────┐
│ 1. SENSORES     │  ─────────────────────────►   │ 2. ANTENA GATEWAY       │
│ En la tierra    │   (Hasta 3 a 10 km de alcance) │ En el techo o torre     │
└─────────────────┘                                └────────────┬────────────┘
                                                                │ Cable de red
                                                                ▼
┌─────────────────┐       Señal Wi-Fi local        ┌─────────────────────────┐
│ 4. CELULARES    │  ◄───────────────────────────  │ 3. COMPUTADOR SERVIDOR  │
│ Del agrónomo    │     (Sin gastar internet)      │ El cerebro con los datos│
└─────────────────┘                                └─────────────────────────┘
```

1. **Los Sensores (en las parcelas)**: Tienen sondas clavadas en la tierra y sensores en el aire. Cada 15 minutos despiertan, miden los valores y los transmiten por el aire usando ondas de radio.
2. **La Antena Concentradora (Gateway en el techo)**: Recibe las ondas de radio de todas las parcelas a varios kilómetros a la redonda y las pasa a un cable de red común.
3. **El Servidor Central (Computador en la oficina de la finca)**: Recibe los datos del cable, los organiza, los guarda en un archivo histórico permanente y calcula si hay alertas (por ejemplo, si el suelo está muy seco).
4. **Los Celulares y Tablets de los operadores**: Se conectan a la red Wi-Fi de la casa o campamento y muestran en pantalla gráficos bonitos con colores verde, amarillo o rojo.

---

## 2. Las Herramientas del Sistema explicadas con palabras sencillas

En el mundo de la informática se usan muchas palabras en inglés. Aquí te explicamos qué significa cada una usando comparaciones de la vida real:

| Nombre Técnico | ¿Qué es en palabras sencillas? | Analogía del mundo real |
| :--- | :--- | :--- |
| **Linux / Ubuntu** | El sistema operativo del computador del servidor (como Windows o Android, pero más estable para no apagarse nunca). | Es los cimientos y el motor del tractor. |
| **Docker** | Un programa que empaqueta aplicaciones completas dentro de "cajas virtuales" selladas para que funcionen igual en cualquier computador. | Es como un contenedor marítimo: viene todo empacado de fábrica y listo para usarse sin tener que armar nada pieza por pieza. |
| **Docker Compose** | El director de orquesta que enciende todas las cajas virtuales al mismo tiempo en el orden correcto. | El interruptor maestro de la planta eléctrica. |
| **PostgreSQL** | El motor de Base de Datos. Es el lugar digital donde se guardan de forma segura todas las lecturas de los últimos meses y años. | Un archivero de metal gigante con carpetas clasificadas por fecha, hora y parcela. |
| **FastAPI (Backend)** | El cerebro y mensajero del sistema. Recibe las lecturas de la antena, las valida, las guarda en el archivero y se las envía al celular cuando éste las pide. | La secretaria ejecutiva de la oficina central. |
| **LoRaWAN** | Tecnología de radiofrecuencia de larguísimo alcance y bajísimo consumo de batería. | Como los radios walkie-talkie de largo alcance que usan los vigilantes, pero transmitiendo números en vez de voz. |
| **Gateway LoRa (RAK7240)** | Una antena receptora especial instalada en el exterior que escucha a los sensores del campo. | La antena repetidora de radio de la finca. |
| **Flutter (App Móvil / APK)** | La aplicación que instalas en los teléfonos Android para ver los gráficos, mapas y alertas. | La libreta digital interactiva del agrónomo. |

---

## 3. Equipos físicos (Hardware) necesarios en la finca

Para tener todo el sistema funcionando necesitas:

1. **Un Computador para el Servidor**:
   - Puede ser un computador de escritorio o un portátil que se quede fijo en la oficina o campamento.
   - Debe tener instalado **Ubuntu Linux** (versión 22.04 o 24.04 recomendada).
   - Memoria RAM: Al menos 4 GB (ideal 8 GB).
   - Espacio en disco: Al menos 20 GB libres.
   - **Recomendación de oro**: Conéctalo a una pequeña **UPS (batería de respaldo)** para que si se corta la luz de la finca, el computador no se apague bruscamente.
2. **Un Router Wi-Fi doméstico estándar**:
   - Sirve cualquier router (TP-Link, D-Link, Huawei, etc.).
   - **No necesita tener cable de internet**. Solo lo usamos para crear una red Wi-Fi local que una los celulares, la antena y el computador.
3. **La Antena Gateway LoRaWAN (ejemplo: RAK7240)**:
   - Instalada en un poste o techo alto, conectada con un cable de red (Ethernet) directo al router.
4. **Nodos Sensores en Campo**:
   - Cajas herméticas con su panel solar o batería y sus sondas enterradas en las parcelas.
5. **Teléfonos o Tablets Android**:
   - Cualquier celular con Android 8 en adelante (no requiere chip SIM ni saldo).
6. **Una Memoria USB (Pendrive)**:
   - De al menos 8 GB para pasar los instaladores y guardar copias de seguridad de los datos.

---

## 4. Paso a Paso: Cómo poner a funcionar el sistema en el Servidor

"Subir a un servidor" significa copiar el programa al computador de la oficina y dejarlo encendido trabajando. Sigue estos 4 pasos:

### Paso 4.1: Copiar la carpeta del proyecto al servidor
1. En tu memoria USB debes tener la carpeta completa llamada `AgriSmart`.
2. Conecta la memoria USB al computador del servidor con Ubuntu.
3. Abre el explorador de archivos y copia la carpeta `AgriSmart` dentro de tu carpeta personal (por ejemplo en `/home/usuario/Documentos/` o en el Escritorio).

---

### Paso 4.2: Conectar el computador a la red de la finca
1. Conecta el computador mediante cable de red o por Wi-Fi al Router de la finca.
2. Necesitas saber cuál es la **Dirección IP** de tu computador (es como el número telefónico interno de la máquina).
3. Para averiguarlo:
   - Haz clic en el ícono de red en la esquina superior derecha de la pantalla de Ubuntu, selecciona **Configuración de red** y mira el número donde dice **Dirección IPv4** (suele ser algo como `192.168.1.100` o `192.168.0.50`).
   - *Anota este número en un papel*, porque lo usarás en los celulares.

---

### Paso 4.3: Abrir la Terminal (La ventana de órdenes)
No te asustes con la terminal; solo copiaremos y pegaremos órdenes ya preparadas que hacen todo el trabajo por ti.

1. Presiona en el teclado las teclas: `Ctrl` + `Alt` + `T` al mismo tiempo. Se abrirá una ventana negra o morada llamada **Terminal**.
2. Escribe lo siguiente para entrar a la carpeta de AgriSmart y presiona la tecla `Enter`:
   ```bash
   cd ~/Documentos/AgriSmart
   ```
   *(Si guardaste la carpeta en otra ubicación, cambia la ruta por la correspondiente).*

---

### Paso 4.4: Encender el sistema con un solo comando
Dentro de la carpeta `AgriSmart`, hemos creado un asistente automático que enciende todo sin que tengas que programar nada.

1. En la terminal escribe:
   ```bash
   ./scripts/start.sh
   ```
   y presiona `Enter`.

2. Verás en la pantalla mensajes que avanzan mostrando puntitos (`......`).
3. Al cabo de unos 15 a 30 segundos, aparecerá un mensaje en letras verdes que dice:
   ```text
   ======================================================================
   [✓] Todos los servicios se encuentran en estado HEALTHY.
   [✓] API disponible en: http://localhost:8000
   [✓] PostgreSQL escuchando en el puerto 5432
   ======================================================================
   ```
¡Listo! El servidor ya está encendido, guardando datos y esperando las conexiones de los teléfonos.

> **¿Cómo comprobar en cualquier momento si todo sigue bien?**  
> En la misma terminal puedes escribir:
> ```bash
> ./scripts/status.sh
> ```
> Te mostrará una tabla con el estado de la memoria, el procesador y una confirmación de que la base de datos está saludable.

---

## 5. Cómo instalar y usar la Aplicación en los Celulares Android

Para ver los datos en la palma de tu mano mientras caminas por la finca:

### Paso 5.1: Pasar el instalador (.APK) al celular
1. En la carpeta de AgriSmart del computador, entra a:
   `AgriSmart/release/apk/`
2. Allí encontrarás un archivo llamado:
   `agrismart-latest.apk` (o `agrismart-release-v1.2.0.apk`).
3. Cópialo a una memoria USB con adaptador para celular, o conecta el celular al computador mediante cable USB y copia ese archivo a la carpeta **Descargas** (*Downloads*) del teléfono.

---

### Paso 5.2: Instalar la aplicación en el celular
1. En el teléfono, abre la aplicación **Mis Archivos** o **Gestor de Archivos**.
2. Busca el archivo `agrismart-latest.apk` y tócalo para instalarlo.
3. Si el teléfono te muestra un aviso de seguridad diciendo: *"Por seguridad, su teléfono no tiene permitido instalar apps desconocidas de esta fuente"*:
   - Toca en **Ajustes** o **Configuración**.
   - Activa la casilla **Permitir desde esta fuente**.
   - Vuelve atrás y presiona **Instalar**.
4. Al finalizar la instalación, pulsa **Abrir**. Verás el ícono de una hojita verde con el nombre **AgriSmart**.

---

### Paso 5.3: Conectar el celular a la red y configurar el Servidor
1. En el celular, abre los Ajustes de Wi-Fi y conéctate a la red Wi-Fi del router de la finca. *(Recuerda: no importa que diga "Conectado sin internet", eso es normal y correcto)*.
2. Abre la app **AgriSmart**.
3. La primera vez, la app te pedirá la dirección del servidor (o puedes tocar el ícono de engranaje ⚙️ de Configuración arriba a la derecha).
4. En la casilla que dice **URL del Servidor**, escribe:
   ```text
   http://192.168.1.100:8000
   ```
   *(Reemplaza `192.168.1.100` por el número de IP real de tu computador central que anotaste en el Paso 4.2)*.
5. Toca en **Guardar y Probar Conexión**.
6. En la parte superior de la pantalla verás un punto verde con el texto: **EN LÍNEA (LOCAL)**.

---

### Paso 5.4: Cómo usar las pantallas de la App

* **Pantalla de Inicio (Resumen)**:
  - Muestra un vistazo rápido: cuántas parcelas están conectadas, el promedio de humedad del suelo de la finca y si hay alguna alerta urgente.
* **Pantalla de Parcelas (Nodos)**:
  - Muestra cada sector de la finca (ejemplo: *Sector Aguacate*, *Sector Tomate Invernadero*, *Pila de Compostaje 1*).
  - Al tocar una parcela, ves sus lecturas exactas:
    - 💧 **Humedad de Suelo**: Lo ideal para la mayoría de cultivos es entre 40% y 70%. Si baja de 20%, el recuadro se pondrá naranja indicando que se debe regar.
    - 🌡️ **Temperatura de Suelo y Ambiente**: Muestra los grados Celsius actuales.
    - 🧪 **pH del Agua / Fertirriego**: Muestra la acidez. Rango ideal entre 5.5 y 6.8.
    - 🔋 **Batería del Sensor**: Muestra el voltaje (4.2V es 100% llena; si baja de 3.4V te avisará que requiere recarga).
* **Pantalla de Gráficos e Historial**:
  - Te permite ver una gráfica de cómo se comportó la humedad en las últimas 24 horas o en la última semana, para saber si el riego fue uniforme o si la tierra se secó demasiado rápido a mediodía.

---

## 6. Cómo ingresar al Panel de Control Web desde cualquier computadora

Si estás en la oficina o en otra laptop conectada a la misma red Wi-Fi, no necesitas instalar nada para ver los datos:

1. Abre cualquier navegador de internet (Google Chrome, Mozilla Firefox o Microsoft Edge).
2. En la barra superior donde se escriben las páginas web, escribe:
   ```text
   http://192.168.1.100:8000/admin
   ```
   *(Usa la IP de tu computador servidor)*.
3. Presiona `Enter`.
4. Aparecerá el **Panel Administrativo de AgriSmart**:
   - Podrás ver todas las parcelas en una pantalla grande.
   - Podrás descargar el instalador APK para cualquier teléfono nuevo directamente desde el botón **"Descargar App Móvil"**.
   - Podrás revisar el estado de salud del sistema.

---

## 7. Tareas de Mantenimiento Diario: Encender, Apagar y Copias de Respaldo

Estas son las únicas 3 tareas que harás periódicamente:

### 1. ¿Cómo apagar el sistema de forma segura?
Si vas a apagar el computador de la oficina para hacerle limpieza o porque se avecina una tormenta eléctrica:
1. Abre la Terminal (`Ctrl` + `Alt` + `T`).
2. Escribe:
   ```bash
   cd ~/Documentos/AgriSmart
   ./scripts/stop.sh
   ```
3. Espera 5 segundos a que confirme que los servicios se detuvieron. Luego ya puedes apagar el computador normalmente desde el menú de Ubuntu.

---

### 2. ¿Cómo volver a encenderlo si se fue la luz o tras reiniciar?
Una vez que el computador prenda y entres a tu escritorio:
1. Abre la Terminal (`Ctrl` + `Alt` + `T`).
2. Escribe:
   ```bash
   cd ~/Documentos/AgriSmart
   ./scripts/start.sh
   ```
*(Nota: El sistema tiene una configuración automática para arrancar solo cuando se reinicia el equipo, pero si necesitas forzarlo, este comando siempre lo levanta).*

---

### 3. ¿Cómo sacar una Copia de Seguridad (Backup) en una memoria USB?
Tus datos agrícolas de meses de trabajo son muy valiosos. Se recomienda sacar una copia una vez por semana o una vez al mes:
1. Conecta tu memoria USB al computador.
2. En la Terminal, escribe:
   ```bash
   cd ~/Documentos/AgriSmart
   ./scripts/backup_db.sh
   ```
3. El sistema creará un archivo comprimido con la fecha y hora de hoy dentro de la carpeta:
   `AgriSmart/backups/`  
   *(Ejemplo: `backup_campamento_agro_db_20261123_203000.sql.gz`)*.
4. Simplemente copia ese archivo a tu memoria USB y guárdala en un lugar seguro.

---

## 8. Guía rápida de solución de problemas ("¿Qué hago si...?")

### Caso A: La aplicación en el celular dice "Desconectado" o "Error de conexión"
1. **Verifica el Wi-Fi del celular**: Asegúrate de que el celular esté conectado a la red Wi-Fi de la finca y no a otra red vecina o con el Wi-Fi apagado.
2. **Revisa la IP configurada**: Entra al engranaje ⚙️ de la app y verifica que la IP escrita sea exactamente la del computador del servidor (a veces el router cambia la IP si se reinicia; vuelve a revisar la IP en el computador con el Paso 4.2).
3. **Verifica que el servidor esté prendido**: En el computador central, ejecuta `./scripts/status.sh` para confirmar que diga `HEALTHY`.

---

### Caso B: Una parcela no actualiza sus datos hace más de 1 hora
1. **Verifica la antena Gateway**: Revisa que la antena exterior tenga sus luces LED encendidas y que el cable de red esté bien conectado al router.
2. **Verifica la batería del sensor**: Si la batería del nodo en el campo cayó por debajo de 3.3V, el sensor se apaga para protegerse. Revisa si el panel solar está sucio o tapado por hojas.
3. **Línea de vista de radio**: Si crecieron árboles muy densos o se instaló una estructura metálica grande directamente entre el sensor y la antena, podría debilitar la señal de radio LoRa.

---

### Caso C: Hubo un corte de luz imprevisto en la finca
1. No te preocupes: **ningún dato se pierde**. La base de datos guarda cada lectura en el disco duro inmediatamente.
2. Cuando regrese la energía, enciende el router Wi-Fi primero, luego la antena Gateway, y por último el computador servidor.
3. Abre la terminal y ejecuta `./scripts/start.sh` para comprobar que todo vuelva a la normalidad.

---

## 📞 Resumen de Comandos Útiles (Para imprimir o tener a mano)

| Acción que deseas hacer | Comando que debes escribir en la Terminal |
| :--- | :--- |
| **Encender todo el sistema** | `cd ~/Documentos/AgriSmart && ./scripts/start.sh` |
| **Ver si todo está funcionando** | `cd ~/Documentos/AgriSmart && ./scripts/status.sh` |
| **Apagar todo el sistema** | `cd ~/Documentos/AgriSmart && ./scripts/stop.sh` |
| **Hacer una copia de seguridad** | `cd ~/Documentos/AgriSmart && ./scripts/backup_db.sh` |

---
*Manual elaborado para el proyecto AgriSmart IoT. Diseñado para simplificar la tecnología y ponerla al servicio del productor agrícola.*
