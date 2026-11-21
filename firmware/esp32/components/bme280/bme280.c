/**
 * @file bme280.c
 * @brief BME280 driver implementation: forced mode, burst reads, integer compensation.
 *
 * Register addresses, bit layouts and the compensation formulas are from the
 * Bosch BME280 datasheet (BST-BME280-DS002), sections 4.2 and 5.
 */

#include "bme280.h"

#include "esp_check.h"
#include "esp_log.h"
#include "esp_timer.h"
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include <stdlib.h>

static const char *TAG = "BME280";

/* Registers (datasheet section 5.3). */
#define REG_CALIB_TP    0x88 /**< dig_T1..dig_P9, then one unused byte, then dig_H1. */
#define REG_CHIP_ID     0xD0
#define REG_RESET       0xE0
#define REG_CALIB_H     0xE1 /**< dig_H2..dig_H6. */
#define REG_CTRL_HUM    0xF2
#define REG_STATUS      0xF3
#define REG_CTRL_MEAS   0xF4
#define REG_CONFIG      0xF5
#define REG_DATA        0xF7 /**< press_msb .. hum_lsb. */

#define CALIB_TP_LEN 26 /**< 0x88..0xA1 */
#define CALIB_H_LEN  7  /**< 0xE1..0xE7 */
#define DATA_LEN     8  /**< 0xF7..0xFE */

#define CHIP_ID_BME280 0x60
#define CHIP_ID_BMP280 0x58

#define RESET_COMMAND 0xB6

#define STATUS_MEASURING 0x08 /**< A conversion is running. */
#define STATUS_IM_UPDATE 0x01 /**< NVM calibration is being copied to the image registers. */

/* Oversampling x1 on every channel, forced mode, IIR filter off: Bosch's
 * recommended settings for weather monitoring (datasheet section 3.5.1). */
#define OSRS_X1          0x01
#define MODE_SLEEP       0x00
#define MODE_FORCED      0x01
#define CTRL_HUM_VALUE   OSRS_X1
#define CTRL_MEAS(mode)  ((OSRS_X1 << 5) | (OSRS_X1 << 2) | (mode))
#define CONFIG_VALUE     0x00 /* filter off; t_sb is unused in forced mode */

/* Maximum conversion time for x1/x1/x1: 1.25 + 2.3 + (2.3 + 0.575) * 2 = 9.3 ms
 * (datasheet section 9.1). */
#define MEASURE_TIME_MAX_MS 10

/* A reading the sensor skipped reports this raw value (datasheet section 5.4.3). */
#define ADC_SKIPPED_20BIT 0x80000
#define ADC_SKIPPED_16BIT 0x8000

/* Plausibility limits: the sensor's operating range (datasheet section 1). */
#define TEMP_MIN_C       -40.0f
#define TEMP_MAX_C       85.0f
#define PRESSURE_MIN_HPA 300.0f
#define PRESSURE_MAX_HPA 1100.0f

/** Trimming parameters, read once per init (datasheet section 4.2.2). */
typedef struct
{
    uint16_t t1;
    int16_t t2, t3;
    uint16_t p1;
    int16_t p2, p3, p4, p5, p6, p7, p8, p9;
    uint8_t h1;
    int16_t h2;
    uint8_t h3;
    int16_t h4, h5;
    int8_t h6;
} calib_t;

struct bme280
{
    i2c_master_dev_handle_t i2c;
    calib_t calib;
};

static esp_err_t read_regs(i2c_master_dev_handle_t i2c, uint8_t reg, uint8_t *buf, size_t len)
{
    return i2c_master_transmit_receive(i2c, &reg, 1, buf, len, CONFIG_BME280_I2C_TIMEOUT_MS);
}

/**
 * @brief Write one or more registers in a single transaction.
 *
 * The BME280 takes register/value pairs back to back after its address
 * (datasheet section 6.2.1), which is what lets ctrl_hum and ctrl_meas -
 * not adjacent, the read-only status register sits between them - be
 * written atomically.
 */
static esp_err_t write_pairs(i2c_master_dev_handle_t i2c, const uint8_t *pairs, size_t len)
{
    return i2c_master_transmit(i2c, pairs, len, CONFIG_BME280_I2C_TIMEOUT_MS);
}

/**
 * @brief Sleep at least @p ms.
 *
 * vTaskDelay(n) ends at the n-th tick interrupt, and the first one can come
 * right away, so round up to whole ticks and add one. pdMS_TO_TICKS() would
 * round down: at 100 Hz it turns the 2 ms after a reset into zero ticks, and
 * the sensor would be read while it is still starting up.
 */
