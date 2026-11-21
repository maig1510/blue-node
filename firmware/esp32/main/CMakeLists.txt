idf_component_register(
    SRCS "main.c"
    INCLUDE_DIRS "."
    REQUIRES "a01nyub" "bme280" "nvs_flash" "esp_netif" "esp_event" "esp_driver_i2c" "esp_timer"
             "wifi_manager" "mqtt_manager" "node_protocol" "node_config" "provisioning" "status_led"
             "user_button"
)
