const photoExperiment =
    bool.fromEnvironment('KASIR_M5132_FIXTURE') &&
    bool.fromEnvironment('KASIR_INTEGRATION_TEST') &&
    !bool.fromEnvironment('KASIR_M5132_BASELINE');
