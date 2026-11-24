/**
 * ==============================================================================
 * DECODER JAVASCRIPT DE TELEMETRÍA AGROAMBIENTAL - AGRISMART IOT
 * ==============================================================================
 * Plataforma: RAK WisGate Edge Prime RAK7240CV2 (WisGateOS 1.x / WisGateOS 2.x)
 * Compatibilidad: ChirpStack v3 / ChirpStack v4 / The Things Stack
 * 
 * ESTRUCTURA DEL PAYLOAD BINARIO (12 BYTES TOTAL):
 * ┌──────────┬────────────────────────┬─────────┬───────────────┬──────────────┐
 * │ Bytes    │ Magnitud               │ Tipo    │ Escala / Res. │ Rango Físico │
 * ├──────────┼────────────────────────┼─────────┼───────────────┼──────────────┤
 * │ [0..1]   │ Temperatura Ambiente   │ Int16BE │ 0.01 °C (/100)│ -40..+85 °C  │
 * │ [2..3]   │ Humedad Ambiente       │ UInt16BE│ 0.01 % (/100) │ 0..100 %     │
 * │ [4..5]   │ Temp. Termopar/Suelo   │ Int16BE │ 0.1 °C (/10)  │ -50..+400 °C │
 * │ [6..7]   │ Humedad del Suelo      │ UInt16BE│ 0.01 % (/100) │ 0..100 %     │
 * │ [8..9]   │ pH de Solución / Agua  │ UInt16BE│ 0.01 (/100)   │ 0.00..14.00  │
 * │ [10..11] │ Voltaje de Batería     │ UInt16BE│ 0.001 V (/1000│ 0.00..5.00 V │
 * └──────────┴────────────────────────┴─────────┴───────────────┴──────────────┘
 * 
 * VALORES CENTINELA DE ERROR:
 *  - 0x7FFF (32767): Sensor desconectado, I2C timeout o lectura no disponible.
 *  - 0xFFFF (65535): Valor fuera de escala o error de hardware.
 */

// Utilidad para leer entero de 16 bits con signo (Big-Endian)
function readInt16BE(bytes, offset) {
    var raw = (bytes[offset] << 8) | bytes[offset + 1];
    return (raw & 0x8000) ? raw - 0x10000 : raw;
}

// Utilidad para leer entero de 16 bits sin signo (Big-Endian)
function readUInt16BE(bytes, offset) {
    return (bytes[offset] << 8) | bytes[offset + 1];
}

/**
 * Función estándar de decodificación para WisGateOS 2 / ChirpStack v4
 * @param {Object} input - { bytes: [Number], fPort: Number, variables: Object }
 * @returns {Object} - { data: Object, errors: [String], warnings: [String] }
 */