static void sleep_at_least_ms(uint32_t ms)
{
    vTaskDelay((ms + portTICK_PERIOD_MS - 1) / portTICK_PERIOD_MS + 1);
}

/**
 * @brief Poll the status register until none of @p mask is set.
 *
 * @return ESP_OK, ESP_ERR_TIMEOUT after @p timeout_ms, or an I2C error.
 */
static esp_err_t wait_status_clear(i2c_master_dev_handle_t i2c, uint8_t mask, uint32_t timeout_ms)
{
    const int64_t deadline = esp_timer_get_time() + (int64_t)timeout_ms * 1000;
    while (true)
    {
        uint8_t status;
        esp_err_t ret = read_regs(i2c, REG_STATUS, &status, 1);
        if (ret != ESP_OK)
        {
            return ret;
        }
        if (!(status & mask))
        {
            return ESP_OK;
        }
        if (esp_timer_get_time() >= deadline)
        {
            return ESP_ERR_TIMEOUT;
        }
        vTaskDelay(1);
    }
}

static esp_err_t read_calibration(i2c_master_dev_handle_t i2c, calib_t *c)
{
    uint8_t tp[CALIB_TP_LEN];
    uint8_t h[CALIB_H_LEN];
    /* No logging here: bme280_init() reports the failure. */
    esp_err_t ret = read_regs(i2c, REG_CALIB_TP, tp, sizeof(tp));
    if (ret != ESP_OK)
    {
        return ret;
    }
    ret = read_regs(i2c, REG_CALIB_H, h, sizeof(h));
    if (ret != ESP_OK)
    {
        return ret;
    }

    /* Little-endian words, datasheet table 16. */
#define U16(b, i) ((uint16_t)((b)[(i) + 1] << 8 | (b)[i]))
#define S16(b, i) ((int16_t)U16(b, i))
    c->t1 = U16(tp, 0);
    c->t2 = S16(tp, 2);
    c->t3 = S16(tp, 4);
    c->p1 = U16(tp, 6);
    c->p2 = S16(tp, 8);
    c->p3 = S16(tp, 10);
    c->p4 = S16(tp, 12);
    c->p5 = S16(tp, 14);
    c->p6 = S16(tp, 16);
    c->p7 = S16(tp, 18);
    c->p8 = S16(tp, 20);
    c->p9 = S16(tp, 22);
    c->h1 = tp[25]; /* 0xA1; 0xA0 is unused */
    c->h2 = S16(h, 0);
    c->h3 = h[2];
    /* dig_H4 and dig_H5 are signed 12-bit values sharing the nibbles of 0xE5:
     * H4 = 0xE4[7:0] 0xE5[3:0], H5 = 0xE6[7:0] 0xE5[7:4]. The MSB is
     * sign-extended through int8_t, as in Bosch's reference driver. */
    c->h4 = (int16_t)((int8_t)h[3] * 16 | (h[4] & 0x0F));
    c->h5 = (int16_t)((int8_t)h[5] * 16 | (h[4] >> 4));
    c->h6 = (int8_t)h[6];
#undef U16
#undef S16
    return ESP_OK;
}

/*
 * Compensation, datasheet section 4.2.3. Kept as close to the reference code
 * as possible so it can be checked against it line by line. The one
 * deliberate difference: left shifts of values that can be negative are
 * written as multiplications, because shifting a negative signed integer left
 * is undefined behaviour in C (the results are identical).
 */

/** Returns temperature in 0.01 degC and the t_fine the other two need. */
static int32_t compensate_t(const calib_t *c, int32_t adc_t, int32_t *t_fine)
{
    int32_t var1 = ((((adc_t >> 3) - ((int32_t)c->t1 << 1))) * ((int32_t)c->t2)) >> 11;
    int32_t var2 = (((((adc_t >> 4) - ((int32_t)c->t1)) * ((adc_t >> 4) - ((int32_t)c->t1))) >> 12) *
                    ((int32_t)c->t3)) >> 14;
    *t_fine = var1 + var2;
    return (*t_fine * 5 + 128) >> 8;
}

