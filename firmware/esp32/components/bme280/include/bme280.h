#pragma once

/**
 * @file bme280.h
 * @brief Driver for the Bosch BME280 temperature, humidity and pressure sensor over I2C.
 *
 * The sensor is run in **forced mode**: it sleeps between readings, and every
 * bme280_read() triggers exactly one conversion, waits for it, and collects
 * the result. With oversampling x1 on all three channels and the IIR filter
 * off (Bosch's "weather monitoring" settings, datasheet section 3.5.1) one
 * conversion takes under 10 ms, and the sensor heats itself as little as it
 * can - which matters, because it is there to measure the air around it.
 *
 * All three values come from one burst read of the data registers
 * (0xF7..0xFE). The sensor's shadow registers only guarantee that values
 * read in the same burst belong to the same conversion, so temperature,
 * pressure and humidity are never mixed across measurements. The compensation
 * is the integer reference code from the datasheet (section 4.2.3).
 *
 * Every wait is bounded. A sensor that is unplugged, stuck or replaced by
 * something else makes bme280_read() return an error within
 * CONFIG_BME280_MEASURE_TIMEOUT_MS plus the I2C timeout; it never blocks the
 * caller indefinitely. What to do about the error is the caller's decision.
 *
 * Only the BME280 (chip id 0x60) is accepted. Many modules sold as "BME280"
 * carry a BMP280 (chip id 0x58), which has no humidity sensor; bme280_init()
 * rejects it with ESP_ERR_NOT_SUPPORTED so the wrong part is obvious at boot
 * rather than as a humidity that is silently missing.
 *
 * @section bme280_bus Bus ownership
 *
 * The I2C bus belongs to the caller: create it with i2c_new_master_bus() and
 * hand it to bme280_init(), which only adds this sensor as a device on it.
 * Other devices can share the bus, and the I2C driver serializes transfers
 * between them.
 *
 * @section bme280_threading Threading
 *
 * A handle is not thread-safe: use it from one task, or serialize calls
 * yourself. bme280_read() blocks the calling task for one conversion
 * (about 10-20 ms).
 */

#include "driver/i2c_master.h"
#include "esp_err.h"
#include <stdint.h>

/** I2C address with the SDO pin tied to GND (most breakout boards). */
#define BME280_I2C_ADDR_PRIMARY 0x76

/** I2C address with the SDO pin tied to VDDIO. */
#define BME280_I2C_ADDR_SECONDARY 0x77

/** Opaque driver instance, created by bme280_init(). */
typedef struct bme280 *bme280_handle_t;

/** One compensated measurement. */
typedef struct
{
    float temperature_c; /**< Temperature in degrees Celsius, resolution 0.01. */
    float humidity_pct;  /**< Relative humidity in percent, 0-100. */
    float pressure_hpa;  /**< Absolute (station) pressure in hPa, not sea-level adjusted. */
} bme280_reading_t;

/**
 * @brief Add the sensor to a bus, verify it, reset it and read its calibration.
 *
 * Probes @p address, checks the chip id, issues a soft reset, waits for the
 * calibration data to be copied out of NVM, reads it, and leaves the sensor
 * asleep with the forced-mode settings described in the file comment.
 *
 * Can be called again after bme280_deinit(), e.g. to recover a sensor that
 * stopped answering; the reset and calibration read make that equivalent to
 * a fresh start, even if the sensor was swapped in between.
 *
 * @param[in]  bus      I2C master bus to add the sensor to. Must not be NULL.
 * @param[in]  address  7-bit I2C address, BME280_I2C_ADDR_PRIMARY or
 *                      BME280_I2C_ADDR_SECONDARY.
 * @param[out] out      Receives the new handle on success; untouched otherwise.
 *
 * @return ESP_OK                 Sensor ready.
 * @return ESP_ERR_INVALID_ARG    @p bus or @p out is NULL.
 * @return ESP_ERR_NOT_FOUND      Nothing acknowledged @p address.
 * @return ESP_ERR_NOT_SUPPORTED  A BMP280 or another chip answered instead.
 * @return ESP_ERR_TIMEOUT        The sensor did not finish its reset in time.
 * @return ESP_ERR_NO_MEM         Out of memory.
 * @return other                  Propagated from the I2C driver.
 */
esp_err_t bme280_init(i2c_master_bus_handle_t bus, uint16_t address, bme280_handle_t *out);

/**
 * @brief Take one measurement and return it compensated.
 *
 * Starts a forced-mode conversion, waits for it to finish (bounded by
 * CONFIG_BME280_MEASURE_TIMEOUT_MS), burst-reads all data registers and
 * applies the calibration. The oversampling settings are written together
 * with the start command on every call, so a sensor that browned out and
 * reset itself to its power-on defaults still measures all three channels.
 *
 * Does not log on failure: it may be called once a second, and rate-limiting
 * the report is the caller's business.
 *
 * @param[in]  dev  Handle from bme280_init(). Must not be NULL.
 * @param[out] out  Receives the measurement on success; untouched otherwise.
 *
 * @return ESP_OK                     @p out holds a fresh measurement.
 * @return ESP_ERR_INVALID_ARG        @p dev or @p out is NULL.
 * @return ESP_ERR_TIMEOUT            The conversion did not finish in time.
 * @return ESP_ERR_INVALID_RESPONSE   The sensor returned a skipped measurement
 *                                    or values outside its operating range
 *                                    (-40..85 degC, 300..1100 hPa).
 * @return other                      Propagated from the I2C driver (e.g. the
 *                                    sensor no longer acknowledges).
 */
esp_err_t bme280_read(bme280_handle_t dev, bme280_reading_t *out);

/**
 * @brief Remove the sensor from its bus and free the handle.
 *
 * Leaves the bus itself alone; it belongs to the caller. Does not talk to the
 * sensor, so it also works for one that has stopped answering.
 *
 * @param[in] dev  Handle from bme280_init(). Invalid after the call.
 *
 * @return ESP_OK               Handle released.
 * @return ESP_ERR_INVALID_ARG  @p dev is NULL.
 * @return other                Propagated from i2c_master_bus_rm_device().
 */
esp_err_t bme280_deinit(bme280_handle_t dev);