function decodeUplink(input) {
    var bytes = input.bytes;
    var fPort = input.fPort;
    var data = {};
    var warnings = [];
    var errors = [];

    // Validar puerto LoRaWAN esperado (fPort = 1 por defecto para telemetría)
    if (fPort !== 1 && fPort !== 2) {
        warnings.push("Puerto LoRaWAN no estándar para telemetría: " + fPort);
    }

    // Validar longitud del payload binario
    if (!bytes || bytes.length < 12) {
        errors.push("Payload incompleto. Se esperaban 12 bytes, recibidos: " + (bytes ? bytes.length : 0));
        return { data: {}, errors: errors, warnings: warnings };
    }

    // 1. Temperatura Ambiente (Bytes 0-1)
    var rawTempAmb = readInt16BE(bytes, 0);
    if (rawTempAmb === 0x7FFF || rawTempAmb === -32768) {
        data.temp_ambiente = null;
        warnings.push("Sensor de temperatura ambiente desconectado o con error.");
    } else {
        var tempAmb = Math.round((rawTempAmb / 100.0) * 100) / 100;
        if (tempAmb >= -40.0 && tempAmb <= 85.0) {
            data.temp_ambiente = tempAmb;
        } else {
            data.temp_ambiente = null;
            warnings.push("Temperatura ambiente fuera de rango físico: " + tempAmb);
        }
    }

    // 2. Humedad Ambiente (Bytes 2-3)
    var rawHumAmb = readUInt16BE(bytes, 2);
    if (rawHumAmb === 0xFFFF || rawHumAmb === 0x7FFF) {
        data.humedad_ambiente = null;
        warnings.push("Sensor de humedad ambiente desconectado o con error.");
    } else {
        var humAmb = Math.round((rawHumAmb / 100.0) * 100) / 100;
        if (humAmb >= 0.0 && humAmb <= 100.0) {
            data.humedad_ambiente = humAmb;
        } else {
            data.humedad_ambiente = null;
            warnings.push("Humedad ambiente fuera de rango (0-100%): " + humAmb);
        }
    }

    // 3. Temperatura Termopar / Suelo (Bytes 4-5)
    var rawTempTerm = readInt16BE(bytes, 4);
    if (rawTempTerm === 0x7FFF || rawTempTerm === -32768) {
        data.temp_termopar = null;
        warnings.push("Sonda termopar no conectada.");
    } else {
        var tempTerm = Math.round((rawTempTerm / 10.0) * 10) / 10;
        if (tempTerm >= -50.0 && tempTerm <= 400.0) {
            data.temp_termopar = tempTerm;
        } else {
            data.temp_termopar = null;
            warnings.push("Temperatura termopar fuera de rango (-50 a 400°C): " + tempTerm);
        }
    }

    // 4. Humedad del Suelo (Bytes 6-7)
    var rawHumSuelo = readUInt16BE(bytes, 6);
    if (rawHumSuelo === 0xFFFF || rawHumSuelo === 0x7FFF) {
        data.humedad_suelo = null;
        warnings.push("Sensor de humedad de suelo desconectado.");
    } else {
        var humSuelo = Math.round((rawHumSuelo / 100.0) * 100) / 100;
        if (humSuelo >= 0.0 && humSuelo <= 100.0) {
            data.humedad_suelo = humSuelo;
        } else {
            data.humedad_suelo = null;
            warnings.push("Humedad de suelo fuera de rango: " + humSuelo);
        }
    }

    // 5. pH del Agua / Solución (Bytes 8-9)
    var rawPh = readUInt16BE(bytes, 8);
    if (rawPh === 0xFFFF || rawPh === 0x7FFF) {
        data.ph_agua = null;
        warnings.push("Sonda de pH desconectada.");
    } else {
        var ph = Math.round((rawPh / 100.0) * 100) / 100;
        if (ph >= 0.0 && ph <= 14.0) {
            data.ph_agua = ph;
        } else {
            data.ph_agua = null;
            warnings.push("Valor de pH fuera de rango (0.00-14.00): " + ph);
        }
    }

    // 6. Voltaje de Batería (Bytes 10-11)
    var rawBat = readUInt16BE(bytes, 10);
    if (rawBat === 0xFFFF) {
        data.bateria_voltaje = null;
    } else {
        var vbat = Math.round((rawBat / 1000.0) * 100) / 100;
        data.bateria_voltaje = (vbat >= 0.0 && vbat <= 5.5) ? vbat : null;
    }

    return {
        data: data,
        errors: errors,
        warnings: warnings
    };
}

/**
 * Función de compatibilidad para gateways con WisGateOS 1.x / ChirpStack v3
 * @param {Number} fPort
 * @param {Array} bytes
 * @param {Object} variables
 * @returns {Object}
 */
function Decode(fPort, bytes, variables) {
    var res = decodeUplink({ bytes: bytes, fPort: fPort, variables: variables });
    return res.data;
}

// Exportación para entornos Node.js / Jest de pruebas
if (typeof module !== "undefined" && module.exports) {
    module.exports = { decodeUplink: decodeUplink, Decode: Decode };
}