/** Returns pressure in Pa as Q24.8, or 0 if the calibration would divide by zero. */
static uint32_t compensate_p(const calib_t *c, int32_t adc_p, int32_t t_fine)
{
    int64_t var1 = (int64_t)t_fine - 128000;
    int64_t var2 = var1 * var1 * (int64_t)c->p6;
    var2 = var2 + var1 * (int64_t)c->p5 * ((int64_t)1 << 17);
    var2 = var2 + (int64_t)c->p4 * ((int64_t)1 << 35);
    var1 = ((var1 * var1 * (int64_t)c->p3) >> 8) + var1 * (int64_t)c->p2 * ((int64_t)1 << 12);
    var1 = ((((int64_t)1 << 47) + var1) * (int64_t)c->p1) >> 33;
    if (var1 == 0)
    {
        return 0;
    }
    int64_t p = 1048576 - adc_p;
    p = (((p << 31) - var2) * 3125) / var1; /* p > 0: adc_p is at most 0xFFFFF */
    var1 = ((int64_t)c->p9 * (p >> 13) * (p >> 13)) >> 25;
    var2 = ((int64_t)c->p8 * p) >> 19;
    p = ((p + var1 + var2) >> 8) + (int64_t)c->p7 * 16;
    return (uint32_t)p;
}

/** Returns relative humidity in % as Q22.10. */
static uint32_t compensate_h(const calib_t *c, int32_t adc_h, int32_t t_fine)
{
    int32_t v = t_fine - 76800;
    v = (((((adc_h << 14) - ((int32_t)c->h4 * 1048576) - ((int32_t)c->h5 * v)) + 16384) >> 15) *
         (((((((v * (int32_t)c->h6) >> 10) * (((v * (int32_t)c->h3) >> 11) + 32768)) >> 10) + 2097152) *
               (int32_t)c->h2 +
           8192) >>
          14));
    v = v - (((((v >> 15) * (v >> 15)) >> 7) * (int32_t)c->h1) >> 4);
    v = v < 0 ? 0 : v;
    v = v > 419430400 ? 419430400 : v;
    return (uint32_t)(v >> 12);
}

esp_err_t bme280_init(i2c_master_bus_handle_t bus, uint16_t address, bme280_handle_t *out)
{
    ESP_RETURN_ON_FALSE(bus && out, ESP_ERR_INVALID_ARG, TAG, "bus and out must not be NULL");

    /* Probe first: a missing sensor is the common failure, and this is the one
     * place it can be reported as such rather than as a generic I2C error. */
    esp_err_t ret = i2c_master_probe(bus, address, CONFIG_BME280_I2C_TIMEOUT_MS);
    if (ret != ESP_OK)
    {
        ESP_LOGE(TAG, "No device at 0x%02X (%s)", address, esp_err_to_name(ret));
        return ret;
    }

    struct bme280 *dev = calloc(1, sizeof(*dev));
    ESP_RETURN_ON_FALSE(dev, ESP_ERR_NO_MEM, TAG, "out of memory");

    const i2c_device_config_t dev_cfg = {
        .dev_addr_length = I2C_ADDR_BIT_LEN_7,
        .device_address = address,
        .scl_speed_hz = CONFIG_BME280_I2C_SPEED_HZ,
    };
    ret = i2c_master_bus_add_device(bus, &dev_cfg, &dev->i2c);
    if (ret != ESP_OK)
    {
        ESP_LOGE(TAG, "Could not add device 0x%02X to the bus: %s", address, esp_err_to_name(ret));
        free(dev);
        return ret;
    }

    uint8_t chip_id;
    ESP_GOTO_ON_ERROR(read_regs(dev->i2c, REG_CHIP_ID, &chip_id, 1), err, TAG, "chip id read failed");
    if (chip_id == CHIP_ID_BMP280)
    {
        ESP_LOGE(TAG, "BMP280 at 0x%02X (chip id 0x%02X): wrong part, it has no humidity sensor",
                 address, chip_id);
        ret = ESP_ERR_NOT_SUPPORTED;
        goto err;
    }
    if (chip_id != CHIP_ID_BME280)
    {
        ESP_LOGE(TAG, "Unknown chip id 0x%02X at 0x%02X, expected 0x%02X", chip_id, address, CHIP_ID_BME280);
        ret = ESP_ERR_NOT_SUPPORTED;
        goto err;
    }

    /* Soft reset, so a re-init after a fault starts from the same state as a
     * power-up. Start-up takes 2 ms; the calibration copy is done when
     * im_update clears. */
    const uint8_t reset[] = {REG_RESET, RESET_COMMAND};
    ESP_GOTO_ON_ERROR(write_pairs(dev->i2c, reset, sizeof(reset)), err, TAG, "reset failed");
    sleep_at_least_ms(2);
    ESP_GOTO_ON_ERROR(wait_status_clear(dev->i2c, STATUS_IM_UPDATE, CONFIG_BME280_MEASURE_TIMEOUT_MS),
                      err, TAG, "sensor did not come out of reset");

    ESP_GOTO_ON_ERROR(read_calibration(dev->i2c, &dev->calib), err, TAG, "calibration read failed");

    /* config may only be written in sleep mode, which is where the reset left
     * the sensor. ctrl_hum takes effect with the next ctrl_meas write. */
    const uint8_t setup[] = {
        REG_CONFIG, CONFIG_VALUE,
        REG_CTRL_HUM, CTRL_HUM_VALUE,
        REG_CTRL_MEAS, CTRL_MEAS(MODE_SLEEP),
    };
    ESP_GOTO_ON_ERROR(write_pairs(dev->i2c, setup, sizeof(setup)), err, TAG, "configuration failed");

    ESP_LOGI(TAG, "BME280 at 0x%02X, chip id 0x%02X", address, chip_id);
    *out = dev;
    return ESP_OK;

err:
    i2c_master_bus_rm_device(dev->i2c);
    free(dev);
    return ret;
}

