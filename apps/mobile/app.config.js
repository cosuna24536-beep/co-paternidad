const appJson = require("./app.json");

const config = appJson.expo;

// Firebase native services removed (app migrated to VPS/JWT backend).
// google-services.json / GoogleService-Info.plist are no longer required,
// so we do not inject googleServicesFile (avoids the google-services Gradle plugin).
module.exports = {
  expo: {
    ...config,
  },
};
