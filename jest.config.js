module.exports = {
  moduleFileExtensions: ['js', 'html'],
  testEnvironment: 'jsdom',
  transformIgnorePatterns: ['/node_modules/(?!(@salesforce/sfdx-lwc-jest)/)'],
  snapshotSerializers: ['@salesforce/sfdx-lwc-jest/src/snapshot/serializer']
};