esp_err_t bme280_read(bme280_handle_t dev, bme280_reading_t *out)
{
    if (!dev || !out)
    {
        return ESP_ERR_INVALID_ARG;
    }

    /* ctrl_hum rides along with the start command: a sensor that browned out
     * came back with humidity oversampling off and would skip humidity. */
    const uint8_t start[] = {
        REG_CTRL_HUM, CTRL_HUM_VALUE,
        REG_CTRL_MEAS, CTRL_MEAS(MODE_FORCED),
    };
    esp_err_t ret = write_pairs(dev->i2c, start, sizeof(start));
    if (ret != ESP_OK)
    {
        return ret;
    }

    /* Wait out the worst-case conversion time before looking at the status:
     * polling right away could catch the moment before "measuring" is raised
     * and read the previous result. */
    sleep_at_least_ms(MEASURE_TIME_MAX_MS);
    ret = wait_status_clear(dev->i2c, STATUS_MEASURING, CONFIG_BME280_MEASURE_TIMEOUT_MS);
    if (ret != ESP_OK)
    {
        return ret;
    }

    uint8_t d[DATA_LEN];
    ret = read_regs(dev->i2c, REG_DATA, d, sizeof(d));
    if (ret != ESP_OK)
    {
        return ret;
    }

    const int32_t adc_p = (int32_t)d[0] << 12 | (int32_t)d[1] << 4 | d[2] >> 4;
    const int32_t adc_t = (int32_t)d[3] << 12 | (int32_t)d[4] << 4 | d[5] >> 4;
    const int32_t adc_h = (int32_t)d[6] << 8 | d[7];
    if (adc_t == ADC_SKIPPED_20BIT || adc_p == ADC_SKIPPED_20BIT || adc_h == ADC_SKIPPED_16BIT)
    {
        ESP_LOGD(TAG, "Measurement skipped (T 0x%05lX P 0x%05lX H 0x%04lX)",
                 (long)adc_t, (long)adc_p, (long)adc_h);
        return ESP_ERR_INVALID_RESPONSE;
    }

    int32_t t_fine;
    const int32_t t = compensate_t(&dev->calib, adc_t, &t_fine);
    const uint32_t p = compensate_p(&dev->calib, adc_p, t_fine);
    const uint32_t h = compensate_h(&dev->calib, adc_h, t_fine);

    const bme280_reading_t reading = {
        .temperature_c = t / 100.0f,
        .pressure_hpa = p / 256.0f / 100.0f,
        .humidity_pct = h / 1024.0f,
    };

    /* A sensor that answers but measures nonsense (a damaged part, garbage on
     * the bus that still ACKs) must not become a data point. */
    if (reading.temperature_c < TEMP_MIN_C || reading.temperature_c > TEMP_MAX_C ||
        reading.pressure_hpa < PRESSURE_MIN_HPA || reading.pressure_hpa > PRESSURE_MAX_HPA)
    {
        ESP_LOGD(TAG, "Implausible reading: %.2f degC, %.2f hPa", reading.temperature_c, reading.pressure_hpa);
        return ESP_ERR_INVALID_RESPONSE;
    }

    *out = reading;
    return ESP_OK;
}

esp_err_t bme280_deinit(bme280_handle_t dev)
{
    if (!dev)
    {
        return ESP_ERR_INVALID_ARG;
    }
    esp_err_t ret = i2c_master_bus_rm_device(dev->i2c);
    free(dev);
    return ret;
}
